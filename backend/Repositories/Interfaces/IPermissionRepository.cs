using TicketingSystem.API.Models.Entities;
using TicketingSystem.API.Models.DTOs;

namespace TicketingSystem.API.Repositories.Interfaces;

public interface IPermissionRepository
{
    Task<IEnumerable<Permission>> GetAllAsync();
    Task<IEnumerable<string>> GetPermissionKeysByRoleIdAsync(int roleId);
    Task<IEnumerable<int>> GetPermissionIdsByRoleIdAsync(int roleId);
    Task SaveRolePermissionsAsync(int roleId, List<int> permissionIds, string ticketScope);
    Task<IEnumerable<(int RoleId, int PermissionId, string PermissionKey)>> GetRolePermissionMapAsync();
    Task<IEnumerable<string>> GetPermissionKeysByUserIdAsync(int userId);
    // Per-user explicit permission blocks that override even the Admin bypass (config lockout).
    Task<IEnumerable<string>> GetBlockedPermissionKeysByUserIdAsync(int userId);
    Task<string> GetTicketScopeByUserIdAsync(int userId);
    // Business-Unit scope for a user's role. Returns the CSV of allowed BusinessUnitIds,
    // or null if the role is unrestricted (no RoleBusinessUnit rows => all BUs).
    Task<string?> GetBusinessUnitScopeByUserIdAsync(long userId);
}
