using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;
using Finance.GraphPoller.Configuration;
using Finance.GraphPoller.Persistence;

namespace Finance.GraphPoller.Workers;

/// <summary>
/// Periodically queues staged "SLA due soon" reminder emails to ticket
/// assignees. Each tick calls usp_FinanceSla_DispatchWarnings, which finds
/// tickets that have just crossed a warning stage (4h / 2h / 1h / 30m before
/// DUEBYTIME), enqueues one email per ticket into Finance_EmailOutbox, and
/// records it — all in one transaction. The OutboxWorker then sends the queued
/// rows via Graph, exactly like every other finance email.
///
/// This worker writes only to the DB (it enqueues), so it runs even before Graph
/// is configured — anything queued sends as soon as Graph comes up. All work is
/// idempotent: a stage is emailed at most once per ticket (DB-enforced), so a
/// missed/duplicated tick can never double-send.
/// </summary>
public sealed class SlaWarningWorker : BackgroundService
{
    private readonly ILogger<SlaWarningWorker> _log;
    private readonly SlaRepository _repo;
    private readonly SlaOptions _cfg;
    private int _tickCount;

    public SlaWarningWorker(ILogger<SlaWarningWorker> log, SlaRepository repo, IOptions<SlaOptions> cfg)
    {
        _log = log;
        _repo = repo;
        _cfg = cfg.Value;
    }

    protected override async Task ExecuteAsync(CancellationToken ct)
    {
        if (!_cfg.Enabled)
        {
            _log.LogInformation("SLA warning worker is disabled (Sla.Enabled=false).");
            return;
        }

        _log.LogInformation("SLA warning worker started. Interval={Interval}s · stages from Finance_SlaWarningThreshold · links to {Url}",
            _cfg.IntervalSeconds, _cfg.FrontendBaseUrl);

        // Small startup stagger so it doesn't pile onto the other workers' boot.
        try { await Task.Delay(TimeSpan.FromSeconds(8), ct); } catch (OperationCanceledException) { return; }

        var interval = TimeSpan.FromSeconds(Math.Max(30, _cfg.IntervalSeconds));

        while (!ct.IsCancellationRequested)
        {
            _tickCount++;
            try
            {
                var dispatched = await _repo.DispatchWarningsAsync(_cfg.FrontendBaseUrl, ct);
                if (dispatched.Count > 0)
                {
                    foreach (var d in dispatched)
                        _log.LogInformation("SLA reminder queued: ticket #{WorkOrderId} · stage {Minutes}m before due · to {To} · outbox {OutboxId}",
                            d.WorkOrderId, d.MinutesBeforeDue, d.RecipientEmail, d.OutboxId);
                    _log.LogInformation("SLA sweep tick {Tick}: queued {Count} reminder(s).", _tickCount, dispatched.Count);
                }
            }
            catch (OperationCanceledException) { break; }
            catch (Exception ex) { _log.LogError(ex, "SLA sweep tick {Tick} failed — will retry next interval.", _tickCount); }

            try { await Task.Delay(interval, ct); } catch (OperationCanceledException) { break; }
        }

        _log.LogInformation("SLA warning worker stopping.");
    }
}
