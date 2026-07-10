namespace TicketingSystem.API.Models.Entities;

public class User
{
    public int UserId { get; set; }
    public string Username { get; set; } = string.Empty;
    public string PasswordHash { get; set; } = string.Empty;
    public string? Email { get; set; }
    public string? FullName { get; set; }
    public string Role { get; set; } = "User";
    public int? RoleId { get; set; }
    public bool IsActive { get; set; } = true;
    public DateTime? CreatedDate { get; set; }
    // Line manager (self-reference) — notified on SLA escalation.
    public int? LineManagerUserId { get; set; }
    public string? LineManagerName { get; set; }
}
