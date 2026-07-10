namespace Finance.GraphPoller.Models;

/// <summary>
/// One warning the dispatcher just queued — a row returned by
/// usp_FinanceSla_DispatchWarnings. Used only for logging what went out; the
/// email body + outbox row are composed entirely inside the SP (atomic with the
/// Finance_SlaWarningLog write, so a reminder is never sent twice).
/// </summary>
public sealed record SlaDispatchRow(
    int       OutboxId,
    long      WorkOrderId,
    int       ThresholdId,
    int       MinutesBeforeDue,
    string?   RecipientEmail,
    DateTime? DueByTime);
