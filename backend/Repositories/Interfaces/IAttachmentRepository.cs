using TicketingSystem.API.Models.DTOs;

namespace TicketingSystem.API.Repositories.Interfaces;

public interface IAttachmentRepository
{
    Task<IEnumerable<AttachmentDTO>> GetByWorkOrderIdAsync(long workOrderId);
    Task<IEnumerable<AttachmentDTO>> GetByConversationIdAsync(long workOrderId, long conversationId);
    Task SaveAttachmentAsync(long workOrderId, string originalName, string attachmentPath);
    Task SaveConversationAttachmentAsync(long conversationId, long workOrderId, string originalName, string attachmentPath);
}
