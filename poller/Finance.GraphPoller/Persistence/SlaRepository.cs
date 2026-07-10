using Dapper;
using Microsoft.Extensions.Logging;
using Finance.GraphPoller.Infrastructure;
using Finance.GraphPoller.Models;
using System.Data;

namespace Finance.GraphPoller.Persistence;

/// <summary>
/// Thin Dapper wrapper around the SLA-warning stored procedure. No inline SQL —
/// the single call to usp_FinanceSla_DispatchWarnings does the find → enqueue →
/// log atomically (see database/sp_financepoller.sql) and returns the rows it
/// just queued.
/// </summary>
public sealed class SlaRepository
{
    private readonly SqlConnectionFactory _connections;
    private readonly ILogger<SlaRepository> _log;

    public SlaRepository(SqlConnectionFactory connections, ILogger<SlaRepository> log)
    {
        _connections = connections;
        _log = log;
    }

    /// <summary>
    /// Queue any reminder emails whose warning stage has just been crossed, and
    /// return what was queued (empty when nothing is due). Idempotent across runs
    /// — the SP's Finance_SlaWarningLog guard makes each (ticket, stage) send once.
    /// </summary>
    public async Task<IReadOnlyList<SlaDispatchRow>> DispatchWarningsAsync(string frontendBaseUrl, CancellationToken ct)
    {
        await using var conn = _connections.Create();
        var rows = await conn.QueryAsync<SlaDispatchRow>(
            new CommandDefinition(
                commandText: "usp_FinanceSla_DispatchWarnings",
                parameters: new { frontendBaseUrl },
                commandType: CommandType.StoredProcedure,
                commandTimeout: 60,
                cancellationToken: ct));
        return rows.ToList();
    }
}
