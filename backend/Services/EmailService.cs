using TicketingSystem.API.Configuration;
using TicketingSystem.API.Models.Entities;
using TicketingSystem.API.Repositories.Interfaces;
using TicketingSystem.API.Services.Interfaces;
using MailKit.Net.Smtp;
using MailKit.Security;
using MimeKit;

namespace TicketingSystem.API.Services;

public class EmailService : IEmailService
{
    private readonly SmtpSettings _smtpSettings;
    private readonly IWorkOrderRepository _workOrderRepository;
    private readonly IEmailRepository _emailRepository;
    private readonly ILogger<EmailService> _logger;
    private readonly string _frontendUrl;
    private EmailConfig? _cachedDbConfig;
    private DateTime _configCacheTime = DateTime.MinValue;

    public EmailService(
        SmtpSettings smtpSettings,
        IWorkOrderRepository workOrderRepository,
        IEmailRepository emailRepository,
        ILogger<EmailService> logger)
    {
        _smtpSettings = smtpSettings;
        _workOrderRepository = workOrderRepository;
        _emailRepository = emailRepository;
        _logger = logger;
        _frontendUrl = Environment.GetEnvironmentVariable("FRONTEND_URL") ?? "http://localhost:3000";
    }

    /// <summary>
    /// Gets SMTP configuration, preferring database config over appsettings
    /// </summary>
    private async Task<(string? Host, int Port, string? User, string? Password, string? FromEmail, string? FromName, bool EnableSsl)> GetSmtpConfigAsync()
    {
        // Try to get config from database (cache for 5 minutes)
        if (_cachedDbConfig == null || DateTime.UtcNow.Subtract(_configCacheTime).TotalMinutes > 5)
        {
            try
            {
                _cachedDbConfig = await _emailRepository.GetEmailConfigAsync();
                _configCacheTime = DateTime.UtcNow;
            }
            catch (Exception ex)
            {
                _logger.LogWarning(ex, "Failed to load email config from database, using appsettings");
            }
        }

        // Use database config if available, otherwise fall back to appsettings
        if (_cachedDbConfig != null && !string.IsNullOrWhiteSpace(_cachedDbConfig.SmtpHost))
        {
            return (
                _cachedDbConfig.SmtpHost,
                _cachedDbConfig.SmtpPort,
                _cachedDbConfig.SmtpUser,
                _cachedDbConfig.SmtpPassword,
                _cachedDbConfig.FromEmail,
                _cachedDbConfig.FromName ?? "Ticketing Support",
                _cachedDbConfig.EnableSsl
            );
        }

        return (
            _smtpSettings.Host,
            _smtpSettings.Port,
            _smtpSettings.User,
            _smtpSettings.Password,
            _smtpSettings.From,
            "Ticketing Support",
            _smtpSettings.EnableSsl
        );
    }

    public async Task SendStatusChangeNotificationAsync(long workOrderId, string previousStatus, string newStatus)
    {
        try
        {
            // Get work order details
            var workOrder = await _workOrderRepository.GetBasicInfoAsync(workOrderId);
            if (workOrder == null)
            {
                _logger.LogWarning("Cannot send notification: WorkOrder {WorkOrderId} not found", workOrderId);
                return;
            }

            // Get requester email
            var requesterEmail = await _workOrderRepository.GetRequesterEmailAsync(workOrderId);
            if (string.IsNullOrWhiteSpace(requesterEmail))
            {
                _logger.LogWarning("Cannot send notification: No email for WorkOrder {WorkOrderId}", workOrderId);
                return;
            }

            var subject = $"Ticket #{workOrderId} Status Updated: {newStatus}";
            var ticketUrl = $"{_frontendUrl}/tickets/{workOrderId}";

            var body = $@"
<!DOCTYPE html>
<html>
<head>
    <style>
        body {{ font-family: Arial, sans-serif; line-height: 1.6; color: #333; }}
        .container {{ max-width: 600px; margin: 0 auto; padding: 20px; }}
        .header {{ background-color: #1890ff; color: white; padding: 20px; text-align: center; }}
        .content {{ padding: 20px; background-color: #f9f9f9; }}
        .status-change {{ background-color: #fff; padding: 15px; border-left: 4px solid #1890ff; margin: 15px 0; }}
        .btn {{ display: inline-block; padding: 10px 20px; background-color: #1890ff; color: white; text-decoration: none; border-radius: 4px; }}
        .footer {{ text-align: center; padding: 20px; color: #666; font-size: 12px; }}
    </style>
</head>
<body>
    <div class='container'>
        <div class='header'>
            <h1>Ticketing Support</h1>
        </div>
        <div class='content'>
            <h2>Ticket Status Update</h2>
            <p>Your support ticket has been updated.</p>

            <div class='status-change'>
                <p><strong>Ticket ID:</strong> #{workOrderId}</p>
                <p><strong>Title:</strong> {workOrder.Title}</p>
                <p><strong>Previous Status:</strong> {previousStatus}</p>
                <p><strong>New Status:</strong> {newStatus}</p>
            </div>

            <p>
                <a href='{ticketUrl}' class='btn'>View Ticket Details</a>
            </p>
        </div>
        <div class='footer'>
            <p>This is an automated message from Support Ticketing System.</p>
            <p>Please do not reply to this email.</p>
        </div>
    </div>
</body>
</html>";

            await SendEmailAsync(requesterEmail, subject, body, workOrderId, "StatusChange");

            _logger.LogInformation(
                "Status change notification sent for WorkOrder {WorkOrderId} to {Email}",
                workOrderId, requesterEmail);
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Failed to send status change notification for WorkOrder {WorkOrderId}", workOrderId);
            throw;
        }
    }

    public async Task SendEmailAsync(string to, string subject, string body, long? workOrderId = null, string emailType = "Notification")
    {
        var config = await GetSmtpConfigAsync();

        if (string.IsNullOrWhiteSpace(config.Host))
        {
            _logger.LogWarning("SMTP not configured, skipping email send");
            return;
        }

        // Save email to database first
        long emailId = 0;
        try
        {
            var emailMessage = new EmailMessage
            {
                WorkOrderId = workOrderId,
                ToEmail = to,
                FromEmail = config.FromEmail,
                Subject = subject,
                Body = body,
                EmailType = emailType,
                Status = "Pending"
            };
            emailId = await _emailRepository.SaveEmailMessageAsync(emailMessage);
            _logger.LogInformation("Email record saved to database with ID {EmailId}", emailId);
        }
        catch (Exception ex)
        {
            _logger.LogWarning(ex, "Failed to save email record to database, continuing with send");
        }

        try
        {
            var message = new MimeMessage();
            message.From.Add(new MailboxAddress(config.FromName ?? "Ticketing Support", config.FromEmail));
            message.To.Add(MailboxAddress.Parse(to));
            message.Subject = subject;

            var bodyBuilder = new BodyBuilder
            {
                HtmlBody = body
            };
            message.Body = bodyBuilder.ToMessageBody();

            using var client = new SmtpClient();

            var secureSocketOptions = config.EnableSsl
                ? SecureSocketOptions.StartTls
                : SecureSocketOptions.None;

            await client.ConnectAsync(config.Host, config.Port, secureSocketOptions);

            if (!string.IsNullOrWhiteSpace(config.User))
            {
                await client.AuthenticateAsync(config.User, config.Password);
            }

            await client.SendAsync(message);
            await client.DisconnectAsync(true);

            // Update email status to Sent
            if (emailId > 0)
            {
                await _emailRepository.UpdateEmailStatusAsync(emailId, "Sent");
            }

            _logger.LogInformation("Email sent successfully to {To}", to);
        }
        catch (Exception ex)
        {
            // Update email status to Failed
            if (emailId > 0)
            {
                await _emailRepository.UpdateEmailStatusAsync(emailId, "Failed", ex.Message);
            }

            _logger.LogError(ex, "Failed to send email to {To}", to);
            throw;
        }
    }

    public async Task SendEmailAsync(string to, string subject, string body)
    {
        await SendEmailAsync(to, subject, body, null, "Notification");
    }

    public async Task SendEmailWithAttachmentsAsync(string to, string? cc, string subject, string body, List<string>? attachmentPaths, long? workOrderId = null, string emailType = "ConversationReply")
    {
        var config = await GetSmtpConfigAsync();

        if (string.IsNullOrWhiteSpace(config.Host))
        {
            _logger.LogWarning("SMTP not configured, skipping email send");
            return;
        }

        // Save email to database first
        long emailId = 0;
        try
        {
            var emailMessage = new EmailMessage
            {
                WorkOrderId = workOrderId,
                ToEmail = to,
                FromEmail = config.FromEmail,
                Subject = subject,
                Body = body,
                EmailType = emailType,
                Status = "Pending"
            };
            emailId = await _emailRepository.SaveEmailMessageAsync(emailMessage);
            _logger.LogInformation("Email record saved to database with ID {EmailId}", emailId);
        }
        catch (Exception ex)
        {
            _logger.LogWarning(ex, "Failed to save email record to database, continuing with send");
        }

        try
        {
            var message = new MimeMessage();
            message.From.Add(new MailboxAddress(config.FromName ?? "Ticketing Support", config.FromEmail));
            message.To.Add(MailboxAddress.Parse(to));

            // Add CC recipients
            if (!string.IsNullOrWhiteSpace(cc))
            {
                foreach (var ccAddr in cc.Split(new[] { ',', ';' }, StringSplitOptions.RemoveEmptyEntries))
                {
                    var trimmed = ccAddr.Trim();
                    if (!string.IsNullOrWhiteSpace(trimmed))
                        message.Cc.Add(MailboxAddress.Parse(trimmed));
                }
            }

            message.Subject = subject;

            var bodyBuilder = new BodyBuilder
            {
                HtmlBody = body
            };

            // Add file attachments
            if (attachmentPaths != null)
            {
                foreach (var filePath in attachmentPaths)
                {
                    if (File.Exists(filePath))
                        bodyBuilder.Attachments.Add(filePath);
                }
            }

            message.Body = bodyBuilder.ToMessageBody();

            using var client = new SmtpClient();

            var secureSocketOptions = config.EnableSsl
                ? SecureSocketOptions.StartTls
                : SecureSocketOptions.None;

            await client.ConnectAsync(config.Host, config.Port, secureSocketOptions);

            if (!string.IsNullOrWhiteSpace(config.User))
            {
                await client.AuthenticateAsync(config.User, config.Password);
            }

            await client.SendAsync(message);
            await client.DisconnectAsync(true);

            if (emailId > 0)
            {
                await _emailRepository.UpdateEmailStatusAsync(emailId, "Sent");
            }

            _logger.LogInformation("Email with attachments sent successfully to {To}", to);
        }
        catch (Exception ex)
        {
            if (emailId > 0)
            {
                await _emailRepository.UpdateEmailStatusAsync(emailId, "Failed", ex.Message);
            }

            _logger.LogError(ex, "Failed to send email with attachments to {To}", to);
            throw;
        }
    }
}
