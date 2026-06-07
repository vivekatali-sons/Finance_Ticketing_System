using TicketingSystem.API.Models.DTOs;
using TicketingSystem.API.Repositories.Interfaces;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;

namespace TicketingSystem.API.Controllers;

// Admin-only CRUD over the Finance auto-assignment matrix. The actual pick
// at ticket-create time happens inside the SP, so this controller is purely
// for the admin UI to configure who's eligible per Item.
[ApiController]
[Route("api/admin/auto-assignment")]
[Authorize(Roles = "Admin")]
public class FinanceAssignmentAdminController : ControllerBase
{
    private readonly IFinanceAssignmentRepository _repo;

    public FinanceAssignmentAdminController(IFinanceAssignmentRepository repo)
    {
        _repo = repo;
    }

    [HttpGet]
    public async Task<ActionResult<ApiResponse<IEnumerable<AutoAssignmentRuleDTO>>>> List()
    {
        var result = await _repo.ListAsync();
        return Ok(ApiResponse<IEnumerable<AutoAssignmentRuleDTO>>.Ok(result));
    }

    [HttpPost]
    public async Task<ActionResult<ApiResponse<bool>>> Add([FromBody] AddAssignmentRuleRequest request)
    {
        try
        {
            await _repo.AddAsync(request.ItemId, request.TechnicianId);
            return Ok(ApiResponse<bool>.Ok(true, "Assignment rule saved"));
        }
        catch (SqlException ex) when (ex.Number is 50020 or 50021)
        {
            return NotFound(ApiResponse<bool>.Fail(ex.Message));
        }
    }

    [HttpPost("{assignmentId}/delete")]
    public async Task<ActionResult<ApiResponse<bool>>> Remove(long assignmentId)
    {
        try
        {
            await _repo.RemoveAsync(assignmentId);
            return Ok(ApiResponse<bool>.Ok(true, "Assignment rule removed"));
        }
        catch (SqlException ex) when (ex.Number == 50022)
        {
            return NotFound(ApiResponse<bool>.Fail(ex.Message));
        }
    }
}
