namespace TicketingSystem.API.Models.Entities;

/// <summary>
/// Tracks when work orders are put on hold
/// </summary>
public class WorkOrderOnHoldHistory
{
    public long Id { get; set; }
    public long WorkOrderId { get; set; }
    public DateTime HoldStartTime { get; set; }
    public DateTime? HoldEndTime { get; set; }
    public int? HoldDurationMinutes { get; set; }
    public string Reason { get; set; } = string.Empty;
    public long? HeldByUserId { get; set; }
    public long? ResumedByUserId { get; set; }
    public DateTime CreatedDate { get; set; }
}

/// <summary>
/// DTO for on-hold history with user names
/// </summary>
public class WorkOrderOnHoldHistoryDetail
{
    public long Id { get; set; }
    public long WorkOrderId { get; set; }
    public DateTime HoldStartTime { get; set; }
    public DateTime? HoldEndTime { get; set; }
    public int? HoldDurationMinutes { get; set; }
    public string Reason { get; set; } = string.Empty;
    public long? HeldByUserId { get; set; }
    public string? HeldByUserName { get; set; }
    public long? ResumedByUserId { get; set; }
    public string? ResumedByUserName { get; set; }
}

/// <summary>
/// Tracks when work orders are reopened (Resolved -> Open/In Progress)
/// </summary>
public class WorkOrderReopenHistory
{
    public long Id { get; set; }
    public long WorkOrderId { get; set; }
    public DateTime ReopenedDateTime { get; set; }
    public long? ReopenedByUserId { get; set; }
    public long PreviousStatusId { get; set; }
    public long NewStatusId { get; set; }
    public string? Reason { get; set; }
    public DateTime CreatedDate { get; set; }
}

/// <summary>
/// DTO for reopen history with user and status names
/// </summary>
public class WorkOrderReopenHistoryDetail
{
    public long Id { get; set; }
    public long WorkOrderId { get; set; }
    public DateTime ReopenedDateTime { get; set; }
    public long? ReopenedByUserId { get; set; }
    public string? ReopenedByUserName { get; set; }
    public long PreviousStatusId { get; set; }
    public string? PreviousStatusName { get; set; }
    public long NewStatusId { get; set; }
    public string? NewStatusName { get; set; }
    public string? Reason { get; set; }
}

/// <summary>
/// Tracks all field changes on work orders
/// </summary>
public class WorkOrderUpdateHistory
{
    public long Id { get; set; }
    public long WorkOrderId { get; set; }
    public string FieldName { get; set; } = string.Empty;
    public string? OldValue { get; set; }
    public string? NewValue { get; set; }
    public string? ChangedByUserId { get; set; }
    public DateTime ChangedDateTime { get; set; }
}

/// <summary>
/// DTO for update history with user name
/// </summary>
public class WorkOrderUpdateHistoryDetail
{
    public long Id { get; set; }
    public long WorkOrderId { get; set; }
    public string FieldName { get; set; } = string.Empty;
    public string? OldValue { get; set; }
    public string? NewValue { get; set; }
    public string? ChangedByUserId { get; set; }
    public string? ChangedByUserName { get; set; }
    public string? ChangedByEmail { get; set; }
    public string? ChangedByRole { get; set; }
    public DateTime ChangedDateTime { get; set; }
    // Ready-to-display lifecycle action, formatted server-side (UI just renders).
    public string? Action { get; set; }
}
