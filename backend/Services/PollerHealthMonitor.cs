using Microsoft.Extensions.Options;
using TicketingSystem.API.Configuration;
using TicketingSystem.API.Repositories;

namespace TicketingSystem.API.Services;

// Backend watchdog over the Finance poller + fss@ mailbox. Every few minutes it reads the
// poller heartbeat + outbox signals from the shared DB, decides Healthy / PollerDown /
// MailboxFull, logs the check, and while unhealthy emails the recipients once/day. On a
// full mailbox it first purges Sent Items (self-heal) so the alert (and real mail) can send.
public sealed class PollerHealthMonitor : BackgroundService
{
    private readonly IServiceScopeFactory _scopes;
    private readonly GraphOpsService _graph;
    private readonly PollerMonitorOptions _cfg;
    private readonly ILogger<PollerHealthMonitor> _log;

    public PollerHealthMonitor(IServiceScopeFactory scopes, GraphOpsService graph,
        IOptions<PollerMonitorOptions> cfg, ILogger<PollerHealthMonitor> log)
    { _scopes = scopes; _graph = graph; _cfg = cfg.Value; _log = log; }

    protected override async Task ExecuteAsync(CancellationToken ct)
    {
        if (!_cfg.Enabled) { _log.LogInformation("Poller health monitor DISABLED (PollerMonitor:Enabled=false)."); return; }
        _log.LogInformation("Poller health monitor armed: every {Min}min · heartbeat-stale>{Stale}min · alerts to {To}.",
            _cfg.IntervalMinutes, _cfg.HeartbeatStaleMinutes, string.Join(", ", _cfg.AlertRecipients));
        try { await Task.Delay(TimeSpan.FromSeconds(20), ct); } catch (OperationCanceledException) { return; }

        while (!ct.IsCancellationRequested)
        {
            try { await CheckAsync(ct); }
            catch (OperationCanceledException) { break; }
            catch (Exception ex) { _log.LogError(ex, "Poller health check failed."); }
            try { await Task.Delay(TimeSpan.FromMinutes(Math.Max(1, _cfg.IntervalMinutes)), ct); }
            catch (OperationCanceledException) { break; }
        }
    }

    private async Task CheckAsync(CancellationToken ct)
    {
        using var scope = _scopes.CreateScope();
        var repo = scope.ServiceProvider.GetRequiredService<IPollerHealthRepository>();

        var s = await repo.GetSignalsAsync();
        var now = DateTime.UtcNow;
        bool pollerUp = s.LastTickAt.HasValue && (now - s.LastTickAt.Value).TotalMinutes < _cfg.HeartbeatStaleMinutes;
        bool mailboxFull = s.RecentQuotaFailures > 0;
        // Mailbox-full is the root cause (poller may still be ticking but unable to send).
        string status = mailboxFull ? "MailboxFull" : !pollerUp ? "PollerDown" : "Healthy";

        var prior = await repo.GetStatusAsync();
        bool wasUnhealthy = prior.PrevStatus != null && prior.PrevStatus != "Healthy";
        DateTime? incidentStart = status == "Healthy" ? null : (prior.PrevIncidentStartAt ?? now);

        string detail = status switch
        {
            "MailboxFull" => $"{s.RecentQuotaFailures} recent send(s) failed with a quota error.",
            "PollerDown"  => $"No poller heartbeat for {(s.LastTickAt.HasValue ? (now - s.LastTickAt.Value).TotalMinutes : 0):n0} minutes.",
            _             => $"Heartbeat {(s.LastTickAt.HasValue ? (now - s.LastTickAt.Value).TotalMinutes : 0):n0} min ago.",
        };

        bool alertSent = false;

        if (status != "Healthy")
        {
            // Self-heal a full mailbox so the alert (and real mail) can go out.
            int purged = 0;
            if (mailboxFull && _cfg.PurgeOnMailboxFull && _graph.IsConfigured)
                purged = await _graph.PurgeSentItemsAsync(_cfg.PurgeChunk, ct);

            bool dueForAlert = prior.LastAlertAt == null || (now - prior.LastAlertAt.Value).TotalHours >= _cfg.AlertEveryHours;
            if (dueForAlert && _graph.IsConfigured)
            {
                var downMin = incidentStart.HasValue ? (now - incidentStart.Value).TotalMinutes : 0;
                var subject = status == "MailboxFull"
                    ? "FSS Ticketing: mailbox full, emails not sending"
                    : "FSS Ticketing: poller down, emails not sending";
                var html = BuildAlertHtml(status, detail, incidentStart ?? now, downMin, s.QueueDepth, purged);
                alertSent = await _graph.SendAlertAsync(_cfg.AlertRecipients, subject, html, ct);
                if (alertSent) _log.LogWarning("ALERT sent ({Status}) to {To}.", status, string.Join(",", _cfg.AlertRecipients));
                else _log.LogWarning("Could not send alert ({Status}); mailbox likely still full (purged {P} this cycle).", status, purged);
            }
        }
        else if (wasUnhealthy && _graph.IsConfigured)
        {
            // Recovery notice with total downtime.
            var start = prior.PrevIncidentStartAt ?? prior.LastHealthyAt;
            var downMin = start.HasValue ? (now - start.Value).TotalMinutes : 0;
            var html = BuildRecoveryHtml(now, start, downMin, s.QueueDepth);
            await _graph.SendAlertAsync(_cfg.AlertRecipients, "FSS Ticketing: email service back online", html, ct);
            _log.LogInformation("Recovery notice sent (down {Min:n0} min).", downMin);
        }

        await repo.RecordAsync(status, pollerUp, !mailboxFull, s.QueueDepth, s.LastTickAt, s.LastSendAt, detail, alertSent, incidentStart);
    }

    // Format a UTC timestamp as Gulf time (UTC+4), the timezone Finance works in.
    private static string Gst(DateTime? utc) =>
        utc.HasValue ? utc.Value.AddHours(4).ToString("dd MMM yyyy, HH:mm") + " GST" : "not recorded";

    private static string DownFor(double downMin) =>
        downMin >= 60 ? $"{downMin / 60:n1} hours" : $"{downMin:n0} minutes";

    private static string Row(string label, string value) =>
        $"<tr><td style='padding:8px 14px;border-bottom:1px solid #eee;color:#666'>{label}</td>" +
        $"<td style='padding:8px 14px;border-bottom:1px solid #eee;font-weight:600;color:#222'>{value}</td></tr>";

    private static string Table(string rows) =>
        "<table style='border-collapse:collapse;width:100%;max-width:460px;font-size:14px;" +
        "border:1px solid #eee;border-radius:8px;overflow:hidden'>" + rows + "</table>";

    private static string BuildAlertHtml(string status, string detail, DateTime offlineSince, double downMin, int queueDepth, int purged)
    {
        var title = status == "MailboxFull" ? "Mailbox full" : "Poller down";
        var rows =
            Row("Status", title) +
            Row("Offline since", Gst(offlineSince)) +
            Row("Down for", DownFor(downMin)) +
            Row("Queued notifications", queueDepth.ToString()) +
            Row("Detail", detail) +
            (purged > 0 ? Row("Auto cleanup", $"purged {purged} old Sent Items") : "");

        var action = status == "MailboxFull"
            ? "Free up the fss@ali-sons.com mailbox quota so email can send again."
            : "Restart the FSS GraphPoller service on the server.";

        return $@"<div style='font-family:-apple-system,Segoe UI,Arial,sans-serif;font-size:14px;color:#333;max-width:480px'>
<p style='font-size:15px;margin:0 0 14px'><b style='color:#B42318'>FSS Ticketing is not sending email.</b></p>
{Table(rows)}
<p style='margin:16px 0 4px'><b>Action:</b> {action}</p>
<p style='margin:0;color:#666'>Once fixed, the poller sends the queued emails and creates any missed tickets on its own.</p>
<p style='color:#999;font-size:12px;margin-top:16px'>Sent once a day until resolved. Automated FSS Ticketing monitor.</p>
</div>";
    }

    private static string BuildRecoveryHtml(DateTime backOnline, DateTime? offlineSince, double downMin, int queueDepth)
    {
        var rows =
            Row("Status", "Back online") +
            Row("Came online", Gst(backOnline)) +
            Row("Was offline since", Gst(offlineSince)) +
            Row("Total downtime", DownFor(downMin)) +
            Row("Queued now", queueDepth.ToString());

        return $@"<div style='font-family:-apple-system,Segoe UI,Arial,sans-serif;font-size:14px;color:#333;max-width:480px'>
<p style='font-size:15px;margin:0 0 14px'><b style='color:#067647'>FSS Ticketing email is back online.</b></p>
{Table(rows)}
<p style='margin:16px 0 0;color:#666'>Queued emails are sending now and any missed inbound is being turned into tickets.</p>
<p style='color:#999;font-size:12px;margin-top:16px'>Automated FSS Ticketing monitor.</p>
</div>";
    }
}
