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
    /// <summary>Active upload file extensions (DB-driven allow-list, add/block on the fly via usp_Finance_AttachmentType_Set).</summary>
    Task<IEnumerable<string>> GetActiveAttachmentExtensionsAsync();
    /// <summary>Fetch a poller inbound email attachment's base64 content by id (for the inbound:// download path).</summary>
    Task<InboundAttachmentContent?> GetInboundAsync(int id);
}
