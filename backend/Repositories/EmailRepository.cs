using TicketingSystem.API.Configuration;
using TicketingSystem.API.Models.Entities;
using TicketingSystem.API.Repositories.Interfaces;

namespace TicketingSystem.API.Repositories;

public class EmailRepository : BaseRepository, IEmailRepository
{
    public EmailRepository(DatabaseSettings dbSettings) : base(dbSettings) { }

    public async Task<EmailConfig?> GetEmailConfigAsync()
    {
        return await QueryFirstOrDefaultAsync<EmailConfig>(
            "usp_EmailConfig_Get",
            new { }
        );
    }

    public async Task<long> SaveEmailMessageAsync(EmailMessage message)
    {
        var result = await QueryFirstOrDefaultAsync<long>(
            "usp_EmailMessage_Insert",
            new
            {
                message.WorkOrderId,
                message.ToEmail,
                message.ToName,
                message.FromEmail,
                message.Subject,
                message.Body,
                message.EmailType,
                Status = message.Status ?? "Pending"
            }
        );
        return result;
    }

    public async Task UpdateEmailStatusAsync(long id, string status, string? errorMessage = null)
    {
        await ExecuteAsync(
            "usp_EmailMessage_UpdateStatus",
            new
            {
                Id = id,
                Status = status,
                ErrorMessage = errorMessage,
                SentOn = status == "Sent" ? DateTime.UtcNow : (DateTime?)null
            }
        );
    }

    public async Task<IEnumerable<EmailMessage>> GetPendingEmailsAsync(int maxCount = 50)
    {
        return await QueryAsync<EmailMessage>(
            "usp_EmailMessage_GetPending",
            new { MaxCount = maxCount }
        );
    }
}
