using TicketingSystem.API.Models.DTOs;

namespace TicketingSystem.API.Repositories.Interfaces;

public interface IAttachmentRepository
{
    Task<IEnumerable<AttachmentDTO>> GetByWorkOrderIdAsync(long workOrderId);
    Task<IEnumerable<AttachmentDTO>> GetByConversationIdAsync(long workOrderId, long conversationId);
    Task SaveAttachmentAsync(long workOrderId, string originalName, string attachmentPath);
    Task SaveConversationAttachmentAsync(long conversationId, long workOrderId, string originalName, string attachmentPath);
    /// <summary>Configurable folders to search for attachment files (DB-driven, editable on the fly).</summary>
    Task<IEnumerable<string>> GetSearchRootsAsync();
    /// <summary>Fetch a poller inbound email attachment's base64 content by id (for the inbound:// download path).</summary>
    Task<InboundAttachmentContent?> GetInboundAsync(int id);
}
