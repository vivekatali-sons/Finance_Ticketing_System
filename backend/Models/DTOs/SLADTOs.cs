namespace TicketingSystem.API.Models.DTOs;

public class SLAListItemDTO
{
    public long SLAId { get; set; }
    public string? SLAName { get; set; }
    public long? CategoryId { get; set; }
    public string? CategoryName { get; set; }
    public long? SubCategoryId { get; set; }
    public string? SubCategoryName { get; set; }
    public long? ItemId { get; set; }
    public string? ItemName { get; set; }
    public int ResolutionDays { get; set; }
    public int ResolutionHours { get; set; }
    public bool IsActive { get; set; }
}

// Server-side paged/filtered SLA list (the SLA Configuration page). Section is the
// Finance section code (AP/AR/BRS/FA); Search matches category/sub-category/item.
public class SLAListRequest
{
    public string? Section { get; set; }
    public string? Search { get; set; }
    public bool OnlyBlank { get; set; } = false;
    public int Page { get; set; } = 1;
    public int PageSize { get; set; } = 25;
}

public class SLAListResponse
{
    public List<SLAListItemDTO> Items { get; set; } = new();
    public int TotalCount { get; set; }
    // GLOBAL count of active items with no SLA (for the top warning banner), independent
    // of the current page/section filter.
    public int BlankCount { get; set; }
    public int Page { get; set; }
    public int PageSize { get; set; }
    public int TotalPages => PageSize > 0 ? (int)Math.Ceiling((double)TotalCount / PageSize) : 0;
}

// Finance SLAs are keyed by Item (the taxonomy leaf). Category + SubCategory
// IDs aren't needed in the create payload — they're derived from the Item.
public class CreateSLARequest
{
    public long ItemId { get; set; }
    public string SLAName { get; set; } = string.Empty;
    public int ResolutionDays { get; set; }
    public int ResolutionHours { get; set; }
    public bool IsActive { get; set; } = true;
}

public class UpdateSLARequest
{
    public string? SLAName { get; set; }
    public int? ResolutionDays { get; set; }
    public int? ResolutionHours { get; set; }
    public bool? IsActive { get; set; }
}

public class CategoryConfigDTO
{
    public long CategoryId { get; set; }
    public string CategoryName { get; set; } = string.Empty;
    public string? Description { get; set; }
    public bool AttachmentsRequired { get; set; }
    public DateTime? ModifiedDate { get; set; }
}

public class SetAttachmentsRequiredRequest
{
    public bool AttachmentsRequired { get; set; }
}

// Finance auto-assignment rules. One row per (Item × eligible Technician);
// the admin UI groups by ItemId to render chips.
public class AutoAssignmentRuleDTO
{
    public long AssignmentId { get; set; }
    public long ItemId { get; set; }
    public string ItemName { get; set; } = string.Empty;
    public long SubCategoryId { get; set; }
    public string SubCategoryName { get; set; } = string.Empty;
    public long CategoryId { get; set; }
    public string CategoryName { get; set; } = string.Empty;
    public long TechnicianId { get; set; }
    public string TechnicianName { get; set; } = string.Empty;
    public bool IsActive { get; set; }
    public DateTime CreatedDate { get; set; }
}

public class AddAssignmentRuleRequest
{
    public long ItemId { get; set; }
    public long TechnicianId { get; set; }
}

public class HolidayDTO
{
    public int HolidayId { get; set; }
    public DateTime HolidayDate { get; set; }
    public string? Description { get; set; }
}

public class CreateHolidayRequest
{
    public DateTime HolidayDate { get; set; }
    public string? Description { get; set; }
}

public class TechnicianLeaveDTO
{
    public int LeaveId { get; set; }
    public long UserId { get; set; }
    public string? UserName { get; set; }
    public DateTime FromDate { get; set; }
    public DateTime ToDate { get; set; }
    public string? Reason { get; set; }
    public DateTime CreatedDate { get; set; }
    public bool IsCurrent { get; set; }
}

public class CreateTechnicianLeaveRequest
{
    public long UserId { get; set; }
    public DateTime FromDate { get; set; }
    public DateTime ToDate { get; set; }
    public string? Reason { get; set; }
}

public class WorkingHoursDTO
{
    public TimeSpan StartTime { get; set; }
    public TimeSpan EndTime { get; set; }
    public bool MondayWorking { get; set; }
    public bool TuesdayWorking { get; set; }
    public bool WednesdayWorking { get; set; }
    public bool ThursdayWorking { get; set; }
    public bool FridayWorking { get; set; }
    public bool SaturdayWorking { get; set; }
    public bool SundayWorking { get; set; }
}
