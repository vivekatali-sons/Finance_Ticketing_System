using TicketingSystem.API.Models.DTOs;
using TicketingSystem.API.Services.Interfaces;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace TicketingSystem.API.Controllers;

[ApiController]
[Route("api/dashboard")]
[Authorize]
public class DashboardController : ControllerBase
{
    private readonly IDashboardService _dashboardService;

    public DashboardController(IDashboardService dashboardService)
    {
        _dashboardService = dashboardService;
    }

    /// <summary>
    /// Get dashboard summary. Pass technicianId for individual view, omit for manager/all view.
    /// </summary>
    [HttpGet("summary")]
    public async Task<ActionResult<ApiResponse<DashboardResponse>>> GetSummary([FromQuery] long? technicianId, [FromQuery] int? year)
    {
        var result = await _dashboardService.GetSummaryAsync(technicianId, year);
        return Ok(ApiResponse<DashboardResponse>.Ok(result));
    }
}
