using Dapper;
using Microsoft.Extensions.Logging;
using Finance.GraphPoller.Infrastructure;
using System.Data;

namespace Finance.GraphPoller.Persistence;

/// <summary>
/// Append-only audit log: one row per Graph message processed, whatever the
/// outcome. Writes are best-effort (wrapped in try/catch) so a SQL hiccup
/// never breaks ingestion. The primary dedup is the ingest SP returning
/// Duplicate for a known messageId; this log is observation, not control.
/// </summary>
public sealed class EmailIngestionLogRepository
{
    private readonly SqlConnectionFactory _connections;
    private readonly ILogger<EmailIngestionLogRepository> _log;

    public EmailIngestionLogRepository(SqlConnectionFactory connections, ILogger<EmailIngestionLogRepository> log)
    {
        _connections = connections;
        _log = log;
    }

    public async Task LogAsync(
        string graphMessageId,
        string? internetMessageId,
        string? fromEmail,
        string? subject,
        DateTimeOffset? receivedAt,
        string decision,
        string? reason,
        long? workOrderId,
        bool? isRead,
        CancellationToken ct)
    {
        if (string.IsNullOrWhiteSpace(graphMessageId)) return;
        try
        {
            await using var conn = _connections.Create();
            await conn.ExecuteAsync(new CommandDefinition(
                commandText: "usp_FinanceEmailIngestionLog_Insert",
                parameters: new
                {
                    graphMessageId,
                    internetMessageId,
                    fromEmail,
                    subject,
                    receivedAt,
                    decision,
                    reason,
                    workOrderId,
                    isRead,
                    source = "poller",
                },
                commandType: CommandType.StoredProcedure,
                cancellationToken: ct));
        }
        catch (Exception ex)
        {
            _log.LogWarning(ex,
                "EmailIngestionLog write failed for {MessageId} (decision={Decision}). Continuing.",
                graphMessageId, decision);
        }
    }
}
