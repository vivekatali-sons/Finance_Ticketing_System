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
