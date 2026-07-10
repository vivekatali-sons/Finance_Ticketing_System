using TicketingSystem.API.Configuration;
using TicketingSystem.API.Models.Entities;
using TicketingSystem.API.Repositories.Interfaces;

namespace TicketingSystem.API.Repositories;

// SP-backed access to Finance_EmailTemplate. No inline SQL.
public class EmailTemplateRepository : BaseRepository, IEmailTemplateRepository
{
    public EmailTemplateRepository(DatabaseSettings dbSettings) : base(dbSettings) { }

    public async Task<EmailTemplate?> GetAsync(string templateKey)
        => await QueryFirstOrDefaultAsync<EmailTemplate>(
            "usp_FinanceEmailTemplate_Get", new { TemplateKey = templateKey });
}
