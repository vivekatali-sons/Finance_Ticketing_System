using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;
using Microsoft.Graph.Models;
using Microsoft.Graph.Users.Item.SendMail;
using Finance.GraphPoller.Configuration;
using Finance.GraphPoller.Graph;
using Finance.GraphPoller.Models;
using Finance.GraphPoller.Persistence;
using Finance.GraphPoller.Services;

namespace Finance.GraphPoller.Workers;

/// <summary>
/// Drains the outbound email queue (Finance_EmailOutbox, status='queued') and
/// sends each row through Microsoft Graph sendMail. Independent of the inbound
/// poller — shares config + Graph client + connection factory, own timer.
///
/// Per tick:
///   1. usp_FinanceOutbox_RequeueStuck (rescue 'sending' rows from a crash)
///   2. usp_FinanceOutbox_FetchPending (claim up to BatchSize, flip to 'sending')
///   3. per row: Graph.sendMail → MarkSent | MarkFailed
///
/// The HTML body is sent verbatim — the Finance backend composes the full body
/// at enqueue time. Threading headers (In-Reply-To, References) are emitted
/// when inReplyTo is populated so replies land in the same conversation, which
/// is also how the inbound poller correlates the reply back to the ticket.
/// </summary>
public sealed class OutboxWorker : BackgroundService
{
    private readonly ILogger<OutboxWorker> _log;
    private readonly GraphClientFactory _graphFactory;
    private readonly OutboxRepository _repo;
    private readonly OutboxOptions _cfg;
    private int _tickCount;

    public OutboxWorker(
        ILogger<OutboxWorker> log,
        GraphClientFactory graphFactory,
        OutboxRepository repo,
        IOptions<OutboxOptions> cfg)
    {
        _log = log;
        _graphFactory = graphFactory;
        _repo = repo;
        _cfg = cfg.Value;
    }

    protected override async Task ExecuteAsync(CancellationToken ct)
    {
        if (!_cfg.Enabled)
        {
            _log.LogInformation("OutboxWorker is disabled (Outbox.Enabled=false).");
            return;
        }

        if (!_graphFactory.IsConfigured)
        {
            _log.LogWarning("Graph is not configured (missing ClientSecret/Mailbox) — outbox sender is IDLE until configured and the service is restarted.");
            return;
        }

        _log.LogInformation("Outbox worker started. Interval={Interval}s Batch={Batch} StuckSec={Stuck}",
            _cfg.IntervalSeconds, _cfg.BatchSize, _cfg.StuckSeconds);

        try { await _repo.RequeueStuckAsync(_cfg.StuckSeconds, ct); }
        catch (Exception ex) { _log.LogWarning(ex, "Initial RequeueStuck failed (continuing)"); }

        try { await Task.Delay(TimeSpan.FromSeconds(3), ct); } catch (OperationCanceledException) { return; }

        var interval = TimeSpan.FromSeconds(_cfg.IntervalSeconds);
        var ticksSinceRequeue = 0;

        while (!ct.IsCancellationRequested)
        {
            _tickCount++;
            try
            {
                var processed = await DrainOnceAsync(ct);
                if (processed > 0) _log.LogInformation("Outbox tick {Tick}: sent {Count}", _tickCount, processed);

                if (++ticksSinceRequeue >= 6)
                {
                    ticksSinceRequeue = 0;
                    await _repo.RequeueStuckAsync(_cfg.StuckSeconds, ct);
                }
            }
            catch (OperationCanceledException) { break; }
            catch (Exception ex) { _log.LogError(ex, "Outbox tick {Tick} failed", _tickCount); }

            try { await Task.Delay(interval, ct); } catch (OperationCanceledException) { break; }
        }

        _log.LogInformation("Outbox worker stopping.");
    }

    private async Task<int> DrainOnceAsync(CancellationToken ct)
    {
        var rows = await _repo.FetchPendingAsync(_cfg.BatchSize, ct);
        if (rows.Count == 0) return 0;

        var sent = 0;
        foreach (var row in rows)
        {
            ct.ThrowIfCancellationRequested();

            if (row.retryCount.GetValueOrDefault() >= _cfg.MaxRetryCount)
            {
                await _repo.MarkFailedAsync(row.id, $"Exceeded MaxRetryCount={_cfg.MaxRetryCount}", ct);
                continue;
            }

            try
            {
                var messageId = await SendViaGraphAsync(row, ct);
                await _repo.MarkSentAsync(row.id, messageId, ct);
                sent++;
                _log.LogInformation("Sent outbox row {Id} (ticket=#{WorkOrderId}, to={To})", row.id, row.workOrderId, row.toEmail);
            }
            catch (Exception ex)
            {
                _log.LogError(ex, "Failed to send outbox row {Id} (ticket=#{WorkOrderId})", row.id, row.workOrderId);
                try { await _repo.MarkFailedAsync(row.id, ex.Message, ct); }
                catch (Exception ex2) { _log.LogError(ex2, "MarkFailed also failed for {Id}", row.id); }
            }
        }
        return sent;
    }

    private static readonly string[] UndeliverableDomainSuffixes =
    {
        "@import.local", "@unknown.local", "@placeholder.local",
    };

    private static bool IsUndeliverable(string? addr)
    {
        if (string.IsNullOrWhiteSpace(addr)) return true;
        foreach (var suffix in UndeliverableDomainSuffixes)
            if (addr.EndsWith(suffix, StringComparison.OrdinalIgnoreCase)) return true;
        return false;
    }

    private static List<int> ParseAttachmentIds(string? raw)
    {
        if (string.IsNullOrWhiteSpace(raw)) return new List<int>();
        var trimmed = raw.Trim().TrimStart('[').TrimEnd(']');
        if (trimmed.Length == 0) return new List<int>();
        var ids = new List<int>();
        foreach (var part in trimmed.Split(','))
            if (int.TryParse(part.Trim(), out var id)) ids.Add(id);
        return ids;
    }

    private async Task<string?> SendViaGraphAsync(OutboxRow row, CancellationToken ct)
    {
        if (string.IsNullOrWhiteSpace(row.toEmail))
            throw new InvalidOperationException($"Outbox row {row.id} has no toEmail");

        if (IsUndeliverable(row.toEmail))
            throw new InvalidOperationException(
                $"Recipient '{row.toEmail}' is a placeholder domain. Fix the requester's email, then retry.");

        // Brand poller-originated bodies (e.g. the inbound-email acknowledgement
        // enqueued by the SP) with the standard Ali & Sons letterhead. Idempotent:
        // backend-composed emails are already full HTML documents and pass through
        // untouched; only raw fragments get the header/footer + cid:finance-logo.
        var html = FinanceEmailLetterhead.Wrap(row.htmlBody ?? "", row.workOrderId);
        var message = new Message
        {
            Subject = row.subject ?? "(no subject)",
            Body = new ItemBody { ContentType = BodyType.Html, Content = html },
            ToRecipients  = ParseRecipients(row.toEmail),
            CcRecipients  = ParseRecipients(row.ccEmail),
            BccRecipients = ParseRecipients(row.bccEmail),
        };

        var inlineAssets = new List<Attachment>();

        // Ali & Sons letterhead logo: the body references cid:finance-logo, so
        // ship the matching image as an INLINE attachment (Assets/finance-logo.png).
        if (html.Contains("cid:finance-logo", StringComparison.OrdinalIgnoreCase))
        {
            var logoPath = System.IO.Path.Combine(AppContext.BaseDirectory, "Assets", "finance-logo.png");
            if (System.IO.File.Exists(logoPath))
            {
                inlineAssets.Add(new FileAttachment
                {
                    OdataType    = "#microsoft.graph.fileAttachment",
                    Name         = "finance-logo.png",
                    ContentType  = "image/png",
                    IsInline     = true,
                    ContentId    = "finance-logo",
                    ContentBytes = await System.IO.File.ReadAllBytesAsync(logoPath, ct),
                });
            }
            else
            {
                _log.LogWarning("cid:finance-logo referenced but {Path} not found — letterhead logo will be missing", logoPath);
            }
        }

        var attachmentIds = ParseAttachmentIds(row.attachmentIds);
        if (attachmentIds.Count > 0)
        {
            try
            {
                var atts = await _repo.GetAttachmentsAsync(string.Join(',', attachmentIds), ct);
                var files = new List<Attachment>();
                foreach (var t in atts)
                {
                    if (string.IsNullOrEmpty(t.contentBase64)) continue;
                    byte[] bytes;
                    try { bytes = Convert.FromBase64String(t.contentBase64); }
                    catch (FormatException) { continue; }
                    files.Add(new FileAttachment
                    {
                        OdataType    = "#microsoft.graph.fileAttachment",
                        Name         = t.originalName,
                        ContentType  = t.mimetype,
                        IsInline     = false,
                        ContentBytes = bytes,
                    });
                }
                inlineAssets.AddRange(files);
                _log.LogInformation("Row {RowId}: attached {Count} file(s)", row.id, files.Count);
            }
            catch (Exception ex)
            {
                _log.LogWarning(ex, "Row {RowId}: fetching attachments failed — sending without them", row.id);
            }
        }

        if (inlineAssets.Count > 0) message.Attachments = inlineAssets;

        // Every notification we send is machine-generated and must SAY SO. Another ticketing
        // system that cannot tell will open a ticket for each one, reply to us, and we open a
        // ticket for that reply, forever. That is exactly what happened with HR's ServiceDesk
        // on 2026-07-10. The recipient denylist contains the blast; these headers are the cure.
        //   * X-Auto-Response-Suppress is what Exchange/Outlook honours for OOF + auto-replies.
        //   * X-Auto-Submitted mirrors RFC 3834 Auto-Submitted in x- form.
        //   * X-Loop lets a future us recognise our own mail coming back.
        // NOTE: Graph sendMail ONLY accepts custom headers whose name starts with "x-". The bare
        // RFC 3834 "Auto-Submitted" header was REJECTED by Graph ("should start with 'x'"), which
        // failed EVERY outbound email (incl. requester acknowledgements) for 4 days. Never re-add
        // a non-x- custom header here; the recipient denylist is the real loop protection anyway.
        var headers = new List<InternetMessageHeader>
        {
            new() { Name = "X-Auto-Response-Suppress",  Value = "All" },
            new() { Name = "X-Auto-Submitted",          Value = "auto-generated" },
            new() { Name = "X-Loop",                    Value = _graphFactory.Mailbox },
        };

        // RFC 5322 threading headers so the reply lands in the same Outlook
        // conversation thread as the original — also how the inbound poller
        // correlates the reply back to the ticket.
        if (!string.IsNullOrEmpty(row.inReplyTo))
        {
            headers.Add(new() { Name = "In-Reply-To", Value = row.inReplyTo });
            headers.Add(new() { Name = "References",  Value = row.inReplyTo });
        }
        message.InternetMessageHeaders = headers;

        // SaveToSentItems=false: do NOT keep a copy in the mailbox Sent Items. Every outbound
        // notification otherwise leaves a copy there, and that is what filled fss@ to its quota
        // (blocking delta sync + sendMail — the whole email outage). The DB outbox already keeps
        // the 'sent' audit trail, so nothing is lost. Combined with the weekly MailboxCleanupWorker.
        var request = new SendMailPostRequestBody { Message = message, SaveToSentItems = false };

        try
        {
            await _graphFactory.Client.Users[_graphFactory.Mailbox].SendMail.PostAsync(request, cancellationToken: ct);
        }
        catch (Exception ex) when (IsHeaderRejection(ex))
        {
            // Graph only guarantees custom headers prefixed "x-". If it rejects a standard one,
            // retry with the x- subset rather than drop the email. Loud, because we lose the
            // header other systems key on.
            _log.LogWarning(ex, "Graph rejected a standard header; retrying outbox row {Id} with x- headers only", row.id);
            message.InternetMessageHeaders = headers
                .Where(h => h.Name != null && h.Name.StartsWith("x-", StringComparison.OrdinalIgnoreCase))
                .ToList();
            await _graphFactory.Client.Users[_graphFactory.Mailbox].SendMail.PostAsync(
                new SendMailPostRequestBody { Message = message, SaveToSentItems = false }, cancellationToken: ct);
        }

        // Graph's sendMail doesn't return the new messageId synchronously.
        return null;
    }

    private static List<Recipient> ParseRecipients(string? raw)
    {
        if (string.IsNullOrWhiteSpace(raw)) return new List<Recipient>();
        return raw
            .Split(new[] { ',', ';' }, StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries)
            .Select(addr => new Recipient { EmailAddress = new EmailAddress { Address = addr } })
            .ToList();
    }

    // Graph rejects non "x-" custom headers on sendMail in some tenants. Detect that specific
    // failure so we can retry, and only that: a 401/429/5xx must still bubble up to MarkFailed.
    private static bool IsHeaderRejection(Exception ex)
    {
        var m = ex.Message ?? string.Empty;
        return m.Contains("header", StringComparison.OrdinalIgnoreCase)
            && (m.Contains("invalid", StringComparison.OrdinalIgnoreCase)
             || m.Contains("not allowed", StringComparison.OrdinalIgnoreCase)
             || m.Contains("unsupported", StringComparison.OrdinalIgnoreCase)
             || m.Contains("should start with", StringComparison.OrdinalIgnoreCase)   // Graph: "header ... should start with 'x'"
             || m.Contains("ErrorInvalidParameter", StringComparison.OrdinalIgnoreCase));
    }
}
