using TicketingSystem.API.Middleware;
using TicketingSystem.API.Models.DTOs;
using TicketingSystem.API.Services.Interfaces;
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

    public ApprovalController(IApprovalService approvalService)
    {
        _approvalService = approvalService;
    }

    [HttpGet("workorder/{workOrderId}")]
    public async Task<ActionResult<ApiResponse<ApprovalSummary>>> GetByWorkOrderId(long workOrderId)
    {
        var result = await _approvalService.GetByWorkOrderIdAsync(workOrderId);
        return Ok(ApiResponse<ApprovalSummary>.Ok(result));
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
