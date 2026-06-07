using TicketingSystem.API.Models.DTOs;
using TicketingSystem.API.Repositories.Interfaces;
using TicketingSystem.API.Services.Interfaces;

namespace TicketingSystem.API.Services;

public class ApprovalService : IApprovalService
{
    private readonly IApprovalRepository _approvalRepository;
    private readonly IWorkOrderRepository _workOrderRepository;
    private readonly ILookupRepository _lookupRepository;
    private readonly IEmailService _emailService;
    private readonly ILogger<ApprovalService> _logger;
    private readonly string _frontendUrl;

    public ApprovalService(IApprovalRepository approvalRepository, IWorkOrderRepository workOrderRepository, ILookupRepository lookupRepository, IEmailService emailService, ILogger<ApprovalService> logger)
    {
        _approvalRepository = approvalRepository;
        _workOrderRepository = workOrderRepository;
        _lookupRepository = lookupRepository;
        _emailService = emailService;
        _logger = logger;
        _frontendUrl = Environment.GetEnvironmentVariable("FRONTEND_URL") ?? "http://localhost:3000";
    }

    public async Task<ApprovalSummary> GetByWorkOrderIdAsync(long workOrderId)
    {
        var approvals = await _approvalRepository.GetByWorkOrderIdAsync(workOrderId);
        var approvalList = approvals.Select(a => new ApprovalDTO
        {
            ApprovalId = a.ApprovalId,
            WorkOrderId = a.WorkOrderId,
            ApproverId = a.ApproverId,
            ApproverEmail = a.ApproverEmail,
            ApproverName = a.ApproverName,
            Sequence = a.Sequence,
            Status = a.Status,
            EmailBody = a.EmailBody,
            ApproverComments = a.ApproverComments,
            ActionDate = a.ActionDate,
            CreatedOn = a.CreatedOn,
            IsCurrentApprover = a.IsCurrentApprover
        }).ToList();

        var summary = new ApprovalSummary
        {
            TotalApprovers = approvalList.Count,
            ApprovedCount = approvalList.Count(a => a.Status == "Approved"),
            PendingCount = approvalList.Count(a => a.Status == "Pending"),
            RejectedCount = approvalList.Count(a => a.Status == "Rejected"),
            Approvals = approvalList
        };

        // Determine overall status
        if (summary.RejectedCount > 0)
            summary.OverallStatus = "Rejected";
        else if (summary.PendingCount == 0 && summary.ApprovedCount > 0)
            summary.OverallStatus = "Approved";
        else if (summary.PendingCount > 0)
            summary.OverallStatus = "Pending";
        else
            summary.OverallStatus = "NoApprovals";

        return summary;
    }

    public async Task<bool> CreateApprovalsAsync(CreateApprovalRequest request, long createdBy)
    {
        try
        {
            // Sort approvers by sequence
            var sortedApprovers = request.Approvers.OrderBy(a => a.Sequence).ToList();

            foreach (var approver in sortedApprovers)
            {
                await _approvalRepository.CreateAsync(
                    request.WorkOrderId,
                    approver.ApproverId,
                    approver.ApproverEmail ?? string.Empty,
                    approver.ApproverName ?? string.Empty,
                    approver.Sequence,
                    request.EmailBody ?? string.Empty,
                    createdBy
                );
            }

            // Send email to first approver (lowest sequence)
            var firstApprover = sortedApprovers.FirstOrDefault();
            if (firstApprover != null && !string.IsNullOrEmpty(firstApprover.ApproverEmail))
            {
                await SendApprovalRequestEmail(
                    firstApprover.ApproverEmail,
                    firstApprover.ApproverName ?? "Approver",
                    request.WorkOrderId,
                    request.EmailSubject ?? "Approval Request",
                    request.EmailBody ?? string.Empty
                );
            }

            return true;
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Failed to create approval for WorkOrder {WorkOrderId}", request.WorkOrderId);
            throw;
        }
    }

    public async Task<ApprovalStatusUpdateResult?> UpdateStatusAsync(long approvalId, UpdateApprovalStatusRequest request, long? actionByUserId = null)
    {
        var result = await _approvalRepository.UpdateStatusAsync(approvalId, request.Status, request.Comments);

        if (result != null && result.ApprovalResult == "PendingMore" && request.Status == "Approved")
        {
            // Get all approvals to find the next approver
            var approvals = await _approvalRepository.GetByWorkOrderIdAsync(result.WorkOrderId);
            var nextApprover = approvals.FirstOrDefault(a => a.IsCurrentApprover);

            if (nextApprover != null && !string.IsNullOrEmpty(nextApprover.ApproverEmail))
            {
                // Send email to next approver
                await SendApprovalRequestEmail(
                    nextApprover.ApproverEmail,
                    nextApprover.ApproverName ?? "Approver",
                    nextApprover.WorkOrderId,
                    "Approval Request",
                    nextApprover.EmailBody ?? string.Empty
                );
            }
        }

        // When all approvers have approved, change ticket status from On Hold to In Progress
        if (result != null && result.ApprovalResult == "AllApproved")
        {
            try
            {
                var statuses = await _lookupRepository.GetActiveStatusesAsync();
                var inProgressStatus = statuses.FirstOrDefault(s =>
                    s.StatusName != null && s.StatusName.ToLower().Contains("progress"));

                if (inProgressStatus != null)
                {
                    var statusRequest = new UpdateStatusRequest
                    {
                        StatusId = inProgressStatus.StatusId,
                        ModifiedBy = actionByUserId
                    };
                    await _workOrderRepository.UpdateStatusAsync(result.WorkOrderId, statusRequest);
                    _logger.LogInformation(
                        "All approvals completed for WorkOrder {WorkOrderId}. Status changed to In Progress.",
                        result.WorkOrderId);
                }
                else
                {
                    _logger.LogWarning("Could not find 'In Progress' status to update WorkOrder {WorkOrderId} after approval", result.WorkOrderId);
                }
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Failed to update WorkOrder {WorkOrderId} status after all approvals", result.WorkOrderId);
            }
        }

        return result != null ? new ApprovalStatusUpdateResult
        {
            ApprovalId = result.ApprovalId,
            WorkOrderId = result.WorkOrderId,
            Status = result.Status,
            RemainingApprovals = result.RemainingApprovals,
            ApprovalResult = result.ApprovalResult
        } : null;
    }

    public async Task<IEnumerable<EmailFormatDTO>> GetEmailFormatsAsync()
    {
        var formats = await _approvalRepository.GetAllEmailFormatsAsync();
        return formats.Select(f => new EmailFormatDTO
        {
            EmailFormatId = f.EmailFormatId,
            FormatType = f.FormatType,
            EmailSubject = f.EmailSubject,
            EmailBody = f.EmailBody
        });
    }

    public async Task<EmailFormatDTO?> GetEmailFormatByTypeAsync(string formatType)
    {
        var format = await _approvalRepository.GetEmailFormatByTypeAsync(formatType);
        return format != null ? new EmailFormatDTO
        {
            EmailFormatId = format.EmailFormatId,
            FormatType = format.FormatType,
            EmailSubject = format.EmailSubject,
            EmailBody = format.EmailBody
        } : null;
    }

    private async Task SendApprovalRequestEmail(string toEmail, string approverName, long workOrderId, string subject, string body)
    {
        try
        {
            // Get work order details for requester name
            var workOrder = await _workOrderRepository.GetBasicInfoAsync(workOrderId);
            var requesterName = workOrder?.RequesterName ?? "Requester";

            // Try to get email template from database
            var emailFormat = await _approvalRepository.GetEmailFormatByTypeAsync("Request_approval");

            string emailSubject = emailFormat?.EmailSubject ?? subject;
            string emailBody = emailFormat?.EmailBody ?? body;

            // Build links
            var approvalLink = $"{_frontendUrl}/tickets/{workOrderId}";
            var appPath = $"{_frontendUrl}/tickets";

            // Replace $variable style placeholders (from Email_formats template)
            emailSubject = emailSubject
                .Replace("$requestid", workOrderId.ToString())
                .Replace("$requester", requesterName);

            emailBody = emailBody
                .Replace("$requestid", workOrderId.ToString())
                .Replace("$requester", requesterName)
                .Replace("$ApprovalLink", approvalLink)
                .Replace("[$ApprovalLink]", approvalLink)
                .Replace("$Apppath", appPath)
                .Replace("[$Apppath]", appPath);

            // Also replace {variable} style placeholders (fallback)
            emailBody = emailBody
                .Replace("{ApproverName}", approverName)
                .Replace("{WorkOrderId}", workOrderId.ToString())
                .Replace("{TicketNumber}", workOrderId.ToString())
                .Replace("{ApprovalLink}", approvalLink)
                .Replace("{RequesterName}", requesterName)
                .Replace("{EmailBody}", body)
                .Replace("{Message}", body);

            emailSubject = emailSubject
                .Replace("{WorkOrderId}", workOrderId.ToString())
                .Replace("{TicketNumber}", workOrderId.ToString());

            await _emailService.SendEmailAsync(toEmail, emailSubject, emailBody);
        }
        catch (Exception ex)
        {
            _logger.LogWarning(ex, "Failed to send approval email for WorkOrder {WorkOrderId}, continuing", workOrderId);
        }
    }
}
