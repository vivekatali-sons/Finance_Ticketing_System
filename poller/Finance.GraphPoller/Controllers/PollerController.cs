using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.DependencyInjection;
using Finance.GraphPoller.Persistence;
using Finance.GraphPoller.Workers;

namespace Finance.GraphPoller.Controllers;

// Admin-only on-demand triggers + an unauthenticated liveness ping.
// JWT is shared with the Finance backend; Roles="Admin" gates the mutating ops.
[ApiController]
[Route("api/v2/poller")]
[Authorize(Roles = "Admin")]
public sealed class PollerController : ControllerBase
{
    private static readonly SemaphoreSlim _oneAtATime = new(1, 1);
    private static readonly SemaphoreSlim _reconcileLock = new(1, 1);

    private readonly GraphPollerWorker _worker;
    private readonly IServiceProvider _sp;
    private readonly PollerStateRepository _state;
    private readonly ILogger<PollerController> _log;

    public PollerController(GraphPollerWorker worker, IServiceProvider sp, PollerStateRepository state, ILogger<PollerController> log)
    {
        _worker = worker;
        _sp     = sp;
        _state  = state;
        _log    = log;
    }

    // GET /api/v2/poller/status — UNAUTHENTICATED liveness ping for a watchdog.
    [AllowAnonymous]
    [HttpGet("status")]
    public async Task<IActionResult> Status(CancellationToken ct)
    {
        var tick   = await _state.GetStateAsync(PollerStateRepository.KeyTickHeartbeat, ct);
        var polled = await _state.GetStateAsync(PollerStateRepository.KeyLastPolled, ct);
        var cursor = await _state.GetDeltaLinkAsync(ct);

        int? sinceTick = null;
        if (DateTimeOffset.TryParse(tick, out var t))
            sinceTick = (int)Math.Round((DateTimeOffset.UtcNow - t).TotalSeconds);

        return Ok(new
        {
            status               = "ok",
            alive                = sinceTick.HasValue && sinceTick.Value < 120,
            lastTickAt           = tick,
            secondsSinceLastTick = sinceTick,
            lastPolledAt         = polled,
            deltaCursorActive    = cursor != null,
            timestamp            = DateTimeOffset.UtcNow.ToString("O"),
        });
    }

    // POST /api/v2/poller/run — fire one poll synchronously.
    [HttpPost("run")]
    public async Task<IActionResult> Run(CancellationToken ct)
    {
        if (!await _oneAtATime.WaitAsync(0, ct))
            return StatusCode(429, new { success = false, message = "A poll is already running; try again shortly." });

        var user = User.Identity?.Name ?? "<unknown>";
        _log.LogInformation("  [POLL-MANUAL] triggered by admin={User}", user);

        var t0 = DateTime.UtcNow;
        try
        {
            var processed = await _worker.PollOnceAsync(ct);
            var ms = (int)(DateTime.UtcNow - t0).TotalMilliseconds;
            _log.LogInformation("  [POLL-MANUAL] done in {Ms}ms · processed={Processed}", ms, processed);
            return Ok(new { success = true, processed, elapsedMs = ms });
        }
        catch (Exception ex)
        {
            _log.LogError(ex, "  [POLL-MANUAL] failed");
            return StatusCode(500, new { success = false, message = ex.Message });
        }
        finally { _oneAtATime.Release(); }
    }

    // POST /api/v2/poller/reconcile?days=2&wait=false — all-folders backfill of
    // MISSED replies (ingest SP dedupes the rest); no mark-read. Isolated worker.
    [HttpPost("reconcile")]
    public async Task<IActionResult> Reconcile([FromQuery] int days = 2, [FromQuery] bool wait = false)
    {
        if (!await _reconcileLock.WaitAsync(0))
            return StatusCode(429, new { success = false, message = "A reconcile is already running; try again shortly." });

        days = Math.Clamp(days, 1, 30);
        var user = User.Identity?.Name ?? "<unknown>";
        _log.LogInformation("  [RECONCILE-API] triggered by admin={User} days={Days} wait={Wait}", user, days, wait);

        if (wait)
        {
            try
            {
                var worker = ActivatorUtilities.CreateInstance<GraphPollerWorker>(_sp);
                var r = await worker.ReconcileAsync(days, CancellationToken.None);
                return Ok(new { success = true, days, fetched = r.fetched, threadedMissing = r.threaded, duplicate = r.duplicate, skipped = r.skipped, errors = r.errors });
            }
            catch (Exception ex)
            {
                _log.LogError(ex, "  [RECONCILE-API] failed");
                return StatusCode(500, new { success = false, message = ex.Message });
            }
            finally { _reconcileLock.Release(); }
        }

        _ = Task.Run(async () =>
        {
            try
            {
                var worker = ActivatorUtilities.CreateInstance<GraphPollerWorker>(_sp);
                var r = await worker.ReconcileAsync(days, CancellationToken.None);
                _log.LogInformation("  [RECONCILE-API] done: fetched={F} threaded(MISSING)={T} duplicate={D} skipped={S} errors={E}",
                    r.fetched, r.threaded, r.duplicate, r.skipped, r.errors);
            }
            catch (Exception ex) { _log.LogError(ex, "  [RECONCILE-API] background reconcile failed"); }
            finally { _reconcileLock.Release(); }
        });

        return Accepted(new { success = true, started = true, days, message = $"Reconcile started for the last {days} day(s). Result will appear in the service log." });
    }
}
