using System.Data;
using Dapper;
using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Logging;
using Finance.GraphPoller.Infrastructure;

namespace Finance.GraphPoller.Workers;

/// <summary>
/// Periodically auto-closes Completed tickets that have had no activity for
/// 2 days. Each tick calls usp_WorkOrder_AutoCloseStale, which moves eligible
/// Completed (4) tickets to Closed (3) when the latest of their completion time,
/// last modify, or last conversation reply is older than the threshold; it
/// stamps AUTOCLOSETIME + WO_Close_mode='auto' and logs ticket history.
///
/// Idempotent: a ticket leaves Completed the moment it's closed, so it can never
/// be closed twice. A reply or any activity resets the clock (it bumps the
/// "last activity" the SP compares against), so a still-active ticket is skipped.
/// </summary>
public sealed class AutoCloseWorker : BackgroundService
{
    private readonly ILogger<AutoCloseWorker> _log;
    private readonly SqlConnectionFactory _connections;
    private const int StaleDays = 2;
    private static readonly TimeSpan Interval = TimeSpan.FromHours(1);

    public AutoCloseWorker(ILogger<AutoCloseWorker> log, SqlConnectionFactory connections)
    {
        _log = log;
        _connections = connections;
    }

    protected override async Task ExecuteAsync(CancellationToken ct)
    {
        _log.LogInformation("Auto-close worker started. Closes Completed tickets idle for {Days} days, every {Mins} min.",
            StaleDays, (int)Interval.TotalMinutes);

        // Stagger after the other workers boot.
        try { await Task.Delay(TimeSpan.FromSeconds(20), ct); } catch (OperationCanceledException) { return; }

        while (!ct.IsCancellationRequested)
        {
            try
            {
                await using var conn = _connections.Create();
                var closed = await conn.ExecuteScalarAsync<int>(
                    new CommandDefinition(
                        commandText: "usp_WorkOrder_AutoCloseStale",
                        parameters: new { StaleDays },
                        commandType: CommandType.StoredProcedure,
                        commandTimeout: 120,
                        cancellationToken: ct));
                if (closed > 0)
                    _log.LogInformation("Auto-close: moved {Count} stale Completed ticket(s) to Closed.", closed);
            }
            catch (OperationCanceledException) { break; }
            catch (Exception ex) { _log.LogError(ex, "Auto-close tick failed — will retry next interval."); }

            try { await Task.Delay(Interval, ct); } catch (OperationCanceledException) { break; }
        }

        _log.LogInformation("Auto-close worker stopping.");
    }
}
