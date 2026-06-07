using TicketingSystem.API.Models.DTOs;

namespace TicketingSystem.API.Services.Interfaces;

public interface IRoleService
{
    Task<IEnumerable<RoleDTO>> GetAllAsync();
    Task<IEnumerable<RoleSelectDTO>> GetActiveListAsync();
    Task<RoleDTO?> GetByIdAsync(int roleId);
    Task<int> CreateAsync(CreateRoleRequest request);
    Task<bool> UpdateAsync(int roleId, UpdateRoleRequest request);
    Task<bool> DeleteAsync(int roleId);
    Task<IEnumerable<PermissionGroupDTO>> GetAllPermissionsAsync();
}
