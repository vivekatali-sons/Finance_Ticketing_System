namespace Finance.GraphPoller.Models;

/// <summary>
/// Normalised shape of one inbound email pulled from Graph. The worker
/// transforms a Graph <c>Message</c> into this record before handing it to the
/// persistence layer, so downstream code never depends on the Graph SDK types.
/// </summary>
public sealed record EmailPayload(
    string MessageId,
    string? ConversationId,
    string Subject,
    string FromEmail,
    string? FromName,
    DateTimeOffset ReceivedAt,
    string? BodyHtml,
    string? BodyText,
    // Comma-separated CC addresses from the original Graph message.
    string? CcRecipients,
    // Comma-separated TO recipients from the original Graph message.
    string? ToRecipients);
