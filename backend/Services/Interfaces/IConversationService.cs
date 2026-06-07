using TicketingSystem.API.Models.DTOs;

namespace TicketingSystem.API.Services.Interfaces;

public interface IConversationService
{
    Task<IEnumerable<ConversationListItemDTO>> GetByWorkOrderIdAsync(long workOrderId);
    Task<ConversationDetailDTO?> GetByIdAsync(long conversationId);
    Task<long> CreateReplyAsync(CreateConversationReplyRequest request, long userId, List<string>? attachmentFilePaths);
}
