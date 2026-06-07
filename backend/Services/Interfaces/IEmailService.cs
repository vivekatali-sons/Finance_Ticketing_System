namespace TicketingSystem.API.Services.Interfaces;

public interface IEmailService
{
    Task SendStatusChangeNotificationAsync(long workOrderId, string previousStatus, string newStatus);
    Task SendEmailAsync(string to, string subject, string body);
    Task SendEmailAsync(string to, string subject, string body, long? workOrderId, string emailType);
    Task SendEmailWithAttachmentsAsync(string to, string? cc, string subject, string body, List<string>? attachmentPaths, long? workOrderId, string emailType);
}
