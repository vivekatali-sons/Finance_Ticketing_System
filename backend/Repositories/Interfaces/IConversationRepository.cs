using TicketingSystem.API.Models.Entities;

namespace TicketingSystem.API.Repositories.Interfaces;

public interface IConversationRepository
{
    Task<IEnumerable<ConversationListItem>> GetByWorkOrderIdAsync(long workOrderId);
    Task<Conversation?> GetByIdAsync(long conversationId);
    Task<long> CreateAsync(long workOrderId, string to, string? cc, string title, string body, long createdBy);
}
