using System.Security.Claims;
using TicketingSystem.API.Middleware;
using TicketingSystem.API.Models.DTOs;
using TicketingSystem.API.Services.Interfaces;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace TicketingSystem.API.Controllers;

[ApiController]
[Route("api/holidays")]
[Authorize]
public class HolidayController : ControllerBase
{
    private readonly IHolidayService _holidayService;

    public HolidayController(IHolidayService holidayService)
    {
        _holidayService = holidayService;
    }

    [HttpGet]
    [RequirePermission("holidays.view")]
    public async Task<ActionResult<ApiResponse<IEnumerable<HolidayDTO>>>> GetAll()
    {
        var result = await _holidayService.GetAllAsync();
        return Ok(ApiResponse<IEnumerable<HolidayDTO>>.Ok(result));
    }

    [HttpPost]
    [RequirePermission("holidays.manage")]
    public async Task<ActionResult<ApiResponse<int>>> Create([FromBody] CreateHolidayRequest request)
    {
        var holidayId = await _holidayService.CreateAsync(request);
        return Ok(ApiResponse<int>.Ok(holidayId, "Holiday created successfully"));
    }

    // POST (not DELETE): IIS blocks DELETE/PUT/PATCH in this deployment.
    [HttpPost("{id}/delete")]
    [RequirePermission("holidays.manage")]
    public async Task<ActionResult<ApiResponse<bool>>> Delete(int id)
    {
        var result = await _holidayService.DeleteAsync(id);
        return Ok(ApiResponse<bool>.Ok(result, "Holiday deleted successfully"));
    }

    [HttpGet("workinghours")]
    [RequirePermission("workinghours.view")]
    public async Task<ActionResult<ApiResponse<WorkingHoursDTO>>> GetWorkingHours()
    {
        var result = await _holidayService.GetWorkingHoursAsync();
        return Ok(ApiResponse<WorkingHoursDTO>.Ok(result!));
    }

    [HttpPost("workinghours")]
    [RequirePermission("workinghours.manage")]
    public async Task<ActionResult<ApiResponse<bool>>> UpdateWorkingHours([FromBody] WorkingHoursDTO request)
    {
        var result = await _holidayService.UpdateWorkingHoursAsync(request);
        return Ok(ApiResponse<bool>.Ok(result, "Working hours updated successfully"));
    }

    // ── Technician leaves (date ranges) — drive the BRS/FA primary→backup fallback ──
    [HttpGet("technician-leaves")]
    [RequirePermission("holidays.view")]
    public async Task<ActionResult<ApiResponse<IEnumerable<TechnicianLeaveDTO>>>> GetTechnicianLeaves()
    {
        var result = await _holidayService.GetTechnicianLeavesAsync();
        return Ok(ApiResponse<IEnumerable<TechnicianLeaveDTO>>.Ok(result));
    }

    [HttpPost("technician-leaves")]
    [RequirePermission("holidays.manage")]
    public async Task<ActionResult<ApiResponse<int>>> CreateTechnicianLeave([FromBody] CreateTechnicianLeaveRequest request)
    {
        long? createdBy = long.TryParse(User.FindFirst(ClaimTypes.NameIdentifier)?.Value, out var uid) ? uid : null;
        var leaveId = await _holidayService.CreateTechnicianLeaveAsync(request, createdBy);
        return Ok(ApiResponse<int>.Ok(leaveId, "Leave added"));
    }

    // POST (not DELETE): IIS blocks DELETE/PUT/PATCH in this deployment.
    [HttpPost("technician-leaves/{id}/delete")]
    [RequirePermission("holidays.manage")]
    public async Task<ActionResult<ApiResponse<bool>>> DeleteTechnicianLeave(int id)
    {
        var result = await _holidayService.DeleteTechnicianLeaveAsync(id);
        return Ok(ApiResponse<bool>.Ok(result, "Leave removed"));
    }
}
