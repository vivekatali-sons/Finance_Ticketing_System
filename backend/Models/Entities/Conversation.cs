namespace TicketingSystem.API.Models.Entities;

public class Conversation
{
    public long ConversationId { get; set; }
    public long? WorkOrderId { get; set; }
    public string? ConvTitle { get; set; }
    public string? ConvBody { get; set; }
    public string? ReceivedEmailId { get; set; }
    public string? SenderName { get; set; }
    public string? SenderEmail { get; set; }
    public string? ConvTo { get; set; }
    public string? ConvCc { get; set; }
    public DateTime? CreatedOn { get; set; }
    public string? AttachmentPath { get; set; }
    public bool? IsIncoming { get; set; }
}

public class ConversationListItem
{
    public long ConversationId { get; set; }
    public string? ConvTitle { get; set; }
    public DateTime? CreatedOn { get; set; }
    public string? ReceivedEmailId { get; set; }
    public string? SenderName { get; set; }
    public bool? IsIncoming { get; set; }
}
