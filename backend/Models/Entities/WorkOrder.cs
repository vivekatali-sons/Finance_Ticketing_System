namespace TicketingSystem.API.Models.Entities;

public class WorkOrder
{
    public long WorkOrderId { get; set; }
    public string? Title { get; set; }
    public string? Description { get; set; }
    public long? RequesterId { get; set; }
    public long? StatusId { get; set; }
    public long? PriorityId { get; set; }
    public long? CategoryId { get; set; }
    public long? SubCategoryId { get; set; }
    public long? TechnicianId { get; set; }
    public long? TechnicianGroupId { get; set; }
    public long? SiteId { get; set; }
    public long? SLAId { get; set; }
    public long? RequestTypeId { get; set; }
    public long? ModeId { get; set; }
    public long? ItemId { get; set; }
    public long? IssueCategoryId { get; set; }
    public long? ServiceCategoryId { get; set; }
    public long? TemplateId { get; set; }
    public long? UserSupportLocationId { get; set; }
    public string? Resolution { get; set; }
    public string? OnHoldReason { get; set; }
    public string? CancelledReason { get; set; }
    public DateTime? CreatedDate { get; set; }
    public DateTime? DueDate { get; set; }
    public DateTime? ResolvedDate { get; set; }
    public DateTime? ClosedDate { get; set; }
    public DateTime? FirstResponseDate { get; set; }
    public long? CreatedBy { get; set; }
    public long? ModifiedBy { get; set; }
    public DateTime? ModifiedDate { get; set; }
}

public class WorkOrderListItem
{
    public long WorkOrderId { get; set; }
    public string? Title { get; set; }
    public string? RequesterName { get; set; }
    public string? RequesterEmail { get; set; }
    public string? StatusName { get; set; }
    public string? PriorityName { get; set; }
    public string? CategoryName { get; set; }
    public string? SubCategoryName { get; set; }
    public string? TechnicianName { get; set; }
    public string? SiteName { get; set; }
    public string? BusinessUnitName { get; set; }
    public string? BuCode { get; set; }
    public string? SectionName { get; set; }
    public string? SectionCode { get; set; }
    public string? CreatedByName { get; set; }
    public DateTime? CreatedDate { get; set; }
    public DateTime? DueDate { get; set; }
    public long? StatusId { get; set; }
    public long? PriorityId { get; set; }
    public long? CategoryId { get; set; }
    public long? TechnicianId { get; set; }
    // usp_WorkOrder_List returns these. Without them Dapper silently drops the columns and the
    // DTO's SubCategoryId / RequesterId / CreatedById always reach the browser as null.
    public long? SubCategoryId { get; set; }
    public string? RequesterId { get; set; }
    public string? CreatedById { get; set; }
}

public class WorkOrderDetail
{
    public long WorkOrderId { get; set; }
    public string? Title { get; set; }
    public string? Description { get; set; }
    public string? Resolution { get; set; }
    public string? OnHoldReason { get; set; }
    public string? CancelledReason { get; set; }

    // Requester Info
    public long? RequesterId { get; set; }
    public string? RequesterName { get; set; }
    public string? RequesterEmail { get; set; }
    public string? RequesterPhone { get; set; }
    public string? RequesterDepartment { get; set; }
    public string? RequesterLocation { get; set; }

    // Status & Priority
    public long? StatusId { get; set; }
    public string? StatusName { get; set; }
    public long? PriorityId { get; set; }
    public string? PriorityName { get; set; }

    // Finance Section + universal taxonomy
    public int? SectionId { get; set; }
    public string? SectionCode { get; set; }
    public string? SectionName { get; set; }
    public long? FinanceTaxonomyId { get; set; }
    public long? BusinessUnitId { get; set; }
    public string? BUCode { get; set; }
    public string? BusinessUnitName { get; set; }

    // Category Info
    public long? CategoryId { get; set; }
    public string? CategoryName { get; set; }
    public long? SubCategoryId { get; set; }
    public string? SubCategoryName { get; set; }

    // Assignment
    public long? TechnicianId { get; set; }
    public string? TechnicianName { get; set; }
    public string? TechnicianEmail { get; set; }
    public long? TechnicianGroupId { get; set; }
    public string? TechnicianGroupName { get; set; }

    // Site & Location
    public long? SiteId { get; set; }
    public string? SiteName { get; set; }
    public long? UserSupportLocationId { get; set; }
    public string? UserSupportLocationName { get; set; }

    // SLA & Dates
    public long? SLAId { get; set; }
    public string? SLAName { get; set; }
    public DateTime? CreatedDate { get; set; }
    public DateTime? DueDate { get; set; }
    public DateTime? ResolvedDate { get; set; }
    public DateTime? ClosedDate { get; set; }
    public DateTime? FirstResponseDate { get; set; }

    // Other
    public long? RequestTypeId { get; set; }
    public string? RequestTypeName { get; set; }
    public long? ModeId { get; set; }
    public string? ModeName { get; set; }
    public long? ItemId { get; set; }
    public string? ItemName { get; set; }
    public long? ServiceCategoryId { get; set; }
    public string? ServiceCategoryName { get; set; }
    // Per-item flag (from Finance_Taxonomy): when false, the ticket's "Add Task"
    // button is hidden. Defaults true for legacy/migrated tickets with no taxonomy.
    public bool AllowTaskCreation { get; set; } = true;
}
