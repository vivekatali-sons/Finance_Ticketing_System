using System.Security.Claims;
using TicketingSystem.API.Models.DTOs;
using TicketingSystem.API.Repositories.Interfaces;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace TicketingSystem.API.Controllers;

// Editable Task Assignment (Settings > Assignment > Task Assignment).
// Unlike the rest of finance-config (Admin-only), editing a task's assignee POOL is opened to
// Admin / Manager / Supervisor. Assignees-only: task flags/SLA are never touched here.
[ApiController]
[Route("api/admin/task-assignment")]
[Authorize(Roles = "Admin,Manager,Supervisor")]
public class FinanceTaskAssignmentController : ControllerBase
{
    private readonly IFinanceConfigRepository _repo;

    public FinanceTaskAssignmentController(IFinanceConfigRepository repo) => _repo = repo;

    private int CurrentUserId() => int.TryParse(User.FindFirst(ClaimTypes.NameIdentifier)?.Value, out var id) ? id : 0;

    // GET /api/admin/task-assignment — every predefined task + its assignee pool (+ ids for the editor).
    [HttpGet]
    public async Task<ActionResult<ApiResponse<IEnumerable<TaskAssignmentRowDTO>>>> List()
    {
        var rows = await _repo.ListTaskAssignmentAsync();
        return Ok(ApiResponse<IEnumerable<TaskAssignmentRowDTO>>.Ok(rows));
    }

    // POST /api/admin/task-assignment/set-assignees — replace a task's assignee pool.
    // Never-blank rule enforced here AND in the SP: at least one assignee is required.
    [HttpPost("set-assignees")]
    public async Task<ActionResult<ApiResponse<bool>>> SetAssignees([FromBody] SetTaskAssigneesRequest req)
    {
        var ids = (req.AssigneeIds ?? new List<int>()).Where(i => i > 0).Distinct().ToList();
        if (ids.Count == 0)
            return BadRequest(ApiResponse<bool>.Fail("A task must have at least one assignee."));
        if (string.IsNullOrWhiteSpace(req.TaskName) || string.IsNullOrWhiteSpace(req.Item))
            return BadRequest(ApiResponse<bool>.Fail("Task and item are required."));
        // Per-BU rule: an edit targets ONE row (one BU node). The item-wide cascade is opt-in only.
        if ((req.PredefinedTaskId ?? 0) <= 0 && !req.ApplyToAllBus)
            return BadRequest(ApiResponse<bool>.Fail("Select the business-unit row to edit."));
        req.AssigneeIds = ids;
        await _repo.SetTaskAssigneesAsync(req, CurrentUserId());
        return Ok(ApiResponse<bool>.Ok(true, "Assignees updated"));
    }
}
