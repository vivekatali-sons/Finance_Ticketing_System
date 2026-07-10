using TicketingSystem.API.Models.Entities;

namespace TicketingSystem.API.Services.Interfaces;

/// <summary>
/// Central place that fires the standard Finance notification emails to the
/// responsible person — for both TASKS and TICKETS. Every send routes through
/// IEmailService (so it lands in Finance_EmailOutbox and goes out via Graph,
/// carrying the [FIN-{id}] token) and shares one HTML template. All methods are
/// best-effort: a notification failure never breaks the underlying action.
/// </summary>
public interface INotificationService
{
    // ── Task / approval ───────────────────────────────────────────────────
    Task NotifyTaskAssignedAsync(FinanceTask task);
    /// <summary>Tell the ticket requestor + the parent ticket's assignee that a task was put on hold (with reason).</summary>
    Task NotifyTaskOnHoldAsync(FinanceTask task, string? reason);
    Task NotifyApprovalRequiredAsync(FinanceTask task);
    Task NotifyApprovalDecisionAsync(FinanceTask task, bool approved, string? remarks);

    // ── Ticket ────────────────────────────────────────────────────────────
    /// <summary>Acknowledge to the requester that their ticket was created (with description).</summary>
    Task NotifyTicketCreatedAsync(long workOrderId);
    /// <summary>Tell the assigned technician a ticket is theirs (create / assign).</summary>
    Task NotifyTicketAssignedAsync(long workOrderId);

    /// <summary>Tell the REQUESTER their previously-unassigned ticket has been assigned to a technician (triage).</summary>
    Task NotifyTicketAssignedToRequesterAsync(long workOrderId);

    /// <summary>Tell the PREVIOUS assignee their ticket was reassigned away (the new assignee gets NotifyTicketAssignedAsync).</summary>
    Task NotifyTicketReassignedAwayAsync(long workOrderId, long? previousTechnicianId, string? previousTechnicianEmail, string? reason);

    /// <summary>Tell the requester their ticket was resolved (includes the resolution).</summary>
    Task NotifyTicketResolvedAsync(long workOrderId);

    /// <summary>Tell the requester their ticket changed status (non-resolve transitions).</summary>
    Task NotifyTicketStatusChangedAsync(long workOrderId, string previousStatus, string newStatus);

    /// <summary>Acknowledge to the requester that their ticket was cancelled (with reason).</summary>
    Task NotifyTicketCancelledAsync(long workOrderId, string? reason);
}
