using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;
using Microsoft.Graph.Models;
using Microsoft.Graph.Models.ODataErrors;
using Microsoft.Graph.Users.Item.SendMail;
using Finance.GraphPoller.Configuration;
using Finance.GraphPoller.Graph;
using Finance.GraphPoller.Models;
using Finance.GraphPoller.Persistence;
using System.Net;
using System.Text.RegularExpressions;

namespace Finance.GraphPoller.Workers;

/// <summary>
/// Background worker. Every <c>Poller.IntervalSeconds</c> it pulls inbound
/// messages via Graph delta query and threads each reply onto its existing
/// Finance ticket (Conversations). THREAD-ONLY — never creates a ticket;
/// unmatched mail is logged + marked read. Per-message failure is isolated so
/// one bad message doesn't derail the loop.
/// </summary>
public sealed partial class GraphPollerWorker : BackgroundService
{
    private readonly ILogger<GraphPollerWorker> _log;
    private readonly GraphClientFactory _graphFactory;
    private readonly ConversationIngestRepository _repo;
    private readonly PollerStateRepository _state;
    private readonly EmailIngestionLogRepository _audit;
    private readonly PollerOptions _cfg;
    private readonly string[] _allowedDomains;
    private readonly InboundOptions _inbound;
    private readonly string[] _internalDomains;
    private readonly HashSet<string> _internalWhitelist;

    private int _tickCount;
    private DateTimeOffset _watermark;

    // When true (one-shot reconciliation backfill) the worker suppresses
    // mark-read so it never alters the shared mailbox read-state or the live
    // watermark. The ingest SP dedupes, so re-runs are idempotent.
    private bool _reconcileMode;

    public GraphPollerWorker(
        ILogger<GraphPollerWorker> log,
        GraphClientFactory graphFactory,
        ConversationIngestRepository repo,
        PollerStateRepository state,
        EmailIngestionLogRepository audit,
        IOptions<PollerOptions> cfg,
        IOptions<InboundOptions> inbound)
    {
        _log = log;
        _graphFactory = graphFactory;
        _repo = repo;
        _state = state;
        _audit = audit;
        _cfg = cfg.Value;
        _allowedDomains = (_cfg.AllowedSenderDomains ?? string.Empty)
            .Split(',', StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries)
            .Select(d => d.ToLowerInvariant())
            .ToArray();
        _inbound = inbound.Value;
        _internalDomains = (_inbound.InternalDomains ?? Array.Empty<string>())
            .Select(d => d.Trim().ToLowerInvariant())
            .Where(d => d.Length > 0)
            .ToArray();
        _internalWhitelist = new HashSet<string>(
            (_inbound.Whitelist ?? Array.Empty<string>())
                .Select(a => a.Trim().ToLowerInvariant())
                .Where(a => a.Length > 0),
            StringComparer.OrdinalIgnoreCase);
    }

    protected override async Task ExecuteAsync(CancellationToken ct)
    {
        if (!_graphFactory.IsConfigured)
        {
            _log.LogWarning("Graph is not configured (missing ClientSecret/Mailbox) — inbound poller is IDLE until configured and the service is restarted.");
            return;
        }

        _log.LogInformation("Finance Graph poller started. Mailbox={Mailbox} Interval={Interval}s Batch={Batch} Delta={Delta}",
            _graphFactory.Mailbox, _cfg.IntervalSeconds, _cfg.BatchSize, _cfg.UseDeltaQuery);

        _watermark = await _state.InitLastPolledIfMissingAsync(ct);
        _log.LogInformation("Watermark loaded: only messages received after {Watermark:O} will be ingested.", _watermark);

        try { await Task.Delay(TimeSpan.FromSeconds(5), ct); } catch (OperationCanceledException) { return; }

        var interval = TimeSpan.FromSeconds(_cfg.IntervalSeconds);
        while (!ct.IsCancellationRequested)
        {
            _tickCount++;
            var t0 = DateTime.UtcNow;
            try
            {
                var processed = await PollOnceAsync(ct);
                _log.LogInformation("Tick {Tick} done in {Ms}ms · processed={Processed}",
                    _tickCount, (int)(DateTime.UtcNow - t0).TotalMilliseconds, processed);
            }
            catch (OperationCanceledException) { break; }
            catch (Exception ex) { _log.LogError(ex, "Tick {Tick} failed", _tickCount); }

            try { await Task.Delay(interval, ct); } catch (OperationCanceledException) { break; }
        }
        _log.LogInformation("Finance Graph poller stopping.");
    }

    /// <summary>Public so PollerController can trigger an on-demand poll.</summary>
    public async Task<int> PollOnceAsync(CancellationToken ct)
    {
        try { await _state.SetTickHeartbeatAsync(DateTimeOffset.UtcNow, ct); }
        catch (Exception ex) { _log.LogWarning(ex, "Heartbeat write failed (non-blocking)"); }

        return _cfg.UseDeltaQuery ? await PollViaDeltaAsync(ct) : await PollViaWatermarkAsync(ct);
    }

    private async Task<int> PollViaWatermarkAsync(CancellationToken ct)
    {
        var msgs = await FetchUnreadBatchAsync(ct);
        if (msgs.Count == 0) return 0;

        var processed = 0;
        var highest = _watermark;
        var anyFailed = false;

        foreach (var m in msgs)
        {
            ct.ThrowIfCancellationRequested();
            try { if (await ProcessOneAsync(m, ct) is not null) processed++; }
            catch (Exception ex)
            {
                anyFailed = true;
                _log.LogError(ex, "Per-message failure {MessageId} — holding watermark at the clean prefix to retry", m.Id);
                await AuditErrorAsync(m, ex, ct);
            }
            finally
            {
                if (!anyFailed && m.ReceivedDateTime is DateTimeOffset rdt && rdt > highest)
                    highest = rdt;
            }
        }

        if (highest > _watermark)
        {
            _watermark = highest;
            await _state.SetLastPolledAsync(_watermark, ct);
        }
        return processed;
    }

    private static readonly string[] DeltaSelect = new[]
    {
        "id","internetMessageId","conversationId","subject","from",
        "receivedDateTime","body","hasAttachments","ccRecipients",
        "toRecipients","internetMessageHeaders","isRead"
    };

    private const int MaxDeltaPagesPerTick = 100;

    private async Task<int> PollViaDeltaAsync(CancellationToken ct)
    {
        try { return await RunDeltaDrainAsync(ct); }
        catch (ODataError ex) when (IsResyncRequired(ex))
        {
            _log.LogWarning("Delta cursor expired/invalid ({Code}) — clearing; next tick re-seeds from watermark {Watermark:O}.",
                ex.Error?.Code, _watermark);
            await _state.ClearDeltaLinkAsync(ct);
            return 0;
        }
        catch (ODataError ex) when (ex.ResponseStatusCode == 403)
        {
            // Mail.Read not consented yet — log concisely (not a stack trace
            // every tick) so UAT logs stay readable. Outbound is unaffected.
            if (_tickCount <= 1 || _tickCount % 20 == 0)
                _log.LogWarning("Inbound poll denied (403 — Mail.Read not consented for the app). Inbound capture is OFF until Mail.Read is admin-consented; outbound send is unaffected.");
            return 0;
        }
    }

    private async Task<int> RunDeltaDrainAsync(CancellationToken ct)
    {
        var savedCursor = await _state.GetDeltaLinkAsync(ct);
        var deltaReq = _graphFactory.Client
            .Users[_graphFactory.Mailbox]
            .MailFolders["inbox"]
            .Messages
            .Delta;

        var firstRun = string.IsNullOrEmpty(savedCursor);
        var page = firstRun
            ? await deltaReq.GetAsDeltaGetResponseAsync(req =>
              {
                  req.QueryParameters.Filter = $"receivedDateTime ge {_watermark.ToUniversalTime():yyyy-MM-ddTHH:mm:ssZ}";
                  req.QueryParameters.Select = DeltaSelect;
                  req.QueryParameters.Top = _cfg.BatchSize;
              }, ct)
            : await deltaReq.WithUrl(savedCursor).GetAsDeltaGetResponseAsync(cancellationToken: ct);

        if (firstRun) _log.LogInformation("Delta initial sync from receivedDateTime ge {Since:O}", _watermark);

        var processed = 0;
        var anyFailed = false;
        var maxReceived = _watermark;
        string? cursorToSave = null;
        var pages = 0;

        while (page != null)
        {
            foreach (var m in page.Value ?? new List<Message>())
            {
                ct.ThrowIfCancellationRequested();
                if (string.IsNullOrEmpty(m.Id) || IsRemoved(m)) continue;
                try
                {
                    if (await ProcessOneAsync(m, ct) is not null) processed++;
                    if (m.ReceivedDateTime is DateTimeOffset rdt && rdt > maxReceived) maxReceived = rdt;
                }
                catch (Exception ex)
                {
                    anyFailed = true;
                    _log.LogError(ex, "Delta per-message failure {MessageId} — holding cursor to retry next tick", m.Id);
                    await AuditErrorAsync(m, ex, ct);
                }
            }

            var endCursor = page.OdataDeltaLink;
            if (!string.IsNullOrEmpty(endCursor)) { cursorToSave = endCursor; break; }

            var next = page.OdataNextLink;
            if (string.IsNullOrEmpty(next)) break;
            if (++pages > MaxDeltaPagesPerTick) { cursorToSave = next; break; }

            page = await deltaReq.WithUrl(next).GetAsDeltaGetResponseAsync(cancellationToken: ct);
        }

        if (maxReceived > _watermark)
        {
            _watermark = maxReceived;
            try { await _state.SetLastPolledAsync(_watermark, ct); }
            catch (Exception ex) { _log.LogWarning(ex, "Delta floor-watermark persist failed (non-fatal)"); }
        }

        if (cursorToSave != null && !anyFailed)
            await _state.SetDeltaLinkAsync(cursorToSave, ct);
        else if (anyFailed)
            _log.LogWarning("Delta drain had per-message failures — cursor NOT advanced; retrying next tick.");

        return processed;
    }

    private static bool IsRemoved(Message m) =>
        m.AdditionalData != null && m.AdditionalData.ContainsKey("@removed");

    private static bool IsResyncRequired(ODataError ex) =>
        ex.ResponseStatusCode == 410
        || string.Equals(ex.Error?.Code, "resyncRequired", StringComparison.OrdinalIgnoreCase)
        || string.Equals(ex.Error?.Code, "syncStateNotFound", StringComparison.OrdinalIgnoreCase);

    private async Task AuditErrorAsync(Message m, Exception ex, CancellationToken ct)
    {
        try
        {
            var reason = ex.Message ?? string.Empty;
            if (reason.Length > 480) reason = reason.Substring(0, 480);
            await _audit.LogAsync(m.Id ?? string.Empty, m.InternetMessageId, m.From?.EmailAddress?.Address,
                m.Subject, m.ReceivedDateTime, "error", reason, null, m.IsRead, ct);
        }
        catch { /* audit is best-effort */ }
    }

    /// <summary>
    /// One-shot backfill of the last <paramref name="days"/> days across all
    /// folders, side effects suppressed. The ingest SP dedupes on messageId so
    /// only genuinely-missed replies are recovered. Safe alongside the live poller.
    /// </summary>
    public async Task<(int fetched, int threaded, int duplicate, int skipped, int errors)> ReconcileAsync(int days, CancellationToken ct)
    {
        _reconcileMode = true;
        try
        {
            var since = DateTimeOffset.UtcNow.AddDays(-Math.Abs(days));
            _log.LogInformation("RECONCILE backfill since {Since:O} (last {Days}d). No mark-read.", since, days);
            var msgs = await FetchSinceAsync(since, ct);
            _log.LogInformation("RECONCILE: {Count} messages in the window.", msgs.Count);

            int threaded = 0, duplicate = 0, skipped = 0, errors = 0;
            foreach (var m in msgs)
            {
                ct.ThrowIfCancellationRequested();
                try
                {
                    switch (await ProcessOneAsync(m, ct))
                    {
                        case IngestResult.Threaded:  threaded++;  break;
                        case IngestResult.Duplicate: duplicate++; break;
                        default:                     skipped++;   break; // NoMatch or null noise
                    }
                }
                catch (Exception ex)
                {
                    errors++;
                    _log.LogError(ex, "RECONCILE per-message failure {MessageId}", m.Id);
                    try { await _audit.LogAsync(m.Id ?? string.Empty, m.InternetMessageId, m.From?.EmailAddress?.Address, m.Subject, m.ReceivedDateTime, "error", ex.Message, null, m.IsRead, ct); } catch { }
                }
            }
            _log.LogInformation("RECONCILE done: fetched={Fetched} threaded={Threaded} duplicate={Duplicate} skipped={Skipped} errors={Errors}",
                msgs.Count, threaded, duplicate, skipped, errors);
            return (msgs.Count, threaded, duplicate, skipped, errors);
        }
        finally { _reconcileMode = false; }
    }

    private async Task<List<Message>> FetchSinceAsync(DateTimeOffset since, CancellationToken ct)
    {
        var sinceIso = since.ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ssZ");
        var all = new List<Message>();
        var page = await _graphFactory.Client.Users[_graphFactory.Mailbox].Messages.GetAsync(req =>
        {
            req.QueryParameters.Filter = $"receivedDateTime gt {sinceIso}";
            req.QueryParameters.Top = _cfg.BatchSize;
            req.QueryParameters.Select = new[]
            {
                "id","internetMessageId","conversationId","subject","from",
                "receivedDateTime","body","hasAttachments","ccRecipients",
                "toRecipients","internetMessageHeaders"
            };
            req.QueryParameters.Orderby = new[] { "receivedDateTime asc" };
        }, ct);

        var pages = 0;
        while (page != null)
        {
            if (page.Value != null) all.AddRange(page.Value);
            if (string.IsNullOrEmpty(page.OdataNextLink) || ++pages > 50) break;
            page = await _graphFactory.Client.Users[_graphFactory.Mailbox].Messages
                .WithUrl(page.OdataNextLink).GetAsync(cancellationToken: ct);
        }
        return all;
    }

    private async Task<List<Message>> FetchUnreadBatchAsync(CancellationToken ct)
    {
        var sinceIso = _watermark.ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ssZ");
        var page = await _graphFactory.Client.Users[_graphFactory.Mailbox].Messages.GetAsync(req =>
        {
            req.QueryParameters.Filter = $"receivedDateTime gt {sinceIso}";
            req.QueryParameters.Top = _cfg.BatchSize;
            req.QueryParameters.Select = new[]
            {
                "id","internetMessageId","conversationId","subject","from",
                "receivedDateTime","body","hasAttachments","ccRecipients",
                "toRecipients","internetMessageHeaders"
            };
            req.QueryParameters.Orderby = new[] { "receivedDateTime asc" };
        }, ct);
        return page?.Value ?? new List<Message>();
    }

    /// <summary>
    /// Returns the ingest result if the message reached the ingest SP, or null
    /// if skipped as non-human noise (system / self / auto-reply / disallowed domain).
    /// </summary>
    private async Task<IngestResult?> ProcessOneAsync(Message m, CancellationToken ct)
    {
        var fromAddr = m.From?.EmailAddress?.Address;

        Task Audit(string decision, string? reason, long? workOrderId) =>
            _audit.LogAsync(m.Id ?? string.Empty, m.InternetMessageId, fromAddr, m.Subject,
                m.ReceivedDateTime, decision, reason, workOrderId, m.IsRead, ct);

        if (string.IsNullOrWhiteSpace(fromAddr) || IsSystemAddress(fromAddr))
        {
            _log.LogInformation("Skipping non-human message from {From} ({MessageId})", fromAddr ?? "<none>", m.Id);
            await Audit("skipped_system", $"from={fromAddr ?? "<none>"}", null);
            await MarkReadAsync(m.Id!, ct);
            return null;
        }

        if (string.Equals(fromAddr, _graphFactory.Mailbox, StringComparison.OrdinalIgnoreCase))
        {
            await Audit("skipped_self", "mailbox == fromAddr", null);
            await MarkReadAsync(m.Id!, ct);
            return null;
        }

        if (IsAutomatedReply(m))
        {
            _log.LogInformation("Skipping auto-reply / OOO from {From} ({MessageId})", fromAddr, m.Id);
            await Audit("skipped_auto", "auto-submitted or OOO subject", null);
            await MarkReadAsync(m.Id!, ct);
            return null;
        }

        if (_allowedDomains.Length > 0 && !DomainAllowed(fromAddr!))
        {
            _log.LogInformation("Skipping disallowed-domain sender {From} ({MessageId})", fromAddr, m.Id);
            await Audit("skipped_domain", $"domain not in allow-list", null);
            await MarkReadAsync(m.Id!, ct);
            return null;
        }

        var payload = BuildPayload(m, fromAddr!);

        // Outlook embeds signature/banner images as INLINE attachments referenced by
        // src="cid:<id>"; browsers can't resolve cid:, so fold them into the body as
        // data: URLs (mirrors the ServiceDesk poller) and store self-contained HTML.
        // Graph may report HasAttachments=false when every attachment is inline, so we
        // trust the cid: reference in the body. Skipped in reconcile mode (extra calls).
        if (!_reconcileMode && !string.IsNullOrEmpty(payload.BodyHtml)
            && payload.BodyHtml!.Contains("cid:", StringComparison.OrdinalIgnoreCase))
        {
            payload = payload with { BodyHtml = await InlineCidImagesAsync(m.Id!, payload.BodyHtml!, ct) };
        }

        var outcome = await _repo.IngestReplyAsync(payload, ct, createOnly: _reconcileMode);

        // No existing ticket matched. Create an Unassigned ticket so finance can
        // triage it (live mode only; reconcile just threads). WHETHER a given sender
        // may open a ticket is decided in the DB (Finance_PollerSetting) inside the
        // SP, not hardcoded here, so the rule changes on the fly with no redeploy.
        // The SP may instead thread onto an existing open ticket (same sender +
        // subject) or return Skipped when the policy excludes the sender.
        if (outcome.Result == IngestResult.NoMatch && !_reconcileMode)
        {
            // Internal staff (@ali-sons.com) raise NEW tickets in the FSS portal, not by
            // email. A new-request email from an internal sender (not whitelisted) gets a
            // "use the portal" reply INSTEAD of a ticket. Replies to an existing ticket
            // never reach here (they thread above via [FIN-id]); external vendors and
            // whitelisted internal addresses still create tickets by email.
            if (_inbound.PortalReplyEnabled && IsInternalSender(fromAddr!) && !IsWhitelisted(fromAddr!))
            {
                await SendPortalReplyAsync(m, fromAddr!, ct);
                await Audit("skipped_internal_portal", "internal sender -> asked to use FSS portal, no ticket", null);
                await MarkReadAsync(m.Id!, ct);
                _log.LogInformation("Internal sender {From} emailed a new request -> portal reply sent, no ticket ({MessageId})", fromAddr, m.Id);
                return IngestResult.Skipped;
            }
            outcome = await _repo.CreateUnassignedTicketAsync(payload, ct);
        }

        var auditDecision = outcome.Result switch
        {
            IngestResult.Threaded  => "threaded",
            IngestResult.Created   => "created_unassigned",
            IngestResult.Duplicate => "already_logged",
            IngestResult.Skipped   => "skipped_policy",
            _                      => "skipped_no_match",
        };
        await Audit(auditDecision, $"sp result={outcome.Result}", outcome.WorkOrderId);

        // Mark read after the ingest call succeeded (Threaded / Duplicate /
        // NoMatch all mean "don't reprocess"). If ingest threw, the message
        // stays unread so the next tick retries.
        await MarkReadAsync(m.Id!, ct);

        _log.LogInformation("{Result} {MessageId} -> ticket #{WorkOrderId} conv={Conv}",
            outcome.Result, m.Id, outcome.WorkOrderId, outcome.ConversationId);

        // Persist inbound file attachments when we threaded a reply OR created a new
        // Unassigned ticket (both have a fresh conversation to attach to). Duplicate
        // already has them from the first pass; NoMatch has no conversation.
        if ((outcome.Result == IngestResult.Threaded || outcome.Result == IngestResult.Created)
            && outcome.ConversationId.HasValue && outcome.WorkOrderId.HasValue)
        {
            await SaveInboundAttachmentsAsync(m.Id!, outcome.ConversationId.Value, outcome.WorkOrderId.Value, ct);
        }

        return outcome.Result;
    }

    private async Task SaveInboundAttachmentsAsync(string messageId, long conversationId, long workOrderId, CancellationToken ct)
    {
        try
        {
            var list = await _graphFactory.Client
                .Users[_graphFactory.Mailbox]
                .Messages[messageId]
                .Attachments
                .GetAsync(cancellationToken: ct);

            var atts = list?.Value?.OfType<FileAttachment>()
                .Where(a => a.IsInline != true && a.ContentBytes != null && a.ContentBytes.Length > 0)
                .ToList() ?? new();
            if (atts.Count == 0) return;

            int saved = 0;
            foreach (var a in atts)
            {
                try
                {
                    await _repo.SaveInboundAttachmentAsync(
                        conversationId: conversationId,
                        workOrderId:    workOrderId,
                        originalName:   SanitizeFilename(a.Name ?? "attachment"),
                        mimeType:       a.ContentType ?? "application/octet-stream",
                        sizeBytes:      a.Size ?? a.ContentBytes!.Length,
                        contentBase64:  Convert.ToBase64String(a.ContentBytes!),
                        ct: ct);
                    saved++;
                }
                catch (Exception ex) { _log.LogWarning(ex, "Saving attachment {Name} ({MessageId}) failed", a.Name, messageId); }
            }
            _log.LogInformation("Saved {Saved}/{Total} inbound attachments on conversation {Conv}", saved, atts.Count, conversationId);
        }
        catch (Exception ex) { _log.LogWarning(ex, "Fetching attachments for {MessageId} failed", messageId); }
    }

    private static string SanitizeFilename(string name)
    {
        var s = name ?? string.Empty;
        s = Regex.Replace(s, @"[\x00-\x1f\x7f]", string.Empty);
        s = Regex.Replace(s, @"[\\/:*?""<>|]", "_");
        s = Regex.Replace(s, @"[^\x20-\x7E]", "_");
        s = Regex.Replace(s, @"\s+", " ");
        s = Regex.Replace(s, @"_+", "_").Trim();
        if (s.Length > 200) s = s.Substring(0, 200);
        return string.IsNullOrWhiteSpace(s) ? "attachment" : s;
    }

    private async Task MarkReadAsync(string messageId, CancellationToken ct)
    {
        if (_reconcileMode) return;
        try
        {
            await _graphFactory.Client.Users[_graphFactory.Mailbox].Messages[messageId]
                .PatchAsync(new Message { IsRead = true }, cancellationToken: ct);
        }
        catch (Exception ex)
        {
            // Mark-as-read is hygiene only and must NEVER poison ingestion: the ticket /
            // thread is already committed before this runs. If the Graph app lacks
            // Mail.ReadWrite the PATCH is denied — log a warning and continue so the
            // message still counts as processed and the delta cursor can advance.
            _log.LogWarning(ex, "Mark-as-read failed for {MessageId} (grant Graph Mail.ReadWrite to mark mail read) — continuing", messageId);
        }
    }

    private bool DomainAllowed(string addr)
    {
        var at = addr.LastIndexOf('@');
        if (at < 0 || at == addr.Length - 1) return false;
        var domain = addr[(at + 1)..].ToLowerInvariant();
        return _allowedDomains.Contains(domain);
    }

    private bool IsInternalSender(string addr)
    {
        if (_internalDomains.Length == 0) return false;
        var at = addr.LastIndexOf('@');
        if (at < 0 || at == addr.Length - 1) return false;
        var domain = addr[(at + 1)..].ToLowerInvariant();
        return _internalDomains.Contains(domain);
    }

    // A whitelist entry may be an EXACT address ("vivek.k@ali-sons.com") OR a whole
    // domain ("partner.com" or "@partner.com") — either lets that sender create tickets
    // by email despite an otherwise-blocked internal domain. Full admin control from config.
    private bool IsWhitelisted(string addr)
    {
        var a = addr.Trim();
        if (_internalWhitelist.Contains(a)) return true;               // exact address
        var at = a.LastIndexOf('@');
        if (at < 0 || at == a.Length - 1) return false;
        var domain = a[(at + 1)..];
        return _internalWhitelist.Contains(domain)                     // "partner.com"
            || _internalWhitelist.Contains("@" + domain);              // "@partner.com"
    }

    /// <summary>
    /// Emails an internal sender back telling them to raise the request in the FSS
    /// portal (staff don't open tickets by email). Best-effort — a send failure is
    /// logged but never blocks processing. Sets X-Auto-Response-Suppress so it can't
    /// start an auto-reply loop; sent from the finance mailbox, saved to Sent Items.
    /// </summary>
    private async Task SendPortalReplyAsync(Message original, string toAddr, CancellationToken ct)
    {
        if (_reconcileMode) return;
        try
        {
            var portal = string.IsNullOrWhiteSpace(_inbound.PortalUrl)
                ? "https://fss.ali-sons.com" : _inbound.PortalUrl.TrimEnd('/');
            var msg = new Message
            {
                Subject = "Please raise your request via the FSS portal",
                Body = new ItemBody { ContentType = BodyType.Html, Content = BuildPortalReplyHtml(original.From?.EmailAddress?.Name, portal) },
                ToRecipients = new List<Recipient> { new() { EmailAddress = new EmailAddress { Address = toAddr } } },
                InternetMessageHeaders = new List<InternetMessageHeader>
                {
                    new() { Name = "X-Auto-Response-Suppress", Value = "All" },
                },
            };
            var request = new SendMailPostRequestBody { Message = msg, SaveToSentItems = true };
            await _graphFactory.Client.Users[_graphFactory.Mailbox].SendMail.PostAsync(request, cancellationToken: ct);
            _log.LogInformation("Portal reply sent to internal sender {To}", toAddr);
        }
        catch (Exception ex)
        {
            _log.LogWarning(ex, "Portal reply to {To} failed (continuing; no ticket was created)", toAddr);
        }
    }

    private static string BuildPortalReplyHtml(string? name, string portal)
    {
        var greeting = string.IsNullOrWhiteSpace(name) ? "Hello," : $"Dear {WebUtility.HtmlEncode(name)},";
        return
            "<!DOCTYPE html><html><head><meta charset=\"utf-8\"><meta name=\"viewport\" content=\"width=device-width,initial-scale=1\">"
          + "<style>body{margin:0;padding:0;background:#EEF1F5;font-family:Arial,Helvetica,sans-serif;line-height:1.6;color:#333;}"
          + ".fin-shell{max-width:600px;margin:0 auto;background:#FFFFFF;}.fin-content{padding:24px 28px;font-size:14px;}"
          + ".fin-content h2{font-size:17px;color:#0F2B5B;margin:0 0 10px 0;font-family:Georgia,'Times New Roman',serif;}"
          + ".btn{display:inline-block;padding:10px 22px;background:#0F2B5B;color:#ffffff !important;text-decoration:none;border-radius:4px;font-weight:bold;}"
          + ".note{background:#FEF3F2;border-left:4px solid #B42318;padding:10px 14px;border-radius:0 4px 4px 0;color:#7A271A;font-size:13px;margin:14px 0;}</style></head>"
          + "<body><div class=\"fin-shell\">"
          + "<table cellpadding=\"0\" cellspacing=\"0\" border=\"0\" style=\"width:100%;border-collapse:collapse;\"><tr>"
          + "<td width=\"32%\" style=\"height:8px;background:#D1D5DB;line-height:0;font-size:0;\">&nbsp;</td>"
          + "<td width=\"68%\" style=\"height:8px;background:#2E7D32;line-height:0;font-size:0;\">&nbsp;</td></tr></table>"
          + "<table cellpadding=\"0\" cellspacing=\"0\" border=\"0\" style=\"width:100%;background:#FFFFFF;border-bottom:1px solid #E5EAF0;border-collapse:collapse;\"><tr>"
          + "<td style=\"padding:18px 28px;font-family:Georgia,'Times New Roman',serif;\">"
          + "<div style=\"font-size:20px;font-weight:600;color:#0F2B5B;letter-spacing:.3px;\">Ali &amp; Sons</div>"
          + "<div style=\"font-size:12px;color:#2E7D32;letter-spacing:1px;text-transform:uppercase;\">Finance Desk</div>"
          + "</td></tr></table>"
          + "<div class=\"fin-content\">"
          + "<h2>Please raise your request via the FSS portal</h2>"
          + $"<p>{greeting}</p>"
          + "<p>Thank you for contacting the Finance Desk. Ali &amp; Sons staff raise tickets through the <strong>FSS portal</strong>, not by email.</p>"
          + $"<p style=\"margin:18px 0;\"><a href=\"{portal}\" class=\"btn\">Create your ticket in the FSS portal</a></p>"
          + $"<p>Or go to: <a href=\"{portal}\">{portal}</a></p>"
          + "<p>Once submitted via the portal it is tracked and assigned automatically.</p>"
          + "<div class=\"note\"><strong>Please note:</strong> this email did <strong>not</strong> create a ticket.</div>"
          + "<p style=\"margin-top:18px;color:#6B7280;font-size:13px;\">Regards,<br/>"
          + "<strong style=\"color:#0F2B5B;\">Finance Department</strong><br/><span style=\"color:#2E7D32;\">Ali &amp; Sons Holding</span></p>"
          + "</div></div></body></html>";
    }

    // Fetch the message's file attachments and swap every src="cid:<id>" in the HTML
    // body for a data:<mime>;base64,<...> URL so signature/banner images render in a
    // browser. Mirrors the ServiceDesk poller. The cid token may match the attachment's
    // ContentId OR its Name (filename) — Outlook is inconsistent — so we try both.
    private async Task<string> InlineCidImagesAsync(string messageId, string html, CancellationToken ct)
    {
        try
        {
            // No $select here: contentId/contentBytes only exist on the FileAttachment
            // subtype, and $select-ing them makes Graph reject the polymorphic request.
            var list = await _graphFactory.Client
                .Users[_graphFactory.Mailbox]
                .Messages[messageId]
                .Attachments
                .GetAsync(cancellationToken: ct);

            var atts = list?.Value?.OfType<FileAttachment>().ToList() ?? new();
            if (atts.Count == 0) return html;

            var replacedRefs = 0;
            foreach (var file in atts)
            {
                if (file.ContentBytes == null || file.ContentBytes.Length == 0) continue;
                var mime = string.IsNullOrEmpty(file.ContentType) ? "image/png" : file.ContentType;
                var dataUrl = $"data:{mime};base64,{Convert.ToBase64String(file.ContentBytes)}";

                var tokens = new List<string>();
                if (!string.IsNullOrEmpty(file.ContentId)) tokens.Add(file.ContentId.Trim('<', '>'));
                if (!string.IsNullOrEmpty(file.Name))      tokens.Add(file.Name);

                foreach (var token in tokens.Where(t => !string.IsNullOrEmpty(t)).Distinct(StringComparer.OrdinalIgnoreCase))
                {
                    var before = html.Length;
                    html = html
                        .Replace($"cid:{token}", dataUrl, StringComparison.OrdinalIgnoreCase)
                        .Replace($"cid:<{token}>", dataUrl, StringComparison.OrdinalIgnoreCase);
                    if (html.Length != before) replacedRefs++;
                }
            }

            var remaining = Regex.Matches(html, @"cid:[^""'>\s]+").Count;
            _log.LogInformation("Message {MessageId}: inlined {Replaced} cid image ref(s), {Remaining} unresolved", messageId, replacedRefs, remaining);
        }
        catch (Exception ex)
        {
            _log.LogWarning(ex, "Inlining cid: images failed for {MessageId} — body may show broken images", messageId);
        }
        return html;
    }

    private static EmailPayload BuildPayload(Message m, string fromAddr) =>
        new(
            MessageId:      m.Id!,
            ConversationId: m.ConversationId,
            Subject:        m.Subject ?? "(no subject)",
            FromEmail:      fromAddr,
            FromName:       m.From?.EmailAddress?.Name,
            ReceivedAt:     m.ReceivedDateTime ?? DateTimeOffset.UtcNow,
            BodyHtml:       m.Body?.ContentType == BodyType.Html ? m.Body?.Content : null,
            BodyText:       m.Body?.ContentType == BodyType.Text ? m.Body?.Content : StripHtml(m.Body?.Content),
            CcRecipients:   JoinAddresses(m.CcRecipients),
            ToRecipients:   JoinAddresses(m.ToRecipients));

    private static string? JoinAddresses(IEnumerable<Recipient>? recipients)
    {
        if (recipients == null) return null;
        var addrs = recipients
            .Select(r => r.EmailAddress?.Address)
            .Where(a => !string.IsNullOrWhiteSpace(a))
            .Select(a => a!.Trim())
            .Distinct(StringComparer.OrdinalIgnoreCase)
            .ToArray();
        return addrs.Length == 0 ? null : string.Join(",", addrs);
    }

    // Mailboxes that belong to a MACHINE, not a person. Mail from these must never create a
    // ticket and must never receive a reply. hrsupport@ is here because HR's ServiceDesk opened
    // a ticket for every mail we sent it and mailed us back, which opened a Finance ticket, in a
    // loop that ran from go-live until 2026-07-10. Mirrors dbo.Finance_EmailSuppressedRecipient
    // on the outbound side; kept in code too so a poller with a stale DB is still safe.
    private static readonly string[] SystemMailboxFragments = new[]
    {
        "hrsupport@", "itsupport@", "servicedesk@",
        "noreply@", "no-reply@", "donotreply@", "do-not-reply@",
        "postmaster@", "mailer-daemon@", "mailerdaemon@",
    };

    private static bool IsSystemAddress(string addr) =>
        addr.StartsWith("MicrosoftExchange", StringComparison.OrdinalIgnoreCase)
        || addr.Contains("@exchange.microsoft.com", StringComparison.OrdinalIgnoreCase)
        || SystemMailboxFragments.Any(f => addr.Contains(f, StringComparison.OrdinalIgnoreCase));

    private static readonly string[] AutoReplySubjectPrefixes = new[]
    {
        "automatic reply:", "auto-reply:", "auto reply:", "autoreply:",
        "out of office:", "out of the office:", "out-of-office:",
        "out of office autoreply:", "vacation reply:",
        "abwesenheitsnotiz", "réponse automatique",
    };

    // Another ticketing system's notifications arrive with NO auto-reply headers at all (HR's
    // ServiceDesk sets none), so the subject is the only tell. Match on their ticket-id token
    // "-#58240#-" rather than on English phrases: "has been closed" could plausibly be written
    // by a human, and skipping a human's mail silently loses a ticket. The id token cannot.
    // Observed forms, all of which carry it:
    //   "Your request has been logged with request ID -#58240#-"
    //   "Your Request with ID :-#58216#- has been closed."
    //   "Your Ticket Number -#58238#- has been assigned to ..."
    private static readonly System.Text.RegularExpressions.Regex ForeignTicketIdToken =
        new(@"-#\d{3,}#-", System.Text.RegularExpressions.RegexOptions.Compiled);

    private static bool IsAutomatedReply(Message m)
    {
        var subject = (m.Subject ?? string.Empty).TrimStart();
        foreach (var prefix in AutoReplySubjectPrefixes)
            if (subject.StartsWith(prefix, StringComparison.OrdinalIgnoreCase)) return true;

        // A machine that does not declare itself. Anywhere in the subject, because these arrive
        // as "Re: Your request has been logged with request ID -#58240#- [FIN-2026000955]".
        if (ForeignTicketIdToken.IsMatch(subject)) return true;

        var headers = m.InternetMessageHeaders;
        if (headers == null) return false;

        foreach (var h in headers)
        {
            if (h?.Name == null || h.Value == null) continue;
            var name = h.Name.Trim();
            var value = h.Value.Trim();

            // RFC 3834: any value other than "no" means machine-generated.
            if (string.Equals(name, "Auto-Submitted", StringComparison.OrdinalIgnoreCase)
                || string.Equals(name, "X-Auto-Submitted", StringComparison.OrdinalIgnoreCase))
            {
                if (!string.Equals(value, "no", StringComparison.OrdinalIgnoreCase)) return true;
            }
            else if (name.StartsWith("X-Autoreply", StringComparison.OrdinalIgnoreCase)
                  || name.StartsWith("X-Auto-Reply", StringComparison.OrdinalIgnoreCase)
                  || name.StartsWith("X-Autorespond", StringComparison.OrdinalIgnoreCase)
                  // Our own mail coming back at us.
                  || string.Equals(name, "X-Loop", StringComparison.OrdinalIgnoreCase)
                  // Exchange/Outlook suppression marker, set by us and by most ITSM tools.
                  || string.Equals(name, "X-Auto-Response-Suppress", StringComparison.OrdinalIgnoreCase)
                  // Mailing lists and bulk senders.
                  || string.Equals(name, "List-Id", StringComparison.OrdinalIgnoreCase)
                  || string.Equals(name, "List-Unsubscribe", StringComparison.OrdinalIgnoreCase))
            {
                return true;
            }
            else if (string.Equals(name, "Precedence", StringComparison.OrdinalIgnoreCase))
            {
                if (value.Equals("auto_reply", StringComparison.OrdinalIgnoreCase)
                 || value.Equals("bulk", StringComparison.OrdinalIgnoreCase)
                 || value.Equals("list", StringComparison.OrdinalIgnoreCase)
                 || value.Equals("junk", StringComparison.OrdinalIgnoreCase)) return true;
            }
            // A null Return-Path ("<>") is the classic never-reply-to-this marker.
            else if (string.Equals(name, "Return-Path", StringComparison.OrdinalIgnoreCase)
                  && (value == "<>" || value.Length == 0))
            {
                return true;
            }
        }
        return false;
    }

    private static string? StripHtml(string? html)
    {
        if (string.IsNullOrEmpty(html)) return html;
        var noTags = HtmlTagRegex().Replace(html, " ");
        var collapsed = WhitespaceRegex().Replace(noTags, " ");
        return WebUtility.HtmlDecode(collapsed).Trim();
    }

    [GeneratedRegex("<[^>]+>")]
    private static partial Regex HtmlTagRegex();

    [GeneratedRegex(@"\s+")]
    private static partial Regex WhitespaceRegex();
}
