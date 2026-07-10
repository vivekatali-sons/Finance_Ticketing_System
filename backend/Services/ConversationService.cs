using TicketingSystem.API.Models.DTOs;
using TicketingSystem.API.Repositories.Interfaces;
using TicketingSystem.API.Services.Interfaces;
using TicketingSystem.API.Middleware;
using Microsoft.Extensions.Logging;

namespace TicketingSystem.API.Services;

public class ConversationService : IConversationService
{
    private readonly IConversationRepository _conversationRepository;
    private readonly IAttachmentRepository _attachmentRepository;
    private readonly IEmailService _emailService;
    private readonly IWorkOrderRepository _workOrderRepository;
    private readonly IFinanceTaskRepository _taskRepository;
    private readonly ILogger<ConversationService> _logger;

    public ConversationService(
        IConversationRepository conversationRepository,
        IAttachmentRepository attachmentRepository,
        IEmailService emailService,
        IWorkOrderRepository workOrderRepository,
        IFinanceTaskRepository taskRepository,
        ILogger<ConversationService> logger)
    {
        _conversationRepository = conversationRepository;
        _attachmentRepository = attachmentRepository;
        _emailService = emailService;
        _workOrderRepository = workOrderRepository;
        _taskRepository = taskRepository;
        _logger = logger;
    }

    // Split a "a@x.com, b@y.com; c@z.com" recipient field into trimmed addresses.
    private static IEnumerable<string> SplitAddrs(string? field) =>
        string.IsNullOrWhiteSpace(field)
            ? Enumerable.Empty<string>()
            : field.Split(new[] { ',', ';' }, StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries);

    // Keep the requester in the loop on every outgoing exchange: if they aren't
    // already a recipient (To or Cc), add them to Cc — so they stay in sync
    // without ever overriding the technician's chosen primary recipient.
    private static (string To, string? Cc) EnsureRequesterInLoop(string to, string? cc, string? requesterEmail)
    {
        if (string.IsNullOrWhiteSpace(requesterEmail)) return (to, cc);
        var req = requesterEmail.Trim();
        var already = SplitAddrs(to).Concat(SplitAddrs(cc))
            .Any(a => string.Equals(a, req, StringComparison.OrdinalIgnoreCase));
        if (already) return (to, cc);
        var newCc = string.IsNullOrWhiteSpace(cc) ? req : $"{cc.Trim().TrimEnd(',', ';')}, {req}";
        return (to, newCc);
    }

    public async Task<IEnumerable<ConversationListItemDTO>> GetByWorkOrderIdAsync(long workOrderId)
    {
        var conversations = await _conversationRepository.GetByWorkOrderIdAsync(workOrderId);

        return conversations.Select(c => new ConversationListItemDTO
        {
            ConversationId = c.ConversationId,
            ConvTitle = c.ConvTitle,
            CreatedOn = c.CreatedOn,
            ReceivedEmailId = c.ReceivedEmailId,
            SenderName = c.SenderName,
            IsIncoming = c.IsIncoming
        });
    }

    public async Task<ConversationDetailDTO?> GetByIdAsync(long conversationId)
    {
        try
        {
            _logger.LogInformation("Fetching conversation {Id} from repository", conversationId);
            var conversation = await _conversationRepository.GetByIdAsync(conversationId);

            if (conversation == null)
            {
                _logger.LogWarning("Conversation {Id} returned null from repository", conversationId);
                return null;
            }

            _logger.LogInformation("Conversation {Id} found, mapping to DTO", conversationId);
            return new ConversationDetailDTO
            {
                ConversationId = conversation.ConversationId,
                WorkOrderId = conversation.WorkOrderId,
                ConvTitle = conversation.ConvTitle,
                ConvBody = conversation.ConvBody,
                ReceivedEmailId = conversation.ReceivedEmailId,
                SenderName = conversation.SenderName,
                SenderEmail = conversation.SenderEmail,
                ConvTo = conversation.ConvTo,
                ConvCc = conversation.ConvCc,
                CreatedOn = conversation.CreatedOn,
                AttachmentPath = conversation.AttachmentPath,
                IsIncoming = conversation.IsIncoming
            };
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Error fetching conversation {Id}: {Message}", conversationId, ex.Message);
            throw;
        }
    }

    public async Task<long> CreateReplyAsync(CreateConversationReplyRequest request, long userId, List<string>? attachmentFilePaths)
    {
        // Closed (3) / Cancelled (602) tickets are locked: no messages can be sent.
        var lockWo = await _workOrderRepository.GetByIdAsync(request.WorkOrderId);
        if (lockWo != null && (lockWo.StatusId == 3 || lockWo.StatusId == 602))
            throw new ValidationException("This ticket is closed or cancelled. You cannot send messages on it.");

        try
        {
            // 0. Keep the requester in the loop on every exchange (To or Cc).
            string? requesterEmail = null;
            try { requesterEmail = await _workOrderRepository.GetRequesterEmailAsync(request.WorkOrderId); }
            catch (Exception ex) { _logger.LogWarning(ex, "Could not resolve requester email for WO {WorkOrderId}; sending as typed", request.WorkOrderId); }
            var (to, cc) = EnsureRequesterInLoop(request.To, request.Cc, requesterEmail);

            // 1. Create conversation record (stored with the final recipient set)
            var conversationId = await _conversationRepository.CreateAsync(
                request.WorkOrderId,
                to,
                cc,
                request.Subject,
                request.Body,
                userId
            );

            _logger.LogInformation("Conversation reply created with ID {ConversationId} for WorkOrder {WorkOrderId}",
                conversationId, request.WorkOrderId);

            // 2. Save attachment records
            if (attachmentFilePaths != null)
            {
                foreach (var filePath in attachmentFilePaths)
                {
                    var fileName = Path.GetFileName(filePath);
                    await _attachmentRepository.SaveConversationAttachmentAsync(
                        conversationId, request.WorkOrderId, fileName, filePath);
                }
            }

            // 3. Send email with attachments
            await _emailService.SendEmailWithAttachmentsAsync(
                to,
                cc,
                request.Subject,
                request.Body,
                attachmentFilePaths,
                request.WorkOrderId,
                "ConversationReply"
            );

            // 4. The technician is now waiting on a reply → pause the SLA clock.
            //    Best-effort: a pause hiccup must never fail the send. It resumes
            //    automatically (+due extension) when a reply threads back.
            try { await _workOrderRepository.PauseSlaForEmailAsync(request.WorkOrderId, userId); }
            catch (Exception ex) { _logger.LogWarning(ex, "SLA pause-on-send failed for WO {WorkOrderId} (continuing)", request.WorkOrderId); }

            // 5. Move the ticket to On Hold (awaiting requester reply). Runs AFTER the
            //    pause so the pause sees a still-active clock. Status flips back to In
            //    Progress automatically when the reply threads back. Best-effort.
            try { await _workOrderRepository.SetOnHoldForEmailAsync(request.WorkOrderId, userId); }
            catch (Exception ex) { _logger.LogWarning(ex, "On-hold-on-send failed for WO {WorkOrderId} (continuing)", request.WorkOrderId); }

            // 6. If sent from a task, put THAT task On Hold too (awaiting reply). The
            //    requester's reply resumes it via usp_FinanceSla_ResumeFromReply.
            if (request.TaskId.HasValue)
            {
                try { await _taskRepository.SetOnHoldForEmailAsync(request.TaskId.Value, (int)userId); }
                catch (Exception ex) { _logger.LogWarning(ex, "Task on-hold-on-send failed for Task {TaskId} (continuing)", request.TaskId); }
            }

            return conversationId;
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Error creating conversation reply for WorkOrder {WorkOrderId}", request.WorkOrderId);
            throw;
        }
    }
}
