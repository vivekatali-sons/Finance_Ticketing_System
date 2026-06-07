using TicketingSystem.API.Models.DTOs;

namespace TicketingSystem.API.Repositories.Interfaces;

public interface IAuthRepository
{
    Task<TokenRedirectResult?> ValidateTokenAsync(string tokenId);
}
