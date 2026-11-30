using TicketingSystem.API.Models.DTOs;
using TicketingSystem.API.Models.Entities;
using TicketingSystem.API.Services;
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
    private readonly AttachmentPolicy _attachmentPolicy;

    public LookupController(ILookupService lookupService, AttachmentPolicy attachmentPolicy)
    {
        _lookupService = lookupService;
        _attachmentPolicy = attachmentPolicy;
    }

    /// <summary>
    /// DB-driven upload file-type policy (dbo.Finance_AttachmentType). The frontend
    /// reads this so every attachment box shows exactly the currently-accepted types.
    /// Add / block a type via usp_Finance_AttachmentType_Set and it reflects here
    /// (server cache ~60s) with no redeploy.
    /// </summary>
    [HttpGet("attachment-types")]
    public async Task<ActionResult<ApiResponse<object>>> GetAttachmentTypes()
    {
        var extensions = await _attachmentPolicy.GetAllowedListAsync();
        return Ok(ApiResponse<object>.Ok(new { extensions, maxFileMb = AttachmentPolicy.MaxFileMb }));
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

    // ── Finance universal taxonomy cascade (Section → MainCat → SubCat → Item) ──
    [HttpGet("finance/sections")]
    public async Task<ActionResult<ApiResponse<IEnumerable<FinanceSectionDTO>>>> GetFinanceSections([FromQuery] long? businessUnitId = null)
        => Ok(ApiResponse<IEnumerable<FinanceSectionDTO>>.Ok(await _lookupService.GetFinanceSectionsAsync(businessUnitId)));

    [HttpGet("finance/main-categories")]
    public async Task<ActionResult<ApiResponse<IEnumerable<FinanceTaxNameDTO>>>> GetFinanceMainCats([FromQuery] long businessUnitId, [FromQuery] int sectionId)
        => Ok(ApiResponse<IEnumerable<FinanceTaxNameDTO>>.Ok(await _lookupService.GetFinanceMainCategoriesAsync(businessUnitId, sectionId)));

    [HttpGet("finance/sub-categories")]
    public async Task<ActionResult<ApiResponse<IEnumerable<FinanceTaxNameDTO>>>> GetFinanceSubCats([FromQuery] long businessUnitId, [FromQuery] int sectionId, [FromQuery] string mainCat)
        => Ok(ApiResponse<IEnumerable<FinanceTaxNameDTO>>.Ok(await _lookupService.GetFinanceSubCategoriesAsync(businessUnitId, sectionId, mainCat ?? "")));

    [HttpGet("finance/items")]
    public async Task<ActionResult<ApiResponse<IEnumerable<FinanceTaxItemDTO>>>> GetFinanceItems([FromQuery] long businessUnitId, [FromQuery] int sectionId, [FromQuery] string mainCat, [FromQuery] string subCat)
        => Ok(ApiResponse<IEnumerable<FinanceTaxItemDTO>>.Ok(await _lookupService.GetFinanceItemsAsync(businessUnitId, sectionId, mainCat ?? "", subCat ?? "")));

    [HttpGet("finance/preview-duedate")]
    public async Task<ActionResult<ApiResponse<DueDatePreviewDTO>>> PreviewDueDate([FromQuery] int slaDays)
        => Ok(ApiResponse<DueDatePreviewDTO>.Ok(await _lookupService.PreviewDueDateAsync(slaDays)));

    // Email autocomplete for the Send-Email To/Cc fields (full Intranet directory + app users).
    [HttpGet("email-suggestions")]
    public async Task<ActionResult<ApiResponse<IEnumerable<EmailSuggestionDTO>>>> GetEmailSuggestions([FromQuery] string q)
        => Ok(ApiResponse<IEnumerable<EmailSuggestionDTO>>.Ok(await _lookupService.GetEmailSuggestionsAsync(q ?? "")));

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

    // Server-side searchable + paged. No params => full list (back-compat).
    // search => case-insensitive name filter; take => cap results (e.g. 10).
    [HttpGet("technicians")]
    public async Task<ActionResult<ApiResponse<IEnumerable<Technician>>>> GetTechnicians([FromQuery] string? search = null, [FromQuery] int take = 0)
    {
        IEnumerable<Technician> result = await _lookupService.GetTechniciansAsync();
        if (!string.IsNullOrWhiteSpace(search))
            result = result.Where(t => (t.TechnicianName ?? string.Empty).Contains(search, StringComparison.OrdinalIgnoreCase));
        result = result.OrderBy(t => t.TechnicianName);
        if (take > 0) result = result.Take(take);
        return Ok(ApiResponse<IEnumerable<Technician>>.Ok(result.ToList()));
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

    // Option lists for the All Tickets multi-select filters. These MUST come from a lookup and
    // not from the rows on screen: that list is server-side paged, so page-derived options only
    // ever offer what is already visible.
    [HttpGet("ticket-filters")]
    public async Task<ActionResult<ApiResponse<TicketFilterOptionsDTO>>> GetTicketFilterOptions()
    {
        var result = await _lookupService.GetTicketFilterOptionsAsync();
        return Ok(ApiResponse<TicketFilterOptionsDTO>.Ok(result));
    }

    // Option lists for the admin All Tasks multi-select filters (also server-side paged).
    [HttpGet("task-filters")]
    public async Task<ActionResult<ApiResponse<TaskFilterOptionsDTO>>> GetTaskFilterOptions()
    {
        var result = await _lookupService.GetTaskFilterOptionsAsync();
        return Ok(ApiResponse<TaskFilterOptionsDTO>.Ok(result));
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
