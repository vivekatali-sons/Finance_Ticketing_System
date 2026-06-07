namespace TicketingSystem.API.Models.Entities;

/// <summary>
/// Represents SMTP configuration from SD_controlfile table
/// </summary>
public class EmailConfig
{
    public string? SmtpHost { get; set; }
    public int SmtpPort { get; set; }
    public string? SmtpUser { get; set; }
    public string? SmtpPassword { get; set; }
    public string? FromEmail { get; set; }
    public string? FromName { get; set; }
    public bool EnableSsl { get; set; }
}

/// <summary>
/// Represents an email message record in SD_email_message table
/// </summary>
public class EmailMessage
{
    public long Id { get; set; }
    public long? WorkOrderId { get; set; }
    public string? ToEmail { get; set; }
    public string? ToName { get; set; }
    public string? FromEmail { get; set; }
    public string? Subject { get; set; }
    public string? Body { get; set; }
    public string? EmailType { get; set; }
    public string? Status { get; set; }
    public DateTime? CreatedOn { get; set; }
    public DateTime? SentOn { get; set; }
    public string? ErrorMessage { get; set; }
    public int RetryCount { get; set; }
}
