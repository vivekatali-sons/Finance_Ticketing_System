using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;
using Finance.GraphPoller.Configuration;

namespace Finance.GraphPoller.Workers;

/// <summary>
/// Daily safety-net sweep. The live ingestion path (Graph delta query) is
/// scoped to the Inbox, so the residual miss-mode is a reply moved OUT of the
/// Inbox before the poller drains it. Runs once a day at a configured local
/// time (default 18:00) and reconciles the WHOLE mailbox across ALL FOLDERS,
/// threading only the genuinely-missed replies (the ingest SP dedupes anything
/// already ingested).
///
/// Isolation: builds its OWN <see cref="GraphPollerWorker"/> instance so the
/// reconcile-mode flag never bleeds into the live poll loop.
/// </summary>
public sealed class ScheduledReconcileWorker : BackgroundService
{
    private readonly ILogger<ScheduledReconcileWorker> _log;
    private readonly IServiceProvider _sp;
    private readonly ReconcileOptions _cfg;

    public ScheduledReconcileWorker(
        ILogger<ScheduledReconcileWorker> log,
        IServiceProvider sp,
        IOptions<ReconcileOptions> cfg)
    {
        _log = log;
        _sp = sp;
        _cfg = cfg.Value;
    }

    /// <summary>Next occurrence of HH:mm in LOCAL time, strictly in the future.</summary>
    public static DateTimeOffset NextRun(DateTimeOffset now, int hourLocal, int minuteLocal)
    {
        var local = now.ToLocalTime();
        var run = new DateTimeOffset(local.Year, local.Month, local.Day, hourLocal, minuteLocal, 0, local.Offset);
        return local < run ? run : run.AddDays(1);
    }

    protected override async Task ExecuteAsync(CancellationToken ct)
    {
        if (!_cfg.Enabled)
        {
            _log.LogInformation("Scheduled reconcile is DISABLED (Reconcile:Enabled=false).");
            return;
        }

        _log.LogInformation("Scheduled reconcile armed: daily at {Hour:D2}:{Min:D2} local · lookback {Days}d · all folders.",
            _cfg.HourLocal, _cfg.MinuteLocal, _cfg.LookbackDays);

        while (!ct.IsCancellationRequested)
        {
            var next = NextRun(DateTimeOffset.Now, _cfg.HourLocal, _cfg.MinuteLocal);
            var delay = next - DateTimeOffset.Now;
            _log.LogInformation("Next reconcile sweep at {When:yyyy-MM-dd HH:mm} local (in {Hours:n1}h).",
                next.LocalDateTime, delay.TotalHours);

            try { await Task.Delay(delay, ct); }
            catch (OperationCanceledException) { break; }

            try
            {
                _log.LogInformation("Reconcile sweep starting · lookback {Days}d · all folders · no mark-read.", _cfg.LookbackDays);
                var worker = ActivatorUtilities.CreateInstance<GraphPollerWorker>(_sp);
                var r = await worker.ReconcileAsync(_cfg.LookbackDays, ct);

                if (r.threaded > 0)
                    _log.LogWarning("Reconcile sweep RECOVERED {Threaded} missed repl(y/ies) · fetched={F} duplicate={D} skipped={S} errors={E}",
                        r.threaded, r.fetched, r.duplicate, r.skipped, r.errors);
                else
                    _log.LogInformation("Reconcile sweep clean — 0 missed · fetched={F} duplicate={D} skipped={S} errors={E}",
                        r.fetched, r.duplicate, r.skipped, r.errors);
            }
            catch (OperationCanceledException) { break; }
            catch (Exception ex) { _log.LogError(ex, "Reconcile sweep failed — will retry at the next scheduled time."); }
        }

        _log.LogInformation("Scheduled reconcile worker stopping.");
    }
}
