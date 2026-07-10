using TicketingSystem.API.Models.DTOs;
using TicketingSystem.API.Services.Interfaces;
using TicketingSystem.API.Middleware;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace TicketingSystem.API.Controllers;

[ApiController]
[Route("api/dashboard")]
[Authorize]
// The dashboard is gated on dashboard.view (Admin / Manager / Supervisor / BPO).
// An Assignee does not hold it -> no dashboard access (frontend hides it too).
[RequirePermission("dashboard.view")]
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

    // GET /api/dashboard/tickets-by-bu — open tickets per Business Unit (new-system only),
    // for the full-width Dashboard chart.
    [HttpGet("tickets-by-bu")]
    public async Task<ActionResult<ApiResponse<IEnumerable<TicketsByBuDTO>>>> TicketsByBu()
    {
        var result = await _dashboardService.GetTicketsByBusinessUnitAsync();
        return Ok(ApiResponse<IEnumerable<TicketsByBuDTO>>.Ok(result));
    }

    // GET /api/dashboard/tickets-by-status?year= — dynamic status breakdown for the donut.
    [HttpGet("tickets-by-status")]
    public async Task<ActionResult<ApiResponse<IEnumerable<TicketsByStatusDTO>>>> TicketsByStatus([FromQuery] int? year)
    {
        var result = await _dashboardService.GetTicketsByStatusAsync(year);
        return Ok(ApiResponse<IEnumerable<TicketsByStatusDTO>>.Ok(result));
    }

    // GET /api/dashboard/section-category?year= — categories grouped under each section.
    [HttpGet("section-category")]
    public async Task<ActionResult<ApiResponse<IEnumerable<SectionCategoryDTO>>>> SectionCategory([FromQuery] int? year)
    {
        var result = await _dashboardService.GetSectionCategoryBreakdownAsync(year);
        return Ok(ApiResponse<IEnumerable<SectionCategoryDTO>>.Ok(result));
    }

    // GET /api/dashboard/drilldown — accurate KPI-card drill-down (new-system tickets,
    // matching statuses/overdue), paginated + section bifurcation.
    [HttpGet("drilldown")]
    public async Task<ActionResult<ApiResponse<DrilldownResponse>>> Drilldown(
        [FromQuery] int? year, [FromQuery] string? statuses, [FromQuery] bool overdue = false,
        [FromQuery] int? sectionId = null, [FromQuery] long? businessUnitId = null, [FromQuery] long? technicianId = null,
        [FromQuery] string? search = null, [FromQuery] int page = 1, [FromQuery] int pageSize = 10)
    {
        var result = await _dashboardService.GetTicketDrilldownAsync(year, statuses, overdue, sectionId, businessUnitId, technicianId, search, page, pageSize);
        return Ok(ApiResponse<DrilldownResponse>.Ok(result));
    }
}
