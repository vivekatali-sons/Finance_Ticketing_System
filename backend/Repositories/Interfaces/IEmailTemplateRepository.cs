using TicketingSystem.API.Models.Entities;

namespace TicketingSystem.API.Repositories.Interfaces;

public interface IEmailTemplateRepository
{
    /// <summary>Active template for a category key, or null if none/inactive.</summary>
    Task<EmailTemplate?> GetAsync(string templateKey);
}
