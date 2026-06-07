namespace TicketingSystem.API.Models.DTOs;

public class ConversationListItemDTO
{
    public long ConversationId { get; set; }
    public string? ConvTitle { get; set; }
    public DateTime? CreatedOn { get; set; }
    public string? ReceivedEmailId { get; set; }
    public string? SenderName { get; set; }
    public bool? IsIncoming { get; set; }
}

public class ConversationDetailDTO
{
    public long ConversationId { get; set; }
    public long? WorkOrderId { get; set; }
    public string? ConvTitle { get; set; }
    public string? ConvBody { get; set; }
    public string? ReceivedEmailId { get; set; }
    public string? SenderName { get; set; }
    public string? SenderEmail { get; set; }
    public DateTime? CreatedOn { get; set; }
    public string? AttachmentPath { get; set; }
    public bool? IsIncoming { get; set; }
}

public class CreateConversationReplyRequest
{
    public long WorkOrderId { get; set; }
    public string To { get; set; } = string.Empty;
    public string? Cc { get; set; }
    public string Subject { get; set; } = string.Empty;
    public string Body { get; set; } = string.Empty;
}
