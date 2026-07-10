using TicketingSystem.API.Models.DTOs;

namespace TicketingSystem.API.Repositories.Interfaces;

public interface IWhitelistedDomainRepository
{
    Task<IEnumerable<WhitelistedDomainDTO>> ListAsync();
    Task<int> CreateAsync(string domain);
    Task DeleteAsync(int domainId);
    Task<bool> IsAllowedAsync(string domain);
}
