namespace TicketingSystem.API.Models.DTOs;

public class LoginRequest
{
    public string Username { get; set; } = string.Empty;
    public string Password { get; set; } = string.Empty;
}

public class LoginResponse
{
    public string Token { get; set; } = string.Empty;
    public string Username { get; set; } = string.Empty;
    public string FullName { get; set; } = string.Empty;
    public string Email { get; set; } = string.Empty;
    public string Role { get; set; } = string.Empty;
    public DateTime ExpiresAt { get; set; }
    public List<string> Permissions { get; set; } = new();
    public string TicketScope { get; set; } = "all";
}

public class UserInfo
{
    public int UserId { get; set; }
    public string Username { get; set; } = string.Empty;
    public string FullName { get; set; } = string.Empty;
    public string Email { get; set; } = string.Empty;
    public string Role { get; set; } = string.Empty;
    public List<string> Permissions { get; set; } = new();
    public string TicketScope { get; set; } = "all";
}

public class BulkAddUsersRequest
{
    public List<BulkAddUserRow> Users { get; set; } = new();
}

public class BulkAddUserRow
{
    public string Email { get; set; } = string.Empty;
    public string? FullName { get; set; }
    public int? RoleId { get; set; }
}

public class BulkAddUserResult
{
    public string Email { get; set; } = string.Empty;
    public string Status { get; set; } = string.Empty;
    public int? UserId { get; set; }
    public string? Reason { get; set; }
}

public class BulkAddUsersResponse
{
    public int Created { get; set; }
    public int Skipped { get; set; }
    public int Failed { get; set; }
    public List<BulkAddUserResult> Results { get; set; } = new();
}
