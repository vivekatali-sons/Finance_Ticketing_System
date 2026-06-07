using TicketingSystem.API.Models.DTOs;
using TicketingSystem.API.Services.Interfaces;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;

namespace TicketingSystem.API.Controllers;

// Admin-only CRUD over BusinessUnitDefinition. Mounted under /api/admin/...
// to keep the lookup namespace clean (lookups are read-only public reads;
// writes live here).
[ApiController]
[Route("api/admin/business-units")]
[Authorize(Roles = "Admin")]
public class BusinessUnitAdminController : ControllerBase
{
    private readonly ILookupService _lookupService;

    public BusinessUnitAdminController(ILookupService lookupService)
    {
        _lookupService = lookupService;
    }

    [HttpGet]
    public async Task<ActionResult<ApiResponse<IEnumerable<BusinessUnitDTO>>>> GetAll()
    {
        var result = await _lookupService.GetAllBusinessUnitsAsync();
        return Ok(ApiResponse<IEnumerable<BusinessUnitDTO>>.Ok(result));
    }

    [HttpGet("{id}")]
    public async Task<ActionResult<ApiResponse<BusinessUnitDTO>>> GetById(long id)
    {
        var result = await _lookupService.GetBusinessUnitByIdAsync(id);
        if (result == null) return NotFound(ApiResponse<BusinessUnitDTO>.Fail($"Business unit {id} not found"));
        return Ok(ApiResponse<BusinessUnitDTO>.Ok(result));
    }

    [HttpPost]
    public async Task<ActionResult<ApiResponse<BusinessUnitDTO>>> Create([FromBody] CreateBusinessUnitRequest request)
    {
        try
        {
            var created = await _lookupService.CreateBusinessUnitAsync(request);
            return Ok(ApiResponse<BusinessUnitDTO>.Ok(created, "Business unit created"));
        }
        catch (ArgumentException ex)
        {
            return BadRequest(ApiResponse<BusinessUnitDTO>.Fail(ex.Message));
        }
        catch (SqlException ex) when (ex.Number == 50001)
        {
            // Surfaced from usp_BusinessUnit_Create when the name collides.
            return Conflict(ApiResponse<BusinessUnitDTO>.Fail(ex.Message));
        }
    }

    // POST (not PUT) to match the WebDAV-friendly convention used by the rest
    // of this API — see comment in frontend api.ts about IIS blocking PUT.
    [HttpPost("{id}")]
    public async Task<ActionResult<ApiResponse<BusinessUnitDTO>>> Update(long id, [FromBody] UpdateBusinessUnitRequest request)
    {
        try
        {
            var updated = await _lookupService.UpdateBusinessUnitAsync(id, request);
            return Ok(ApiResponse<BusinessUnitDTO>.Ok(updated, "Business unit updated"));
        }
        catch (ArgumentException ex)
        {
            return BadRequest(ApiResponse<BusinessUnitDTO>.Fail(ex.Message));
        }
        catch (SqlException ex) when (ex.Number == 50002)
        {
            return NotFound(ApiResponse<BusinessUnitDTO>.Fail(ex.Message));
        }
        catch (SqlException ex) when (ex.Number == 50003)
        {
            return Conflict(ApiResponse<BusinessUnitDTO>.Fail(ex.Message));
        }
    }

    [HttpPost("{id}/toggle-active")]
    public async Task<ActionResult<ApiResponse<bool>>> ToggleActive(long id, [FromBody] ToggleActiveRequest request)
    {
        try
        {
            await _lookupService.ToggleBusinessUnitActiveAsync(id, request.IsActive);
            return Ok(ApiResponse<bool>.Ok(true, request.IsActive ? "Activated" : "Deactivated"));
        }
        catch (SqlException ex) when (ex.Number == 50002)
        {
            return NotFound(ApiResponse<bool>.Fail(ex.Message));
        }
    }

    [HttpPost("{id}/delete")]
    public async Task<ActionResult<ApiResponse<bool>>> Delete(long id)
    {
        try
        {
            await _lookupService.DeleteBusinessUnitAsync(id);
            return Ok(ApiResponse<bool>.Ok(true, "Business unit deleted"));
        }
        catch (SqlException ex) when (ex.Number == 50002)
        {
            return NotFound(ApiResponse<bool>.Fail(ex.Message));
        }
    }
}
