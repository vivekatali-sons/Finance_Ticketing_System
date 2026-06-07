using TicketingSystem.API.Models.DTOs;
using TicketingSystem.API.Models.Entities;
using TicketingSystem.API.Services.Interfaces;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace TicketingSystem.API.Controllers;

[ApiController]
[Route("api/lookup")]
[Authorize]
public class LookupController : ControllerBase
{
    private readonly ILookupService _lookupService;

    public LookupController(ILookupService lookupService)
    {
        _lookupService = lookupService;
    }

    /// <summary>
    /// Aggregated filter lookups (Statuses + Priorities + Categories + Technicians).
    /// Frontend fetches once on bootstrap and caches in AuthContext.
    /// </summary>
    [HttpGet("all")]
    public async Task<ActionResult<ApiResponse<LookupsBundle>>> GetFilterLookups()
    {
        var result = await _lookupService.GetFilterLookupsAsync();
        Response.Headers["Cache-Control"] = "private, max-age=600, stale-while-revalidate=60";
        return Ok(ApiResponse<LookupsBundle>.Ok(result));
    }

    [HttpGet("statuses")]
    public async Task<ActionResult<ApiResponse<IEnumerable<LookupItem>>>> GetStatuses()
    {
        var result = await _lookupService.GetStatusesAsync();
        return Ok(ApiResponse<IEnumerable<LookupItem>>.Ok(result));
    }

    [HttpGet("statuses/active")]
    public async Task<ActionResult<ApiResponse<IEnumerable<LookupItem>>>> GetActiveStatuses()
    {
        var result = await _lookupService.GetActiveStatusesAsync();
        return Ok(ApiResponse<IEnumerable<LookupItem>>.Ok(result));
    }

    [HttpGet("statusreasons/{statusId}")]
    public async Task<ActionResult<ApiResponse<IEnumerable<StatusReasonDefinition>>>> GetStatusReasons(long statusId)
    {
        var result = await _lookupService.GetStatusReasonsAsync(statusId);
        return Ok(ApiResponse<IEnumerable<StatusReasonDefinition>>.Ok(result));
    }

    [HttpGet("priorities")]
    public async Task<ActionResult<ApiResponse<IEnumerable<LookupItem>>>> GetPriorities()
    {
        var result = await _lookupService.GetPrioritiesAsync();
        return Ok(ApiResponse<IEnumerable<LookupItem>>.Ok(result));
    }

    [HttpGet("categories")]
    public async Task<ActionResult<ApiResponse<IEnumerable<LookupItem>>>> GetCategories()
    {
        var result = await _lookupService.GetCategoriesAsync();
        return Ok(ApiResponse<IEnumerable<LookupItem>>.Ok(result));
    }

    [HttpGet("subcategories/{categoryId}")]
    public async Task<ActionResult<ApiResponse<IEnumerable<LookupItem>>>> GetSubCategories(long categoryId)
    {
        var result = await _lookupService.GetSubCategoriesAsync(categoryId);
        return Ok(ApiResponse<IEnumerable<LookupItem>>.Ok(result));
    }

    [HttpGet("business-units")]
    public async Task<ActionResult<ApiResponse<IEnumerable<LookupItem>>>> GetBusinessUnits()
    {
        var result = await _lookupService.GetBusinessUnitsAsync();
        return Ok(ApiResponse<IEnumerable<LookupItem>>.Ok(result));
    }

    [HttpGet("items/{subCategoryId}")]
    public async Task<ActionResult<ApiResponse<IEnumerable<ItemLookupItem>>>> GetItems(long subCategoryId)
    {
        var result = await _lookupService.GetItemsBySubCategoryAsync(subCategoryId);
        return Ok(ApiResponse<IEnumerable<ItemLookupItem>>.Ok(result));
    }

    [HttpGet("items/{itemId}/sla")]
    public async Task<ActionResult<ApiResponse<ItemSlaDTO>>> GetItemSla(long itemId)
    {
        var result = await _lookupService.GetSlaByItemAsync(itemId);
        if (result == null)
        {
            return NotFound(ApiResponse<ItemSlaDTO>.Fail($"Item {itemId} not found or has no SLA"));
        }
        return Ok(ApiResponse<ItemSlaDTO>.Ok(result));
    }

    [HttpGet("technicians")]
    public async Task<ActionResult<ApiResponse<IEnumerable<Technician>>>> GetTechnicians()
    {
        var result = await _lookupService.GetTechniciansAsync();
        return Ok(ApiResponse<IEnumerable<Technician>>.Ok(result));
    }

    [HttpGet("techniciangroups")]
    public async Task<ActionResult<ApiResponse<IEnumerable<LookupItem>>>> GetTechnicianGroups()
    {
        var result = await _lookupService.GetTechnicianGroupsAsync();
        return Ok(ApiResponse<IEnumerable<LookupItem>>.Ok(result));
    }

    [HttpGet("requesters")]
    public async Task<ActionResult<ApiResponse<IEnumerable<Requester>>>> SearchRequesters([FromQuery] string search)
    {
        var result = await _lookupService.SearchRequestersAsync(search ?? "");
        return Ok(ApiResponse<IEnumerable<Requester>>.Ok(result));
    }

    [HttpGet("requesters/all")]
    public async Task<ActionResult<ApiResponse<IEnumerable<Requester>>>> GetAllRequesters()
    {
        var result = await _lookupService.GetAllRequestersAsync();
        return Ok(ApiResponse<IEnumerable<Requester>>.Ok(result));
    }

    [HttpGet("requesters/by-email")]
    public async Task<ActionResult<ApiResponse<Requester?>>> GetRequesterByEmail([FromQuery] string email)
    {
        var result = await _lookupService.GetRequesterByEmailAsync(email ?? "");
        return Ok(ApiResponse<Requester?>.Ok(result));
    }

    [HttpGet("sites")]
    public async Task<ActionResult<ApiResponse<IEnumerable<LookupItem>>>> GetSites()
    {
        var result = await _lookupService.GetSitesAsync();
        return Ok(ApiResponse<IEnumerable<LookupItem>>.Ok(result));
    }

    [HttpGet("requesttypes")]
    public async Task<ActionResult<ApiResponse<IEnumerable<LookupItem>>>> GetRequestTypes()
    {
        var result = await _lookupService.GetRequestTypesAsync();
        return Ok(ApiResponse<IEnumerable<LookupItem>>.Ok(result));
    }

    [HttpGet("modes")]
    public async Task<ActionResult<ApiResponse<IEnumerable<LookupItem>>>> GetModes()
    {
        var result = await _lookupService.GetModesAsync();
        return Ok(ApiResponse<IEnumerable<LookupItem>>.Ok(result));
    }
}
