using Dapper;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Finance.GraphPoller.Infrastructure;
using Finance.GraphPoller.Persistence;
using System.Data;

namespace Finance.GraphPoller.Controllers;

// GET /api/v2/diagnostics — operational visibility: DB status, poll-loop
// liveness (heartbeat/watermark/cursor) and outbox + ingestion counts. All DB
// access via stored procedures (usp_FinancePoller_Diagnostics). Unauthenticated
// like /health/status so a watchdog can scrape it.
[ApiController]
[Route("api/v2/diagnostics")]
[AllowAnonymous]
public sealed class DiagnosticsController : ControllerBase
{
    private readonly SqlConnectionFactory _sqlFactory;
    private readonly PollerStateRepository _state;

    public DiagnosticsController(SqlConnectionFactory sqlFactory, PollerStateRepository state)
    {
        _sqlFactory = sqlFactory;
        _state = state;
    }

    [HttpGet]
    public async Task<IActionResult> Get(CancellationToken ct)
    {
        // Poll-loop liveness (state repo is SP-backed).
        string? tick = null, polled = null, cursor = null;
        string stateStatus = "ok";
        try
        {
            tick   = await _state.GetStateAsync(PollerStateRepository.KeyTickHeartbeat, ct);
            polled = await _state.GetStateAsync(PollerStateRepository.KeyLastPolled, ct);
            cursor = await _state.GetDeltaLinkAsync(ct);
        }
        catch (Exception ex) { stateStatus = $"error: {ex.Message.Split(Environment.NewLine)[0]}"; }

        int? sinceTick = null;
        if (DateTimeOffset.TryParse(tick, out var t))
            sinceTick = (int)Math.Round((DateTimeOffset.UtcNow - t).TotalSeconds);

        // Outbox + ingestion counts via a single diagnostics SP.
        object? counts = null;
        string countsStatus = "ok";
        try
        {
            await using var conn = _sqlFactory.Create();
            counts = await conn.QuerySingleOrDefaultAsync(new CommandDefinition(
                commandText: "usp_FinancePoller_Diagnostics",
                commandType: CommandType.StoredProcedure,
                cancellationToken: ct));
        }
        catch (Exception ex) { countsStatus = $"error: {ex.Message.Split(Environment.NewLine)[0]}"; }

        return Ok(new
        {
            status               = "ok",
            engine               = "finance-graph-poller",
            timestamp            = DateTimeOffset.UtcNow.ToString("O"),
            pollLoop = new
            {
                state                = stateStatus,
                alive                = sinceTick.HasValue && sinceTick.Value < 120,
                lastTickAt           = tick,
                secondsSinceLastTick = sinceTick,
                lastPolledAt         = polled,
                deltaCursorActive    = cursor != null,
            },
            counts,
            countsStatus,
        });
    }
}
