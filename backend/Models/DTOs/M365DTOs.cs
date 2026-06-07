namespace TicketingSystem.API.Models.DTOs;

public class TokenLoginRequest
{
    public string Token { get; set; } = string.Empty;
}

public class TokenRedirectResult
{
    public int Slno { get; set; }
    public string TokenId { get; set; } = string.Empty;
    public string UserId { get; set; } = string.Empty;
    public string UserEmpId { get; set; } = string.Empty;
    public string Username { get; set; } = string.Empty;
    public string RedirectUrl { get; set; } = string.Empty;
    public bool IsExpired { get; set; }
    public DateTime CreateTime { get; set; }
}
