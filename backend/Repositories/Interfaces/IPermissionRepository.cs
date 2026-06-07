using TicketingSystem.API.Models.Entities;
using TicketingSystem.API.Models.DTOs;

namespace TicketingSystem.API.Repositories.Interfaces;

public interface IPermissionRepository
{
    Task<IEnumerable<Permission>> GetAllAsync();
    Task<IEnumerable<string>> GetPermissionKeysByRoleIdAsync(int roleId);
    Task<IEnumerable<int>> GetPermissionIdsByRoleIdAsync(int roleId);
    Task SaveRolePermissionsAsync(int roleId, List<int> permissionIds, string ticketScope);
    Task<IEnumerable<string>> GetPermissionKeysByUserIdAsync(int userId);
    Task<string> GetTicketScopeByUserIdAsync(int userId);
}
