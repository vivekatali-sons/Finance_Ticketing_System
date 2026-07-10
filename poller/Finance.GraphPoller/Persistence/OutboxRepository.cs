using Dapper;
using Microsoft.Extensions.Logging;
using Finance.GraphPoller.Infrastructure;
using Finance.GraphPoller.Models;
using System.Data;

namespace Finance.GraphPoller.Persistence;

/// <summary>
/// Thin Dapper wrapper around the Finance outbox stored procedures. No inline
/// SQL — every operation goes through usp_FinanceOutbox_* in
/// database/sp_financepoller.sql.
/// </summary>
public sealed class OutboxRepository
{
    private readonly SqlConnectionFactory _connections;
    private readonly ILogger<OutboxRepository> _log;

    public OutboxRepository(SqlConnectionFactory connections, ILogger<OutboxRepository> log)
    {
        _connections = connections;
        _log = log;
    }

    /// <summary>
    /// Atomically claims up to <paramref name="batchSize"/> queued rows, flips
    /// them to status='sending' in the same statement, and returns them. Safe
    /// under concurrent workers.
    /// </summary>
    public async Task<IReadOnlyList<OutboxRow>> FetchPendingAsync(int batchSize, CancellationToken ct)
    {
        await using var conn = _connections.Create();
        var rows = await conn.QueryAsync<OutboxRow>(
            new CommandDefinition(
                commandText: "usp_FinanceOutbox_FetchPending",
                parameters: new { batchSize },
                commandType: CommandType.StoredProcedure,
                cancellationToken: ct));
        return rows.ToList();
    }

    public async Task MarkSentAsync(int id, string? messageId, CancellationToken ct)
    {
        await using var conn = _connections.Create();
        await conn.ExecuteAsync(
            new CommandDefinition(
                commandText: "usp_FinanceOutbox_MarkSent",
                parameters: new { id, messageId, provider = "graph" },
                commandType: CommandType.StoredProcedure,
                cancellationToken: ct));
    }

    public async Task MarkFailedAsync(int id, string errorMessage, CancellationToken ct)
    {
        await using var conn = _connections.Create();
        await conn.ExecuteAsync(
            new CommandDefinition(
                commandText: "usp_FinanceOutbox_MarkFailed",
                parameters: new { id, errorMessage },
                commandType: CommandType.StoredProcedure,
                cancellationToken: ct));
    }

    /// <summary>Pull attachment bytes for an outbox row (comma-separated id list).</summary>
    public async Task<IReadOnlyList<OutboxAttachment>> GetAttachmentsAsync(string idsCsv, CancellationToken ct)
    {
        if (string.IsNullOrWhiteSpace(idsCsv)) return Array.Empty<OutboxAttachment>();
        await using var conn = _connections.Create();
        var rows = await conn.QueryAsync<OutboxAttachment>(
            new CommandDefinition(
                commandText: "usp_FinanceOutbox_GetAttachments",
                parameters: new { ids = idsCsv },
                commandType: CommandType.StoredProcedure,
                cancellationToken: ct));
        return rows.ToList();
    }

    /// <summary>Rescue rows stuck in 'sending' longer than the threshold.</summary>
    public async Task<int> RequeueStuckAsync(int stuckSeconds, CancellationToken ct)
    {
        await using var conn = _connections.Create();
        var count = await conn.ExecuteScalarAsync<int>(
            new CommandDefinition(
                commandText: "usp_FinanceOutbox_RequeueStuck",
                parameters: new { stuckSeconds },
                commandType: CommandType.StoredProcedure,
                cancellationToken: ct));
        if (count > 0) _log.LogWarning("Requeued {Count} stuck outbox row(s) older than {Seconds}s", count, stuckSeconds);
        return count;
    }
}
