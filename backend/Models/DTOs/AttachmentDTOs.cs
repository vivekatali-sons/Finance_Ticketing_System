namespace TicketingSystem.API.Models.DTOs;

public class AttachmentDTO
{
    public string AttachmentName { get; set; } = string.Empty;
    public string AttachmentPath { get; set; } = string.Empty;
    public string AttachmentSize { get; set; } = string.Empty;
}

// Poller inbound email attachment stored as base64 in Finance_EmailInboundAttachment.
public class InboundAttachmentContent
{
    public string OriginalName { get; set; } = string.Empty;
    public string MimeType { get; set; } = "application/octet-stream";
    public string ContentBase64 { get; set; } = string.Empty;
}
