namespace TicketingSystem.API.Models.Entities;

public class StatusDefinition
{
    public long StatusId { get; set; }
    public string? StatusName { get; set; }
    public string? Description { get; set; }
    public int? DisplayOrder { get; set; }
    public bool IsActive { get; set; }
}

public class PriorityDefinition
{
    public long PriorityId { get; set; }
    public string? PriorityName { get; set; }
    public string? Description { get; set; }
    public string? ColorCode { get; set; }
    public int? DisplayOrder { get; set; }
    public bool IsActive { get; set; }
}

public class CategoryDefinition
{
    public long CategoryId { get; set; }
    public string? CategoryName { get; set; }
    public string? Description { get; set; }
    public bool IsActive { get; set; }

    // Drives whether the create-ticket form makes the Attachments field mandatory.
    // Configurable per category — Finance has categories where supporting documents
    // are required (e.g. Invoice Booking) and others where they aren't (e.g. Queries).
    public bool AttachmentsRequired { get; set; }
}

public class SubCategoryDefinition
{
    public long SubCategoryId { get; set; }
    public long? CategoryId { get; set; }
    public string? SubCategoryName { get; set; }
    public string? Description { get; set; }
    public bool IsActive { get; set; }
}

public class BusinessUnitDefinition
{
    public long BusinessUnitId { get; set; }
    public string? BusinessUnitName { get; set; }
    public string? BUGroup { get; set; }
    public bool IsActive { get; set; }
}

// Leaf of the Finance taxonomy. SLA + auto-assignment rules attach here.
// SLA fields here are legacy denormalisation — Finance SLA now lives in
// Finance_SLADefinition keyed by ItemId. These columns are no longer read.
public class ItemDefinition
{
    public long ItemId { get; set; }
    public long SubCategoryId { get; set; }
    public string? ItemName { get; set; }
    public string? SlaText { get; set; }
    public int? ResolutionDays { get; set; }
    public int? ResolutionHours { get; set; }
    public bool IsActive { get; set; }
}

// Finance-only SLA definition, keyed by ItemId (1:1 with ItemDefinition).
// Kept separate from the legacy SLADefinition table so legal contract SLAs
// stay untouched and don't appear in this app's SLA Management page.
public class FinanceSLA
{
    public long SLAId { get; set; }
    public string? SLAName { get; set; }
    public long CategoryId { get; set; }
    public string? CategoryName { get; set; }
    public long SubCategoryId { get; set; }
    public string? SubCategoryName { get; set; }
    public long ItemId { get; set; }
    public string? ItemName { get; set; }
    public int ResolutionDays { get; set; }
    public int ResolutionHours { get; set; }
    public bool IsActive { get; set; }
    public DateTime? CreatedDate { get; set; }
    public DateTime? ModifiedDate { get; set; }
}

public class FinanceCategoryConfig
{
    public long CategoryId { get; set; }
    public string? CategoryName { get; set; }
    public string? Description { get; set; }
    public bool AttachmentsRequired { get; set; }
    public DateTime? ModifiedDate { get; set; }
}

public class Technician
{
    public long TechnicianId { get; set; }
    public string? TechnicianName { get; set; }
    public string? Email { get; set; }
    public string? Phone { get; set; }
    public long? TechnicianGroupId { get; set; }
    public string? TechnicianGroupName { get; set; }
    public string? EmployeeId { get; set; }
    public bool IsActive { get; set; }
}

public class TechnicianGroupDefinition
{
    public long TechnicianGroupId { get; set; }
    public string? GroupName { get; set; }
    public string? Description { get; set; }
    public bool IsActive { get; set; }
}

public class Requester
{
    public long RequesterId { get; set; }
    public string? Name { get; set; }
    public string? Email { get; set; }
    public string? Phone { get; set; }
    public string? Department { get; set; }
    public string? Location { get; set; }
    public string? EmployeeId { get; set; }
    public bool IsActive { get; set; }
}

public class SiteDefinition
{
    public long SiteId { get; set; }
    public string? SiteName { get; set; }
    public string? Address { get; set; }
    public bool IsActive { get; set; }
}

public class RequestTypeDefinition
{
    public long RequestTypeId { get; set; }
    public string? RequestTypeName { get; set; }
    public string? Description { get; set; }
    public bool IsActive { get; set; }
}

public class ModeDefinition
{
    public long ModeId { get; set; }
    public string? ModeName { get; set; }
    public string? Description { get; set; }
    public bool IsActive { get; set; }
}

public class CategoryConsultantMapping
{
    public int Id { get; set; }
    public long CategoryId { get; set; }
    public long TechnicianId { get; set; }
    public int AssignmentOrder { get; set; }
    public bool IsActive { get; set; }
}

public class CategoryAssignmentTracker
{
    public long CategoryId { get; set; }
    public long? LastAssignedTechnicianId { get; set; }
    public DateTime? LastAssignedDate { get; set; }
}

public class StatusReasonDefinition
{
    public long Id { get; set; }
    public long StatusId { get; set; }
    public string ReasonText { get; set; } = string.Empty;
    public int DisplayOrder { get; set; }
    public bool IsActive { get; set; }
}
