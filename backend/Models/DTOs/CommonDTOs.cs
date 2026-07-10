namespace TicketingSystem.API.Models.DTOs;

// ── Finance universal taxonomy (Section → MainCat → SubCat → Item) ──
public class FinanceSectionDTO
{
    public int SectionId { get; set; }
    public string Code { get; set; } = string.Empty;
    public string Name { get; set; } = string.Empty;
}

// Used for both main-category and sub-category cascade levels (name + code).
public class FinanceTaxNameDTO
{
    public string MainCatName { get; set; } = string.Empty;
    public string? MainCatCode { get; set; }
    public string SubCatName { get; set; } = string.Empty;
    public string? SubCatCode { get; set; }
}

public class FinanceTaxItemDTO
{
    public long TaxonomyId { get; set; }
    public string ItemName { get; set; } = string.Empty;
    public string? SlaText { get; set; }
    public int? SlaDays { get; set; }
    public string? Priority { get; set; }
    public bool AttachmentsRequired { get; set; }
    public string? AttachmentsHint { get; set; }
    // Extra SLA days contributed by this node's mandatory sub-tasks (0 if none),
    // so the create-page preview can show the true end-to-end SLA.
    public int? MandatoryTaskSlaDays { get; set; }
}

public class DueDatePreviewDTO
{
    public int SlaDays { get; set; }
    public DateTime? DueDate { get; set; }
}

// One email-autocomplete suggestion (from the Intranet directory + app users).
public class EmailSuggestionDTO
{
    public string? Name { get; set; }
    public string? Email { get; set; }
}

public class ApiResponse<T>
{
    public bool Success { get; set; }
    public string? Message { get; set; }
    public T? Data { get; set; }

    public static ApiResponse<T> Ok(T data, string? message = null) => new()
    {
        Success = true,
        Data = data,
        Message = message
    };

    public static ApiResponse<T> Fail(string message) => new()
    {
        Success = false,
        Message = message
    };
}

public class LookupItem
{
    public long Id { get; set; }
    public string Name { get; set; } = string.Empty;
    public string? Description { get; set; }
    public bool IsActive { get; set; } = true;

    // Set only on Category lookup items. Null for non-category lookups so the
    // payload stays small and JSON serialization omits the field where it's
    // not meaningful (configured via JsonIgnoreCondition.WhenWritingNull).
    public bool? AttachmentsRequired { get; set; }
}

// Item is the leaf of the Finance taxonomy (BU → Category → Sub-Category → Item).
// SLA and auto-assignment hang off this level. The SLA fields are denormalised
// onto the lookup payload so the cascading dropdown can show the SLA hint as
// soon as the user picks an item, without a second round-trip — the dedicated
// /sla/item/{id} endpoint is still available for richer detail.
public class ItemLookupItem
{
    public long Id { get; set; }
    public string Name { get; set; } = string.Empty;
    public long SubCategoryId { get; set; }
    public string? SlaText { get; set; }
    public int? ResolutionDays { get; set; }
    public int? ResolutionHours { get; set; }
    public bool IsActive { get; set; } = true;
}

public class ItemSlaDTO
{
    public long ItemId { get; set; }
    public string ItemName { get; set; } = string.Empty;
    public string? SlaText { get; set; }
    public int? ResolutionDays { get; set; }
    public int? ResolutionHours { get; set; }
}

// Admin → Business Units CRUD DTOs. Returned shape mirrors the lookup payload
// (id/name/code) plus IsActive so the admin table can render the toggle.
public class BusinessUnitDTO
{
    public long Id { get; set; }
    public string Name { get; set; } = string.Empty;
    public string? BUCode { get; set; }
    public bool IsActive { get; set; }
}

public class CreateBusinessUnitRequest
{
    public string Name { get; set; } = string.Empty;
    public string? BUCode { get; set; }
    public bool IsActive { get; set; } = true;
}

public class UpdateBusinessUnitRequest
{
    public string Name { get; set; } = string.Empty;
    public string? BUCode { get; set; }
    public bool IsActive { get; set; }
}

public class ToggleActiveRequest
{
    public bool IsActive { get; set; }
}

public class SelectOption
{
    public string Value { get; set; } = string.Empty;
    public string Label { get; set; } = string.Empty;
}

// Aggregated filter lookups returned by GET /api/lookup/all. Frontend caches
// this in AuthContext on bootstrap so dropdowns never derive from the visible
// page (matches the LegalDesk pattern).
public class LookupsBundle
{
    public IEnumerable<LookupItem> Statuses { get; set; } = Array.Empty<LookupItem>();
    public IEnumerable<LookupItem> Priorities { get; set; } = Array.Empty<LookupItem>();
    public IEnumerable<LookupItem> Categories { get; set; } = Array.Empty<LookupItem>();
    public IEnumerable<TechnicianLookup> Technicians { get; set; } = Array.Empty<TechnicianLookup>();
}

public class TechnicianLookup
{
    public long Id { get; set; }
    public string Name { get; set; } = string.Empty;
    public bool IsActive { get; set; } = true;
}

// Filter-option lists for the All Tickets page. Both are derived from the SAME expressions
// usp_WorkOrder_List renders (COALESCE over the taxonomy fallback), so an option can never
// come back "No matches" and a visible value can never be missing an option.
public class TicketFilterOptionsDTO
{
    public List<string> SubCategoryNames { get; set; } = new();
    public List<string> CreatedByNames { get; set; } = new();
}

// Filter-option lists for the admin All Tasks page. Same guarantee as TicketFilterOptionsDTO:
// derived from the expressions usp_FinanceTask_ListByAssignee renders and filters on.
public class TaskFilterOptionsDTO
{
    public List<string> CategoryNames { get; set; } = new();
    public List<string> SubCategoryNames { get; set; } = new();
}
