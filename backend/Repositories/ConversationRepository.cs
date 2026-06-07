using TicketingSystem.API.Configuration;
using TicketingSystem.API.Models.Entities;
using TicketingSystem.API.Repositories.Interfaces;

namespace TicketingSystem.API.Repositories;

public class ConversationRepository : BaseRepository, IConversationRepository
{
    public ConversationRepository(DatabaseSettings dbSettings) : base(dbSettings) { }

    public async Task<IEnumerable<ConversationListItem>> GetByWorkOrderIdAsync(long workOrderId)
    {
        return await QueryAsync<ConversationListItem>(
            "usp_Conversation_ListByWorkOrderId",
            new { WorkOrderId = workOrderId }
        );
    }

    public async Task<Conversation?> GetByIdAsync(long conversationId)
    {
        return await QueryFirstOrDefaultAsync<Conversation>(
            "usp_Conversation_GetById",
            new { ConversationId = conversationId }
        );
    }

    public async Task<long> CreateAsync(long workOrderId, string to, string? cc, string title, string body, long createdBy)
    {
        return await ExecuteScalarAsync<long>(
            "usp_Conversation_Create",
            new
            {
                WOID = workOrderId,
                ConvTo = to,
                ConvCC = cc,
                ConvTitle = title,
                Description = body,
                CreatedBy = createdBy
            }
        );
    }
}
