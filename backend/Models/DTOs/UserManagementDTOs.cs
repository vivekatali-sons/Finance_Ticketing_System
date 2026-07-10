namespace TicketingSystem.API.Models.DTOs;

// --- User Management DTOs ---

public class UserListRequest
{
    public int Page { get; set; } = 1;
    public int PageSize { get; set; } = 20;
    public string? SearchTerm { get; set; }
    public string? Role { get; set; }
    public bool? IsActive { get; set; }
    public string? SortBy { get; set; } = "CreatedDate";
    public string? SortDirection { get; set; } = "DESC";
    // Set by the controller from the JWT role claim (NOT trusted from the client):
    // Admins are ghost users, so non-admin viewers never see Admin rows.
    public bool ViewerIsAdmin { get; set; } = true;
}

public class UserListResponse
{
    public List<UserListItemDTO> Items { get; set; } = new();
    public int TotalCount { get; set; }
    public int Page { get; set; }
    public int PageSize { get; set; }
    public int TotalPages => (int)Math.Ceiling((double)TotalCount / PageSize);
}

public class UserListItemDTO
{
    public int UserId { get; set; }
    public string Username { get; set; } = string.Empty;
    public string? Email { get; set; }
    public string? FullName { get; set; }
    public string Role { get; set; } = string.Empty;
    public int? RoleId { get; set; }
    public bool IsActive { get; set; }
    public DateTime? CreatedDate { get; set; }
    public int? LineManagerUserId { get; set; }
    public string? LineManagerName { get; set; }
}

public class CreateUserRequest
{
    public string Username { get; set; } = string.Empty;
    public string Password { get; set; } = string.Empty;
    public string? Email { get; set; }
    public string? FullName { get; set; }
    public int RoleId { get; set; }
    public int? LineManagerUserId { get; set; }
}

public class UpdateUserRequest
{
    public string? Email { get; set; }
    public string? FullName { get; set; }
    public int RoleId { get; set; }
    public bool IsActive { get; set; } = true;
    public int? LineManagerUserId { get; set; }
}

public class ResetPasswordRequest
{
    public string NewPassword { get; set; } = string.Empty;
}

public class ToggleUserActiveRequest
{
    public bool IsActive { get; set; }
}

// --- Role Management DTOs ---

public class RoleDTO
{
    public int RoleId { get; set; }
    public string RoleName { get; set; } = string.Empty;
    public string? Description { get; set; }
    public bool IsActive { get; set; }
    public DateTime? CreatedDate { get; set; }
    public string TicketScope { get; set; } = "all";
    public List<string> Permissions { get; set; } = new();
    public List<int> PermissionIds { get; set; } = new();
    // Business-Unit scope. Empty => unrestricted (all BUs). Non-empty => restricted to these BUs.
    public List<long> BusinessUnitIds { get; set; } = new();
}

public class RoleSelectDTO
{
    public int RoleId { get; set; }
    public string RoleName { get; set; } = string.Empty;
}

public class CreateRoleRequest
{
    public string RoleName { get; set; } = string.Empty;
    public string? Description { get; set; }
    public string TicketScope { get; set; } = "all";
    public List<int> PermissionIds { get; set; } = new();
    // Empty => unrestricted (all BUs). Non-empty => restricted to these BUs.
    public List<long> BusinessUnitIds { get; set; } = new();
}

public class UpdateRoleRequest
{
    public string RoleName { get; set; } = string.Empty;
    public string? Description { get; set; }
    public bool IsActive { get; set; } = true;
    public string TicketScope { get; set; } = "all";
    public List<int> PermissionIds { get; set; } = new();
    // Empty => unrestricted (all BUs). Non-empty => restricted to these BUs.
    public List<long> BusinessUnitIds { get; set; } = new();
}

// --- Permission DTOs ---

public class PermissionDTO
{
    public int PermissionId { get; set; }
    public string PermissionKey { get; set; } = string.Empty;
    public string Module { get; set; } = string.Empty;
    public string DisplayName { get; set; } = string.Empty;
    public int DisplayOrder { get; set; }
}

public class PermissionGroupDTO
{
    public string Module { get; set; } = string.Empty;
    public List<PermissionDTO> Permissions { get; set; } = new();
}
