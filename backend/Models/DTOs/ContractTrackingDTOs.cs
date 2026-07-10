namespace TicketingSystem.API.Models.DTOs;

// Paginated contract-tracking result: the current page of rows + the total
// (for pagination) and the KPI breakdown (matches the report's filters).
public class ContractTrackingResult
{
    public List<ContractTrackingItem> Items { get; set; } = new();
    public int TotalCount { get; set; }
    public int InProgress { get; set; }
    public int OnHold { get; set; }
    public int Resolved { get; set; }
    public int Overdue { get; set; }
}

public class ContractTrackingItem
{
    public long WorkOrderId { get; set; }
    public string? Title { get; set; }
    public string? RequesterName { get; set; }
    public DateTime CreatedDate { get; set; }
    public DateTime? DueDate { get; set; }
    public string? TicketStatus { get; set; }
    public string? Priority { get; set; }
    public string? Section { get; set; }
    public string? BusinessUnit { get; set; }
    public string? Category { get; set; }
    public string? SubCategory { get; set; }
    public string? TechnicianName { get; set; }
    public long? TechnicianId { get; set; }
    public DateTime? FirstActionDate { get; set; }
    public double? ResponseTimeDays { get; set; }
    public DateTime? LastActionDate { get; set; }
    public DateTime? DateClosed { get; set; }
    public double? ResolutionTimeDays { get; set; }
    public string? InternalNotes { get; set; }
    public string? ReviewComments { get; set; }
    public bool IsOverdue { get; set; }
}

// One timeline event (ticket lifecycle OR task action) for the Reports timeline export.
public class WorkOrderHistoryBatchRow
{
    public long WorkOrderId { get; set; }
    public int EventSeq { get; set; }
    public string? EventType { get; set; }
    public string? EventDescription { get; set; }
    public string? OldValue { get; set; }
    public string? Details { get; set; }
    public string? DoneBy { get; set; }
    public string? DoneByRole { get; set; }
    public DateTime? DoneOn { get; set; }
}

public class HistoryBatchRequest
{
    public string? Ids { get; set; }   // CSV of WorkOrderIds
}
