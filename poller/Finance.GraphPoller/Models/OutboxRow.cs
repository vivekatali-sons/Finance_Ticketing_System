namespace Finance.GraphPoller.Models;

/// <summary>
/// One row from <c>usp_FinanceOutbox_FetchPending</c> — a single queued
/// outbound email the worker pushes through Graph. Column names match
/// Finance_EmailOutbox exactly so Dapper binds them without a map.
/// </summary>
public sealed record OutboxRow(
    int     id,
    long?   workOrderId,
    string? mode,
    string? toEmail,
    string? ccEmail,
    string? bccEmail,
    string? subject,
    string? htmlBody,
    string? inReplyTo,
    int?    retryCount,
    /// <summary>JSON array of Finance attachment ids to attach (optional).</summary>
    string? attachmentIds);

/// <summary>Row shape returned from usp_FinanceOutbox_GetAttachments.</summary>
public sealed record OutboxAttachment(
    int    id,
    string originalName,
    string mimetype,
    string contentBase64);
