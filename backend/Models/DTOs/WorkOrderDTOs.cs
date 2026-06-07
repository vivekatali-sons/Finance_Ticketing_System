namespace TicketingSystem.API.Models.DTOs;

public class WorkOrderListRequest
{
    public int Page { get; set; } = 1;
    public int PageSize { get; set; } = 20;
    public long? StatusId { get; set; }
    public string? StatusIds { get; set; }
    public long? PriorityId { get; set; }
    public long? CategoryId { get; set; }
    public long? SubCategoryId { get; set; }
    public long? TechnicianId { get; set; }
    public long? SiteId { get; set; }
    public DateTime? CreatedDateFrom { get; set; }
    public DateTime? CreatedDateTo { get; set; }
    public DateTime? DueDateFrom { get; set; }
    public DateTime? DueDateTo { get; set; }
    public string? SearchTerm { get; set; }
    public string? SortBy { get; set; } = "CreatedDate";
    public string? SortDirection { get; set; } = "DESC";
    public bool? UnassignedOnly { get; set; }
    public bool? PendingOnly { get; set; }
    public bool? SLABreached { get; set; }
    public bool? Overdue { get; set; }
}

public class WorkOrderListResponse
{
    public List<WorkOrderListItemDTO> Items { get; set; } = new();
    public int TotalCount { get; set; }
    public int Page { get; set; }
    public int PageSize { get; set; }
    public int TotalPages => (int)Math.Ceiling((double)TotalCount / PageSize);
}

public class WorkOrderListItemDTO
{
    public long WorkOrderId { get; set; }
    public string? Title { get; set; }
    public string? RequesterName { get; set; }
    public string? RequesterEmail { get; set; }
    public string? StatusName { get; set; }
    public long? StatusId { get; set; }
    public string? PriorityName { get; set; }
    public long? PriorityId { get; set; }
    public string? CategoryName { get; set; }
    public string? SubCategoryName { get; set; }
    public string? TechnicianName { get; set; }
    public string? SiteName { get; set; }
    public DateTime? CreatedDate { get; set; }
    public DateTime? DueDate { get; set; }
    public bool IsOverdue => DueDate.HasValue && DueDate < DateTime.Now;
}

public class WorkOrderDetailDTO
{
    public long WorkOrderId { get; set; }
    public string? Title { get; set; }
    public string? Description { get; set; }
    public string? Resolution { get; set; }
    public string? OnHoldReason { get; set; }
    public string? CancelledReason { get; set; }

    // Requester Info
    public RequesterInfoDTO? Requester { get; set; }

    // Status & Priority
    public long? StatusId { get; set; }
    public string? StatusName { get; set; }
    public long? PriorityId { get; set; }
    public string? PriorityName { get; set; }

    // Category Info
    public long? CategoryId { get; set; }
    public string? CategoryName { get; set; }
    public long? SubCategoryId { get; set; }
    public string? SubCategoryName { get; set; }

    // Assignment
    public TechnicianInfoDTO? Technician { get; set; }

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

    // Other
    public long? RequestTypeId { get; set; }
    public string? RequestTypeName { get; set; }
    public long? ModeId { get; set; }
    public string? ModeName { get; set; }

    public bool IsOverdue => DueDate.HasValue && DueDate < DateTime.Now && StatusId != 4; // 4 = Closed
}

public class RequesterInfoDTO
{
    public long RequesterId { get; set; }
    public string? Name { get; set; }
    public string? Email { get; set; }
    public string? Phone { get; set; }
    public string? Department { get; set; }
    public string? Location { get; set; }
}

public class TechnicianInfoDTO
{
    public long TechnicianId { get; set; }
    public string? Name { get; set; }
    public string? Email { get; set; }
    public long? GroupId { get; set; }
    public string? GroupName { get; set; }
}

public class CreateWorkOrderRequest
{
    public string Title { get; set; } = string.Empty;
    public string? Description { get; set; }
    public long RequesterId { get; set; }
    public long? PriorityId { get; set; }

    // Finance taxonomy: BU → Category → Sub-Category → Item. BusinessUnitId and ItemId
    // are nullable so legacy callers (existing pipeline) keep working until the
    // create-pipeline DB plumbing for these levels lands post-Thursday.
    public long? BusinessUnitId { get; set; }
    public long CategoryId { get; set; }
    public long? SubCategoryId { get; set; }
    public long? ItemId { get; set; }

    public long? SiteId { get; set; }
    public long? RequestTypeId { get; set; }
    public long? ModeId { get; set; }
    public long? CreatedBy { get; set; }
}

public class UpdateWorkOrderRequest
{
    public string? Title { get; set; }
    public string? Description { get; set; }
    public long? PriorityId { get; set; }
    public long? CategoryId { get; set; }
    public long? SubCategoryId { get; set; }
    public long? TechnicianId { get; set; }
    public long? SiteId { get; set; }
    public long? RequestTypeId { get; set; }
    public long? ModeId { get; set; }
    public long? ModifiedBy { get; set; }
}

public class AssignConsultantRequest
{
    public long TechnicianId { get; set; }
}

public class UpdateStatusRequest
{
    public long StatusId { get; set; }
    public string? Resolution { get; set; }
    public string? OnHoldReason { get; set; }
    public string? CancelledReason { get; set; }
    public long? ModifiedBy { get; set; }
}
