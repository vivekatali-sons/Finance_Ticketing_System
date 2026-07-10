using TicketingSystem.API.Models.Entities;

namespace TicketingSystem.API.Repositories.Interfaces;

public interface IEmailRepository
{
    /// <summary>
    /// Gets SMTP configuration from SD_controlfile table
    /// </summary>
    Task<EmailConfig?> GetEmailConfigAsync();

    /// <summary>
    /// Saves an email message to SD_email_message table
    /// </summary>
    Task<long> SaveEmailMessageAsync(EmailMessage message);

    /// <summary>
    /// Updates the status of an email message after sending
    /// </summary>
    Task UpdateEmailStatusAsync(long id, string status, string? errorMessage = null);

    /// <summary>
    /// Gets pending emails for batch sending
    /// </summary>
    Task<IEnumerable<EmailMessage>> GetPendingEmailsAsync(int maxCount = 50);

    /// <summary>
    /// Queues an outbound email into Finance_EmailOutbox for the Graph poller
    /// to send. Returns the new outbox row id.
    /// </summary>
    Task<int> EnqueueOutboxAsync(long? workOrderId, string mode, string toEmail, string? ccEmail,
        string? bccEmail, string subject, string htmlBody, string? inReplyTo = null, string? attachmentIds = null);

    /// <summary>Stage one outbound attachment (base64) for the Graph poller to ship. Returns the new id.</summary>
    Task<int> AddOutboxAttachmentAsync(string originalName, string? mimetype, string contentBase64);
}
