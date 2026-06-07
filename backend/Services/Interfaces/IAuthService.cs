using TicketingSystem.API.Models.DTOs;

namespace TicketingSystem.API.Services.Interfaces;

public interface IAuthService
{
    Task<LoginResponse?> LoginWithTokenAsync(string token);
    Task<LoginResponse?> DevLoginAsync(string username);
    Task<LoginResponse?> PasswordLoginAsync(string username, string password);
    Task<UserInfo?> GetCurrentUserAsync(int userId);
    string GenerateToken(int userId, string username, string role, List<string> permissions, string ticketScope);
}
