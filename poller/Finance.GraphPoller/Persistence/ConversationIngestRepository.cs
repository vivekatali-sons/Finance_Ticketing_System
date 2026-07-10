using Dapper;
using Microsoft.Extensions.Logging;
using Finance.GraphPoller.Infrastructure;
using Finance.GraphPoller.Models;
using System.Data;

namespace Finance.GraphPoller.Persistence;

/// <summary>
/// Threads an inbound email reply onto an existing Finance ticket by calling
/// the single <c>usp_FinanceEmail_IngestReply</c> stored procedure. No inline
/// SQL. The procedure handles dedup (on Graph messageId), ticket correlation
/// ([FIN-{id}] subject token → Graph conversationId), and the Conversations
/// insert atomically. Thread-only: it never creates a ticket — returns
/// NoMatch when it can't correlate.
/// </summary>
public sealed class ConversationIngestRepository
{
    private readonly SqlConnectionFactory _connections;
    private readonly ILogger<ConversationIngestRepository> _log;

    public ConversationIngestRepository(SqlConnectionFactory connections, ILogger<ConversationIngestRepository> log)
    {
        _connections = connections;
        _log = log;
    }

    public async Task<IngestOutcome> IngestReplyAsync(EmailPayload payload, CancellationToken ct, bool createOnly = false)
    {
        await using var conn = _connections.Create();
        var row = await conn.QuerySingleAsync<IngestRow>(
            new CommandDefinition(
                commandText: "usp_FinanceEmail_IngestReply",
                parameters: new
                {
                    messageId      = payload.MessageId,
                    conversationId = payload.ConversationId,
                    subject        = payload.Subject,
                    fromEmail      = payload.FromEmail,
                    fromName       = payload.FromName,
                    bodyText       = payload.BodyText,
                    bodyHtml       = payload.BodyHtml,
                    ccRecipients   = payload.CcRecipients,
                    toRecipients   = payload.ToRecipients,
                    receivedAt     = payload.ReceivedAt,
                    createOnly     = createOnly ? 1 : 0,
                },
                commandType: CommandType.StoredProcedure,
                cancellationToken: ct));

        var result = row.result switch
        {
            "Threaded"  => IngestResult.Threaded,
            "Duplicate" => IngestResult.Duplicate,
            "NoMatch"   => IngestResult.NoMatch,
            _ => throw new InvalidOperationException($"Unknown result from usp_FinanceEmail_IngestReply: '{row.result}'"),
        };

        if (result == IngestResult.Threaded)
        {
            _log.LogInformation("Threaded reply onto ticket #{WorkOrderId} (conversation {ConversationId}) from email {MessageId}",
                row.workOrderId, row.conversationId, payload.MessageId);
        }
        return new IngestOutcome(result, row.workOrderId, row.conversationId);
    }

    /// <summary>
    /// No existing ticket matched: create a new Unassigned ticket (status 600,
    /// no taxonomy) from a vendor email so finance can triage it. Idempotent on
    /// the Graph message id (returns Duplicate if already created).
    /// </summary>
    public async Task<IngestOutcome> CreateUnassignedTicketAsync(EmailPayload payload, CancellationToken ct)
    {
        await using var conn = _connections.Create();
        var row = await conn.QuerySingleAsync<IngestRow>(
            new CommandDefinition(
                commandText: "usp_FinanceEmail_CreateUnassignedTicket",
                parameters: new
                {
                    messageId      = payload.MessageId,
                    conversationId = payload.ConversationId,
                    subject        = payload.Subject,
                    fromEmail      = payload.FromEmail,
                    fromName       = payload.FromName,
                    bodyText       = payload.BodyText,
                    bodyHtml       = payload.BodyHtml,
                    ccRecipients   = payload.CcRecipients,
                    toRecipients   = payload.ToRecipients,
                    receivedAt     = payload.ReceivedAt,
                },
                commandType: CommandType.StoredProcedure,
                cancellationToken: ct));

        var result = row.result switch
        {
            "Duplicate" => IngestResult.Duplicate,
            "Skipped"   => IngestResult.Skipped,
            "Threaded"  => IngestResult.Threaded,
            _           => IngestResult.Created,
        };
        if (result == IngestResult.Created)
            _log.LogInformation("Created Unassigned ticket #{WorkOrderId} from inbound email {MessageId} ({From})",
                row.workOrderId, payload.MessageId, payload.FromEmail);
        else if (result == IngestResult.Threaded)
            _log.LogInformation("Threaded inbound email {MessageId} onto existing open ticket #{WorkOrderId} (same sender + subject)",
                payload.MessageId, row.workOrderId);
        return new IngestOutcome(result, row.workOrderId, row.conversationId);
    }

    /// <summary>
    /// Persist a single inbound-email file attachment against the conversation
    /// row just created for this reply. Stored as base64 in
    /// Finance_EmailInboundAttachment (poller-owned), keyed by conversationId.
    /// </summary>
    public async Task SaveInboundAttachmentAsync(
        long conversationId, long workOrderId, string originalName, string mimeType, int sizeBytes, string contentBase64, CancellationToken ct)
    {
        await using var conn = _connections.Create();
        await conn.ExecuteAsync(new CommandDefinition(
            commandText: "usp_FinanceEmail_SaveInboundAttachment",
            parameters: new
            {
                conversationId,
                workOrderId,
                originalName,
                mimeType,
                sizeBytes,
                contentBase64,
            },
            commandType: CommandType.StoredProcedure,
            cancellationToken: ct));
    }

    // DTO matching the columns returned by usp_FinanceEmail_IngestReply.
    private sealed record IngestRow(string result, long? workOrderId, long? conversationId);
}
