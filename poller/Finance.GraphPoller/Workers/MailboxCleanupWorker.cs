using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;
using Microsoft.Kiota.Abstractions;
using Finance.GraphPoller.Configuration;
using Finance.GraphPoller.Graph;

namespace Finance.GraphPoller.Workers;

/// <summary>
/// DAILY Sent-Items cleanup. A full fss@ mailbox blocks BOTH Graph delta sync and
/// sendMail (ErrorQuotaExceeded) — i.e. the whole email outage. This worker runs once
/// a day (default 00:00 midnight local) and permanent-deletes Sent Items older than
/// RetentionDays, keeping the mailbox comfortably under quota with no manual
/// intervention. permanentDelete sends items straight to Recoverable Items (frees the
/// primary quota; admin-recoverable for the retention window).
/// </summary>
public sealed class MailboxCleanupWorker : BackgroundService
{
    private readonly ILogger<MailboxCleanupWorker> _log;
    private readonly GraphClientFactory _graph;
    private readonly MailboxCleanupOptions _cfg;

    public MailboxCleanupWorker(ILogger<MailboxCleanupWorker> log, GraphClientFactory graph, IOptions<MailboxCleanupOptions> cfg)
    {
        _log = log;
        _graph = graph;
        _cfg = cfg.Value;
    }

    /// <summary>Next occurrence of HH:mm in LOCAL time, strictly in the future (daily).</summary>
    public static DateTimeOffset NextRun(DateTimeOffset now, int hour, int minute)
    {
        var local = now.ToLocalTime();
        var run = new DateTimeOffset(local.Year, local.Month, local.Day, hour, minute, 0, local.Offset);
        return local < run ? run : run.AddDays(1);
    }

    protected override async Task ExecuteAsync(CancellationToken ct)
    {
        if (!_cfg.Enabled)
        {
            _log.LogInformation("Mailbox cleanup is DISABLED (MailboxCleanup:Enabled=false).");
            return;
        }
        if (!_graph.IsConfigured)
        {
            _log.LogWarning("Mailbox cleanup armed but Graph is not configured — worker idle.");
            return;
        }

        _log.LogInformation("Mailbox cleanup armed: DAILY at {H:D2}:{M:D2} local · delete {Folder} older than {Days}d (cap {Cap}/run).",
            _cfg.HourLocal, _cfg.MinuteLocal, _cfg.Folder, _cfg.RetentionDays, _cfg.MaxPerRun);

        while (!ct.IsCancellationRequested)
        {
            var next = NextRun(DateTimeOffset.Now, _cfg.HourLocal, _cfg.MinuteLocal);
            var delay = next - DateTimeOffset.Now;
            _log.LogInformation("Next mailbox cleanup at {When:yyyy-MM-dd HH:mm} local (in {Hours:n1}h).", next.LocalDateTime, delay.TotalHours);
            try { await Task.Delay(delay, ct); }
            catch (OperationCanceledException) { break; }

            try { await RunOnceAsync(ct); }
            catch (Exception ex) { _log.LogError(ex, "Mailbox cleanup run failed (will retry next week)."); }
        }
    }

    /// <summary>Purge Sent Items older than the retention cutoff. Re-queries from the top after
    /// each page (deletions invalidate paging cursors), stops when nothing older remains or the cap is hit.</summary>
    public async Task<int> RunOnceAsync(CancellationToken ct)
    {
        var mb = _graph.Mailbox;
        var cutoff = DateTimeOffset.UtcNow.AddDays(-_cfg.RetentionDays);
        var filter = $"sentDateTime lt {cutoff:yyyy-MM-ddTHH:mm:ssZ}";
        _log.LogInformation("Cleanup starting · {Folder} older than {Cutoff:yyyy-MM-dd} ({Days}d).", _cfg.Folder, cutoff, _cfg.RetentionDays);

        int deleted = 0;
        while (!ct.IsCancellationRequested && deleted < _cfg.MaxPerRun)
        {
            var page = await _graph.Client.Users[mb].MailFolders[_cfg.Folder].Messages.GetAsync(rc =>
            {
                rc.QueryParameters.Filter = filter;
                rc.QueryParameters.Select = new[] { "id" };
                rc.QueryParameters.Top = 50;
            }, ct);

            var msgs = page?.Value;
            if (msgs is null || msgs.Count == 0) break;

            foreach (var m in msgs)
            {
                if (string.IsNullOrEmpty(m.Id)) continue;
                try { await PermanentDeleteAsync(mb, m.Id, ct); deleted++; }
                catch (Exception ex) { _log.LogWarning(ex, "Failed to purge message {Id} (continuing).", m.Id); }
                if (deleted >= _cfg.MaxPerRun) break;
                if (deleted % 500 == 0) _log.LogInformation("Cleanup progress: {Deleted} purged.", deleted);
            }
        }
        _log.LogInformation("Cleanup done: purged {Deleted} item(s) from {Folder}.", deleted, _cfg.Folder);
        return deleted;
    }

    /// <summary>permanentDelete (beta) — moves the message to Recoverable Items, freeing the primary quota.</summary>
    private async Task PermanentDeleteAsync(string mailbox, string messageId, CancellationToken ct)
    {
        var ri = new RequestInformation { HttpMethod = Method.POST };
        ri.URI = new Uri($"https://graph.microsoft.com/beta/users/{mailbox}/messages/{Uri.EscapeDataString(messageId)}/permanentDelete");
        await _graph.Client.RequestAdapter.SendNoContentAsync(ri, null, ct);
    }
}
