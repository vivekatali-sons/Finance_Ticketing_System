namespace TicketingSystem.API.Models.DTOs;

public class WorkOrderListRequest
{
    public int Page { get; set; } = 1;
    public int PageSize { get; set; } = 20;
    public long? StatusId { get; set; }
    public string? StatusIds { get; set; }
    public long? PriorityId { get; set; }
    public string? PriorityIds { get; set; }
    public long? CategoryId { get; set; }
    public string? CategoryIds { get; set; }
    public long? SubCategoryId { get; set; }
    public string? SubCategoryIds { get; set; }
    // Name-based, CSV. Match what the row DISPLAYS: ~70% of new tickets have SUBCATEGORYID = NULL
    // and carry the sub-category only via FinanceTaxonomyId, so an id filter cannot find them.
    public string? SubCategoryNames { get; set; }
    public long? TechnicianId { get; set; }
    public string? TechnicianIds { get; set; }
    public string? BusinessUnitIds { get; set; }
    public string? SectionIds { get; set; }
    public long? SiteId { get; set; }
    public long? CreatedById { get; set; }
    public string? CreatedByIds { get; set; }
    // Name-based, CSV. CREATEDBYID is a string and is literally 'System' for 2,704 poller-created
    // tickets, while the column shows COALESCE(uc.FullName, r.Full_Name). Filter the displayed name.
    public string? CreatedByNames { get; set; }
    public string? RequesterIds { get; set; }
    public DateTime? CreatedDateFrom { get; set; }
    public DateTime? CreatedDateTo { get; set; }
    public DateTime? DueDateFrom { get; set; }
    public DateTime? DueDateTo { get; set; }
    public string? SearchTerm { get; set; }
    public string? SortBy { get; set; } = "CreatedDate";
    public string? SortDirection { get; set; } = "DESC";
    public bool? UnassignedOnly { get; set; }
    public bool? AssignedToMe { get; set; }
    public bool? PendingOnly { get; set; }
    public bool? SLABreached { get; set; }
    public bool? Overdue { get; set; }
}

// Archive (closed tickets moved to per-year tables) — browse by year + search.
public class ArchiveListRequest
{
    public int? Year { get; set; }          // null = all archived years
    public string? SearchTerm { get; set; }
    public string? SectionIds { get; set; }         // CSV
    public string? BusinessUnitIds { get; set; }    // CSV
    public string? TechnicianIds { get; set; }      // CSV
    public string? CategoryIds { get; set; }        // CSV
    public DateTime? CreatedDateFrom { get; set; }
    public DateTime? CreatedDateTo { get; set; }
    public int Page { get; set; } = 1;
    public int PageSize { get; set; } = 20;
    public string SortBy { get; set; } = "CreatedDate";
    public string SortDirection { get; set; } = "DESC";
}

public class ArchiveYearDTO
{
    public int Year { get; set; }
    public int Cnt { get; set; }
}

// Heavy ticket body, loaded async after the header so the subject renders instantly.
public class WorkOrderDescriptionDTO
{
    public string? Description { get; set; }
    public string? Resolution { get; set; }
}

// Lightweight notification-bell feed (overdue / due-soon), computed server-side.
public class WorkOrderAlertDTO
{
    public long WorkOrderId { get; set; }
    public string? Title { get; set; }
    public DateTime? DueDate { get; set; }
    public bool IsOverdue { get; set; }
    public bool IsMine { get; set; }
}

// Sidebar badges for the logged-in user: open tickets, open tasks, the (global)
// unassigned triage queue, and pending approvals awaiting this user.
public class MyCountsDTO
{
    public int AssignedTickets { get; set; }
    public int AssignedTasks { get; set; }
    public int Unassigned { get; set; }
    public int PendingApprovals { get; set; }
    // Admin-only org-wide totals for the "All Tasks" / "All Approvals" sidebar badges (0 for non-admins).
    public int AllOpenTasks { get; set; }
    public int AllPendingApprovals { get; set; }
}

// Bulk reassign (admin): the frontend sends the chosen target(s); the server round-robins
// them across the selected items (one target => all go to them; several => spread evenly).
public class BulkReassignTaskRequest
{
    public List<long> TaskIds { get; set; } = new();
    public List<int> TargetUserIds { get; set; } = new();
    public string? Reason { get; set; }
}
public class BulkReassignTicketRequest
{
    public List<long> WorkOrderIds { get; set; } = new();
    public List<long> TechnicianIds { get; set; } = new();
    public string? Reason { get; set; }
}
public class BulkReassignApprovalItem { public string Kind { get; set; } = "task"; public long Id { get; set; } }
public class BulkReassignApprovalRequest
{
    public List<BulkReassignApprovalItem> Items { get; set; } = new();
    public List<int> TargetUserIds { get; set; } = new();
    public string? Reason { get; set; }
}
public class BulkReassignResult
{
    public int Total { get; set; }
    public int Reassigned { get; set; }
    public int Failed { get; set; }
    public List<long> FailedIds { get; set; } = new();
}

// Body for POST /workorders/{id}/resolve (assignee resolution, decoupled from change-status).
public class ResolveRequest
{
    public string Resolution { get; set; } = "";
}

public class WorkOrderListResponse
{
    public List<WorkOrderListItemDTO> Items { get; set; } = new();
    public int TotalCount { get; set; }
    public int Page { get; set; }
    public int PageSize { get; set; }
    public int TotalPages => (int)Math.Ceiling((double)TotalCount / PageSize);
    // KPI card counts computed server-side over the SAME filter context as this list
    // (single source of truth — the frontend only displays these, never recomputes).
    public WorkOrderListCounts Counts { get; set; } = new();
}

public class WorkOrderListCounts
{
    public int Total { get; set; }
    public int InProgress { get; set; }
    public int Open { get; set; }
    public int OnHold { get; set; }
    public int Overdue { get; set; }
    public int HighPriority { get; set; }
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
    public long? SubCategoryId { get; set; }
    public string? RequesterId { get; set; }
    public string? CreatedById { get; set; }
    public string? TechnicianName { get; set; }
    public string? SiteName { get; set; }
    public string? BusinessUnitName { get; set; }
    public string? BuCode { get; set; }
    public string? SectionName { get; set; }
    public string? SectionCode { get; set; }
    public string? CreatedByName { get; set; }
    public DateTime? CreatedDate { get; set; }
    public DateTime? DueDate { get; set; }
    // Overdue only while the SLA clock is actually running = In Progress (1).
    // On Hold (2) pauses the clock, and Closed/Completed/Cancelled are terminal.
    public bool IsOverdue => DueDate.HasValue && DueDate < DateTime.Now && StatusId == 1;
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
    public string? ItemName { get; set; }
    // When false, this ticket's item disallows task creation -> hide the Add Task button.
    public bool AllowTaskCreation { get; set; } = true;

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

    // Overdue only while the SLA clock is actually running = In Progress (1).
    // On Hold (2) pauses the clock; Closed (3) / Completed (4) / Cancelled (602) are terminal.
    public bool IsOverdue => DueDate.HasValue && DueDate < DateTime.Now && StatusId == 1;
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
    public long? CategoryId { get; set; }
    public long? SubCategoryId { get; set; }
    public long? ItemId { get; set; }

    // Finance universal taxonomy (Section → MainCat → SubCat → Item). When
    // FinanceTaxonomyId is set the create SP derives SLA + round-robin assignee
    // from Finance_Taxonomy; the legacy Category/Item levels are left null.
    public int? SectionId { get; set; }
    public long? FinanceTaxonomyId { get; set; }

    public long? SiteId { get; set; }
    public long? RequestTypeId { get; set; }
    public long? ModeId { get; set; }
    public long? CreatedBy { get; set; }
}

// ── Bulk ticket create (CSV upload) ──
// One CSV row, by NAME (resolved server-side to ids). RequesterEmail is optional;
// blank => the uploading user is the requester (mirrors single-create).
public class BulkCreateTicketRow
{
    public string? BusinessUnit { get; set; }
    public string? Section { get; set; }
    public string? Category { get; set; }
    public string? SubCategory { get; set; }
    public string? Item { get; set; }
    public string? Title { get; set; }
    public string? Description { get; set; }
    public string? RequesterEmail { get; set; }
}

public class BulkCreateTicketRequest
{
    public List<BulkCreateTicketRow> Rows { get; set; } = new();
}

public class BulkCreateRowResult
{
    public int Row { get; set; }                 // 1-based row number (matches the CSV data rows)
    public string? BusinessUnit { get; set; }
    public string? Section { get; set; }
    public string? Category { get; set; }
    public string? SubCategory { get; set; }
    public string? Item { get; set; }
    public string? Title { get; set; }
    public string? Description { get; set; }
    public string? RequesterEmail { get; set; }
    public bool Success { get; set; }
    public long? WorkOrderId { get; set; }
    public string? Reason { get; set; }          // failure reason for the error.csv
}

public class BulkCreateTicketResponse
{
    public int Total { get; set; }
    public int Created { get; set; }
    public int Failed { get; set; }
    public List<BulkCreateRowResult> Results { get; set; } = new();
}

// A resolver row returned by usp_Finance_BulkTicket_Resolve.
public class BulkResolveResult
{
    public long? BusinessUnitId { get; set; }
    public int? SectionId { get; set; }
    public long? FinanceTaxonomyId { get; set; }
    public long? RequesterId { get; set; }
    public string? Reason { get; set; }
}

// One row of the downloadable allowed-values reference (usp_Finance_Taxonomy_Flat).
public class TaxonomyFlatRow
{
    public string BusinessUnit { get; set; } = string.Empty;
    public string Section { get; set; } = string.Empty;
    public string Category { get; set; } = string.Empty;
    public string SubCategory { get; set; } = string.Empty;
    public string Item { get; set; } = string.Empty;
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
    // Change Category via the full taxonomy node (Section → MainCat → SubCat → Item).
    // When set, the ticket's taxonomy + SLA are recomputed from this node.
    public long? FinanceTaxonomyId { get; set; }
}

public class AssignConsultantRequest
{
    public long TechnicianId { get; set; }
    public string? Reason { get; set; }
}

public class UpdateStatusRequest
{
    public long StatusId { get; set; }
    public string? Resolution { get; set; }
    public string? OnHoldReason { get; set; }
    public string? CancelledReason { get; set; }
    // Free-text "additional information" for a cancellation. Mandatory + must be at least
    // 5 words; combined with CancelledReason for storage by the service.
    public string? CancelledDetails { get; set; }
    public long? ModifiedBy { get; set; }
}

// Dedicated re-categorize request (POST /workorders/{id}/category). Carries only the
// new taxonomy node; gated by its own `tickets.change_category` permission so it can be
// granted independently of the broad `tickets.edit`.
public class ChangeCategoryRequest
{
    public long FinanceTaxonomyId { get; set; }
}

// One selectable target in the DB-driven status transition matrix
// (usp_WorkOrder_AllowedStatusTransitions). Drives the Change Status dropdown.
public class AllowedStatusTransition
{
    public long StatusId { get; set; }
    public string? StatusName { get; set; }
    public bool RequiresAdmin { get; set; }
}

// Result of usp_WorkOrder_ValidateStatusTransition — backend enforcement of a
// requested status change against the same matrix the dropdown reads.
public class StatusTransitionValidation
{
    public bool IsAllowed { get; set; }
    // True when a matching rule exists but is Admin-only and the actor is not admin.
    public bool RequiresAdmin { get; set; }
    public long FromStatusId { get; set; }
    public string? FromStatusName { get; set; }
    public string? ToStatusName { get; set; }
}
