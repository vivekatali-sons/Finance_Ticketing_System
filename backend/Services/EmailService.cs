using TicketingSystem.API.Repositories.Interfaces;
using TicketingSystem.API.Services.Interfaces;

namespace TicketingSystem.API.Services;

/// <summary>
/// The single, centralized outbound-email path. Composes nothing itself — it
/// just ENQUEUES into Finance_EmailOutbox (the audit record) via a stored
/// procedure, stamped with the [FIN-{workOrderId}] token so inbound replies
/// thread back. The separate Finance.GraphPoller drains the queue and sends via
/// Microsoft Graph, marking each row sent/failed. (Content/templates are built
/// by NotificationService + EmailTemplateService.)
/// </summary>
public class EmailService : IEmailService
{
    private readonly IEmailRepository _emailRepository;
    private readonly ILogger<EmailService> _logger;

    public EmailService(IEmailRepository emailRepository, ILogger<EmailService> logger)
    {
        _emailRepository = emailRepository;
        _logger = logger;
    }

    /// <summary>Appends the [FIN-{id}] correlation token so the inbound poller can thread replies.</summary>
    private static string WithTicketToken(string subject, long? workOrderId)
    {
        if (!workOrderId.HasValue) return subject;
        var token = $"[FIN-{workOrderId.Value}]";
        return subject.Contains(token, StringComparison.OrdinalIgnoreCase) ? subject : $"{subject} {token}";
    }

    public Task SendEmailAsync(string to, string subject, string body)
        => EnqueueAsync(to, null, subject, body, null, "Notification");

    public Task SendEmailAsync(string to, string subject, string body, long? workOrderId, string emailType)
        => EnqueueAsync(to, null, subject, body, workOrderId, emailType);

    public async Task SendEmailWithAttachmentsAsync(string to, string? cc, string subject, string body,
        List<string>? attachmentPaths, long? workOrderId, string emailType)
    {
        // Stage each file as a Finance_EmailOutboxAttachment (base64). The Graph
        // poller reads these ids (usp_FinanceOutbox_GetAttachments) and ships them
        // as fileAttachments, so the marked recipient gets the files too.
        string? attachmentIds = null;
        if (attachmentPaths is { Count: > 0 })
        {
            var ids = new List<int>();
            foreach (var path in attachmentPaths)
            {
                try
                {
                    if (!File.Exists(path)) { _logger.LogWarning("Outbox attachment not found on disk: {Path} (skipped)", path); continue; }
                    var bytes = await File.ReadAllBytesAsync(path);
                    var name = Path.GetFileName(path);
                    var id = await _emailRepository.AddOutboxAttachmentAsync(name, GuessMimeType(name), Convert.ToBase64String(bytes));
                    if (id > 0) ids.Add(id);
                }
                catch (Exception ex) { _logger.LogWarning(ex, "Failed to stage outbox attachment {Path} (skipped)", path); }
            }
            if (ids.Count > 0) attachmentIds = string.Join(",", ids);
        }
        await EnqueueAsync(to, cc, subject, body, workOrderId, emailType, attachmentIds);
    }

    private static string GuessMimeType(string fileName)
    {
        var ext = Path.GetExtension(fileName).ToLowerInvariant();
        return ext switch
        {
            ".pdf" => "application/pdf",
            ".png" => "image/png",
            ".jpg" or ".jpeg" => "image/jpeg",
            ".gif" => "image/gif",
            ".doc" => "application/msword",
            ".docx" => "application/vnd.openxmlformats-officedocument.wordprocessingml.document",
            ".xls" => "application/vnd.ms-excel",
            ".xlsx" => "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet",
            ".csv" => "text/csv",
            ".txt" => "text/plain",
            ".zip" => "application/zip",
            ".eml" => "message/rfc822",
            ".msg" => "application/vnd.ms-outlook",
            _ => "application/octet-stream",
        };
    }

    private async Task EnqueueAsync(string to, string? cc, string subject, string body, long? workOrderId, string emailType, string? attachmentIds = null)
    {
        var tokenSubject = WithTicketToken(subject, workOrderId);
        // Single chokepoint: every outbound finance email gets the standard
        // Ali & Sons letterhead (header + footer, cid:finance-logo). Idempotent —
        // a body that's already a full HTML doc / already wrapped is left as-is.
        var letterheadBody = FinanceEmailLetterhead.Wrap(body, workOrderId);
        var outboxId = await _emailRepository.EnqueueOutboxAsync(
            workOrderId, mode: emailType, toEmail: to, ccEmail: cc, bccEmail: null,
            subject: tokenSubject, htmlBody: letterheadBody, attachmentIds: attachmentIds);
        _logger.LogInformation("Queued outbox email {OutboxId} to {To} cc={Cc} (ticket=#{WorkOrderId}, type={Type}, attachments={Att})",
            outboxId, to, cc, workOrderId, emailType, attachmentIds ?? "none");
    }
}
