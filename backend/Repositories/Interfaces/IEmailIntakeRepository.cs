using TicketingSystem.API.Models.DTOs;

namespace TicketingSystem.API.Repositories.Interfaces;

public interface IEmailIntakeRepository
{
    Task<EmailIntakeDTO> GetAsync();
    Task SaveSettingsAsync(string policy, string internalDomains);
    Task<int> AddRuleAsync(string ruleType, string pattern);
    Task DeleteRuleAsync(int id);
}
