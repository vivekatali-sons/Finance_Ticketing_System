namespace TicketingSystem.API.Models.DTOs;

// An inbound vendor-email ticket awaiting triage (status 600 'Unassigned', no taxonomy).
public class UnassignedTicketDTO
{
    public long WorkOrderId { get; set; }
    public string? Title { get; set; }
    public string? Description { get; set; }
    public string? ExternalRequesterEmail { get; set; }
    public string? ExternalRequesterName { get; set; }
    public string? RequesterName { get; set; }   // resolved display name (external name / requester / email)
    public DateTime? CreatedTime { get; set; }
    public long StatusId { get; set; }
    public int AttachmentCount { get; set; }
}

// Query for the Unassigned triage list (server-side paged / searched / sorted).
public class UnassignedListRequest
{
    public int Page { get; set; } = 1;
    public int PageSize { get; set; } = 20;
    public string? SearchTerm { get; set; }
    public string? SortBy { get; set; } = "CreatedDate";   // Id | Subject | Requester | CreatedDate
    public string? SortDir { get; set; } = "DESC";
}

// KPI tiles for the Unassigned view.
public class UnassignedKpis
{
    public int TotalUnassigned { get; set; }
    public int ReceivedToday { get; set; }
    public int ThisWeek { get; set; }
    public int AgedOver3Days { get; set; }
    public int OldestHours { get; set; }
}

public class UnassignedListResponse
{
    public IEnumerable<UnassignedTicketDTO> Items { get; set; } = new List<UnassignedTicketDTO>();
    public int FilteredCount { get; set; }
    public UnassignedKpis Kpis { get; set; } = new();
}

// Edit a vendor ticket's subject / requester before triaging.
public class EditUnassignedRequest
{
    public string? Title { get; set; }
    public string? ExternalRequesterName { get; set; }
    public string? ExternalRequesterEmail { get; set; }
}

// Cancel (dismiss) a vendor ticket (junk / not actionable).
public class CancelUnassignedRequest
{
    public string? Reason { get; set; }
}

// SLA shown in the Assign stepper once an Item (taxonomy node) is picked.
public class TaxonomySlaPreviewDTO
{
    public long FinanceTaxonomyId { get; set; }
    public int SectionId { get; set; }
    public string? SectionName { get; set; }
    public string? MainCatName { get; set; }
    public string? SubCatName { get; set; }
    public string? ItemName { get; set; }
    public string? SlaText { get; set; }
    public int? SlaDays { get; set; }
    public string? Priority { get; set; }
    public DateTime? PreviewDueDate { get; set; }
}

// Result of triaging/assigning an unassigned ticket.
public class TriageResultDTO
{
    public long WorkOrderId { get; set; }
    public int SectionId { get; set; }
    public long? TechnicianId { get; set; }
    public string? AssignedTo { get; set; }
    public DateTime? DueByTime { get; set; }
}

// POST body for triage: which taxonomy node to assign the ticket to.
public class TriageRequest
{
    public long FinanceTaxonomyId { get; set; }
    public long? BusinessUnitId { get; set; }   // BU the triager picked in the Assign modal (per-BU FA/BRS resolution)
}

// POST body for BULK triage: assign many unassigned tickets to the same taxonomy node.
public class BulkTriageRequest
{
    public List<long> WorkOrderIds { get; set; } = new();
    public long FinanceTaxonomyId { get; set; }
    public long? BusinessUnitId { get; set; }
}

// Result of a bulk triage: how many of the selected tickets were assigned.
public class BulkTriageResultDTO
{
    public int Total { get; set; }
    public int Assigned { get; set; }
    public int Failed { get; set; }
    public string? AssignedTo { get; set; }      // representative assignee (first success)
    public List<long> FailedIds { get; set; } = new();
}
