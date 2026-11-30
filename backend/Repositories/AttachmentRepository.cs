using System.Data;
using Dapper;
using TicketingSystem.API.Configuration;
using TicketingSystem.API.Models.DTOs;
using TicketingSystem.API.Repositories.Interfaces;

namespace TicketingSystem.API.Repositories;

public class AttachmentRepository : BaseRepository, IAttachmentRepository
{
    public AttachmentRepository(DatabaseSettings dbSettings) : base(dbSettings) { }

    public async Task<IEnumerable<AttachmentDTO>> GetByWorkOrderIdAsync(long workOrderId)
    {
        using var connection = CreateConnection();
        return await connection.QueryAsync<AttachmentDTO>(
            "Sp_get_attchment_list",
            new { WOID = workOrderId, Con_ID = 0 },
            commandType: CommandType.StoredProcedure
        );
    }

    public async Task<IEnumerable<AttachmentDTO>> GetByConversationIdAsync(long workOrderId, long conversationId)
    {
        using var connection = CreateConnection();
        return await connection.QueryAsync<AttachmentDTO>(
            "Sp_get_attchment_list",
            new { WOID = workOrderId, Con_ID = conversationId },
            commandType: CommandType.StoredProcedure
        );
    }

    public async Task SaveAttachmentAsync(long workOrderId, string originalName, string attachmentPath)
    {
        using var connection = CreateConnection();
        await connection.ExecuteAsync(
            "usp_Attachment_Insert",
            new { WOID = workOrderId, Original_Name = originalName, Attachment_Path = attachmentPath },
            commandType: CommandType.StoredProcedure
        );
    }

    public async Task SaveConversationAttachmentAsync(long conversationId, long workOrderId, string originalName, string attachmentPath)
    {
        using var connection = CreateConnection();
        await connection.ExecuteAsync(
            "usp_ConversationAttachment_Insert",
            new { ConversationId = conversationId, WoId = workOrderId, AttachmentPath = attachmentPath, OriginalPath = originalName },
            commandType: CommandType.StoredProcedure
        );
    }

    public async Task<IEnumerable<string>> GetSearchRootsAsync()
    {
        using var connection = CreateConnection();
        return await connection.QueryAsync<string>(
            "usp_FinanceAttachment_GetRoots",
            commandType: CommandType.StoredProcedure
        );
    }

    public async Task<IEnumerable<string>> GetActiveAttachmentExtensionsAsync()
    {
        using var connection = CreateConnection();
        return await connection.QueryAsync<string>(
            "usp_Finance_AttachmentType_List",
            commandType: CommandType.StoredProcedure
        );
    }

    public async Task<InboundAttachmentContent?> GetInboundAsync(int id)
    {
        using var connection = CreateConnection();
        return await connection.QueryFirstOrDefaultAsync<InboundAttachmentContent>(
            "usp_FinanceEmailInboundAttachment_Get",
            new { id },
            commandType: CommandType.StoredProcedure
        );
    }
}
