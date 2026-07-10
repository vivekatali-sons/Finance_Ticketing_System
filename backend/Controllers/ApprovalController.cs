using TicketingSystem.API.Middleware;
using TicketingSystem.API.Models.DTOs;
using TicketingSystem.API.Services.Interfaces;
using TicketingSystem.API.Repositories.Interfaces;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using System.Security.Claims;

namespace TicketingSystem.API.Controllers;

[ApiController]
[Route("api/approvals")]
[Authorize]
public class ApprovalController : ControllerBase
{
    private readonly IApprovalService _approvalService;
    private readonly IFinanceTaskRepository _taskRepo;

    public ApprovalController(IApprovalService approvalService, IFinanceTaskRepository taskRepo)
    {
        _approvalService = approvalService;
        _taskRepo = taskRepo;
    }

    private bool IsAdmin() => User.IsInRole("Admin") || User.FindFirst(ClaimTypes.Role)?.Value == "Admin";
    private int CurrentUserId() => int.TryParse(User.FindFirst(ClaimTypes.NameIdentifier)?.Value, out var u) ? u : 0;

    [HttpGet("workorder/{workOrderId}")]
    public async Task<ActionResult<ApiResponse<ApprovalSummary>>> GetByWorkOrderId(long workOrderId)
    {
        var result = await _approvalService.GetByWorkOrderIdAsync(workOrderId);
        return Ok(ApiResponse<ApprovalSummary>.Ok(result));
    }

    // GET /api/approvals/pending — ticket approvals awaiting the current user (My Approvals).
    [HttpGet("pending")]
    public async Task<ActionResult<ApiResponse<IEnumerable<PendingTicketApproval>>>> Pending()
    {
        long.TryParse(User.FindFirst(ClaimTypes.NameIdentifier)?.Value, out var uid);
        var result = await _approvalService.ListPendingForUserAsync(uid);
        return Ok(ApiResponse<IEnumerable<PendingTicketApproval>>.Ok(result));
    }

    // GET /api/approvals/pending-all — ADMIN: every pending ticket approval (any approver).
    [HttpGet("pending-all")]
    public async Task<ActionResult<ApiResponse<IEnumerable<PendingTicketApproval>>>> PendingAll()
    {
        if (!IsAdmin()) return Forbid();
        long.TryParse(User.FindFirst(ClaimTypes.NameIdentifier)?.Value, out var uid);
        var result = await _approvalService.ListPendingForUserAsync(uid, scopeAll: true);
        return Ok(ApiResponse<IEnumerable<PendingTicketApproval>>.Ok(result));
    }

    // POST /api/approvals/reassign-bulk — ADMIN: reassign the pending approver on many task/ticket
    // approvals; targets are round-robined across the selected items.
    [HttpPost("reassign-bulk")]
    public async Task<ActionResult<ApiResponse<BulkReassignResult>>> ReassignBulk([FromBody] BulkReassignApprovalRequest request)
    {
        if (!IsAdmin()) return Forbid();
        var targets = (request.TargetUserIds ?? new()).Distinct().ToList();
        var items = request.Items ?? new();
        if (items.Count == 0 || targets.Count == 0)
            return BadRequest(ApiResponse<BulkReassignResult>.Fail("Select at least one approval and one target approver."));
        long me = CurrentUserId();
        var res = new BulkReassignResult();
        for (int i = 0; i < items.Count; i++)
        {
            res.Total++;
            var it = items[i]; var target = targets[i % targets.Count];
            try
            {
                if (string.Equals(it.Kind, "ticket", StringComparison.OrdinalIgnoreCase))
                    await _approvalService.ReassignApproverAsync(it.Id, target, me, request.Reason);
                else
                    await _taskRepo.ReassignApproverAsync(it.Id, target, (int)me, request.Reason);
                res.Reassigned++;
            }
            catch { res.Failed++; res.FailedIds.Add(it.Id); }
        }
        return Ok(ApiResponse<BulkReassignResult>.Ok(res, $"{res.Reassigned} of {res.Total} reassigned"));
    }

    [HttpPost]
    [RequirePermission("tickets.send_approval")]
    public async Task<ActionResult<ApiResponse<bool>>> Create([FromBody] CreateApprovalRequest request)
    {
        var userIdClaim = User.FindFirst(ClaimTypes.NameIdentifier)?.Value;
        var createdBy = long.TryParse(userIdClaim, out var userId) ? userId : 1;

        var result = await _approvalService.CreateApprovalsAsync(request, createdBy);
        if (result)
        {
            return Ok(ApiResponse<bool>.Ok(true, "Approval request sent successfully"));
        }
        return BadRequest(ApiResponse<bool>.Fail("Failed to create approval request"));
    }

    [HttpPost("{approvalId}/status")]
    public async Task<ActionResult<ApiResponse<ApprovalStatusUpdateResult>>> UpdateStatus(
        long approvalId,
        [FromBody] UpdateApprovalStatusRequest request)
    {
        var userIdClaim = User.FindFirst(ClaimTypes.NameIdentifier)?.Value;
        var actionByUserId = long.TryParse(userIdClaim, out var uid) ? uid : (long?)null;
        var result = await _approvalService.UpdateStatusAsync(approvalId, request, actionByUserId);
        if (result != null)
        {
            return Ok(ApiResponse<ApprovalStatusUpdateResult>.Ok(result, "Approval status updated successfully"));
        }
        return NotFound(ApiResponse<ApprovalStatusUpdateResult>.Fail("Approval not found"));
    }

    [HttpGet("email-formats")]
    public async Task<ActionResult<ApiResponse<IEnumerable<EmailFormatDTO>>>> GetEmailFormats()
    {
        var result = await _approvalService.GetEmailFormatsAsync();
        return Ok(ApiResponse<IEnumerable<EmailFormatDTO>>.Ok(result));
    }

    [HttpGet("email-formats/{formatType}")]
    public async Task<ActionResult<ApiResponse<EmailFormatDTO>>> GetEmailFormatByType(string formatType)
    {
        var result = await _approvalService.GetEmailFormatByTypeAsync(formatType);
        if (result != null)
        {
            return Ok(ApiResponse<EmailFormatDTO>.Ok(result));
        }
        return NotFound(ApiResponse<EmailFormatDTO>.Fail($"Email format '{formatType}' not found"));
    }
}
