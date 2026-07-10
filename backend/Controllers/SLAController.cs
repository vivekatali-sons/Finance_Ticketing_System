using System.Security.Claims;
using TicketingSystem.API.Middleware;
using TicketingSystem.API.Models.DTOs;
using TicketingSystem.API.Services.Interfaces;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace TicketingSystem.API.Controllers;

[ApiController]
[Route("api/sla")]
[Authorize]
public class SLAController : ControllerBase
{
    private readonly ISLAService _slaService;

    public SLAController(ISLAService slaService)
    {
        _slaService = slaService;
    }

    private int CurrentUserId() => int.TryParse(User.FindFirst(ClaimTypes.NameIdentifier)?.Value, out var id) ? id : 0;

    [HttpGet]
    [RequirePermission("sla.view")]
    public async Task<ActionResult<ApiResponse<SLAListResponse>>> GetAll([FromQuery] SLAListRequest request)
    {
        var result = await _slaService.GetAllAsync(request);
        return Ok(ApiResponse<SLAListResponse>.Ok(result));
    }

    [HttpGet("{id}")]
    [RequirePermission("sla.view")]
    public async Task<ActionResult<ApiResponse<SLAListItemDTO>>> GetById(long id)
    {
        var result = await _slaService.GetByIdAsync(id);
        if (result == null)
        {
            return NotFound(ApiResponse<SLAListItemDTO>.Fail($"SLA {id} not found"));
        }
        return Ok(ApiResponse<SLAListItemDTO>.Ok(result));
    }

    [HttpGet("item/{itemId}")]
    [RequirePermission("sla.view")]
    public async Task<ActionResult<ApiResponse<SLAListItemDTO>>> GetByItem(long itemId)
    {
        var result = await _slaService.GetByItemAsync(itemId);
        if (result == null)
        {
            return NotFound(ApiResponse<SLAListItemDTO>.Fail("No SLA found for this item"));
        }
        return Ok(ApiResponse<SLAListItemDTO>.Ok(result));
    }

    [HttpPost]
    [RequirePermission("sla.manage")]
    public async Task<ActionResult<ApiResponse<long>>> Create([FromBody] CreateSLARequest request)
    {
        var slaId = await _slaService.CreateAsync(request, CurrentUserId());
        return CreatedAtAction(
            nameof(GetById),
            new { id = slaId },
            ApiResponse<long>.Ok(slaId, "SLA created successfully")
        );
    }

    [HttpPost("{id}")]
    [RequirePermission("sla.manage")]
    public async Task<ActionResult<ApiResponse<bool>>> Update(long id, [FromBody] UpdateSLARequest request)
    {
        var result = await _slaService.UpdateAsync(id, request, CurrentUserId());
        return Ok(ApiResponse<bool>.Ok(result, "SLA updated successfully"));
    }

    // POST (not DELETE): IIS blocks DELETE/PUT/PATCH in this deployment.
    [HttpPost("{id}/delete")]
    [RequirePermission("sla.manage")]
    public async Task<ActionResult<ApiResponse<bool>>> Delete(long id)
    {
        var result = await _slaService.DeleteAsync(id, CurrentUserId());
        return Ok(ApiResponse<bool>.Ok(result, "SLA deleted successfully"));
    }
}
