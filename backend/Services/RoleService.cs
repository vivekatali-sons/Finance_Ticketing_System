using TicketingSystem.API.Middleware;
using TicketingSystem.API.Models.DTOs;
using TicketingSystem.API.Repositories.Interfaces;
using TicketingSystem.API.Services.Interfaces;

namespace TicketingSystem.API.Services;

public class RoleService : IRoleService
{
    private readonly IRoleRepository _roleRepository;
    private readonly IPermissionRepository _permissionRepository;

    public RoleService(IRoleRepository roleRepository, IPermissionRepository permissionRepository)
    {
        _roleRepository = roleRepository;
        _permissionRepository = permissionRepository;
    }

    public async Task<IEnumerable<RoleDTO>> GetAllAsync()
    {
        // Fetch roles + the full permission/BU maps in 3 round-trips total (was an
        // N+1: 3 SP calls per role => 75 sequential remote round-trips, ~4.5s).
        var roles = await _roleRepository.GetAllAsync();
        var permMap = (await _permissionRepository.GetRolePermissionMapAsync())
            .GroupBy(x => x.RoleId)
            .ToDictionary(g => g.Key, g => g.ToList());
        var buMap = (await _roleRepository.GetAllBusinessUnitMapAsync())
            .GroupBy(x => x.RoleId)
            .ToDictionary(g => g.Key, g => g.Select(x => x.BusinessUnitId).ToList());

        return roles.Select(r =>
        {
            var perms = permMap.TryGetValue(r.RoleId, out var p) ? p : new();
            return new RoleDTO
            {
                RoleId = r.RoleId,
                RoleName = r.RoleName,
                Description = r.Description,
                IsActive = r.IsActive,
                CreatedDate = r.CreatedDate,
                TicketScope = r.TicketScope,
                Permissions = perms.Select(x => x.PermissionKey).Distinct().ToList(),
                PermissionIds = perms.Select(x => x.PermissionId).Distinct().ToList(),
                BusinessUnitIds = buMap.TryGetValue(r.RoleId, out var b) ? b : new()
            };
        }).ToList();
    }

    public async Task<IEnumerable<RoleSelectDTO>> GetActiveListAsync()
    {
        return await _roleRepository.GetActiveListAsync();
    }

    public async Task<RoleDTO?> GetByIdAsync(int roleId)
    {
        var role = await _roleRepository.GetByIdAsync(roleId);
        if (role == null) return null;

        var permissions = (await _permissionRepository.GetPermissionKeysByRoleIdAsync(roleId)).ToList();
        var permissionIds = (await _permissionRepository.GetPermissionIdsByRoleIdAsync(roleId)).ToList();
        var businessUnitIds = (await _roleRepository.GetBusinessUnitIdsAsync(roleId)).ToList();

        return new RoleDTO
        {
            RoleId = role.RoleId,
            RoleName = role.RoleName,
            Description = role.Description,
            IsActive = role.IsActive,
            CreatedDate = role.CreatedDate,
            TicketScope = role.TicketScope,
            Permissions = permissions,
            PermissionIds = permissionIds,
            BusinessUnitIds = businessUnitIds
        };
    }

    public async Task<int> CreateAsync(CreateRoleRequest request)
    {
        if (string.IsNullOrWhiteSpace(request.RoleName))
            throw new ValidationException("Role name is required");

        var newRoleId = await _roleRepository.CreateAsync(request);

        // Save permissions for the new role
        if (request.PermissionIds.Count > 0)
        {
            await _permissionRepository.SaveRolePermissionsAsync(newRoleId, request.PermissionIds, request.TicketScope);
        }

        // Save Business-Unit scope (empty CSV => unrestricted / all BUs).
        await _roleRepository.SaveBusinessUnitIdsAsync(newRoleId, string.Join(",", request.BusinessUnitIds));

        return newRoleId;
    }

    public async Task<bool> UpdateAsync(int roleId, UpdateRoleRequest request)
    {
        if (string.IsNullOrWhiteSpace(request.RoleName))
            throw new ValidationException("Role name is required");

        var role = await _roleRepository.GetByIdAsync(roleId);
        if (role == null) throw new NotFoundException("Role not found");

        // Block permission changes for Admin role (RoleId = 1)
        if (roleId == 1)
        {
            // Allow name/description/active changes but ignore permission changes
            var result = await _roleRepository.UpdateAsync(roleId, request);
            return result;
        }

        var result2 = await _roleRepository.UpdateAsync(roleId, request);

        // Save permissions
        await _permissionRepository.SaveRolePermissionsAsync(roleId, request.PermissionIds, request.TicketScope);

        // Save Business-Unit scope (empty CSV => unrestricted / all BUs).
        await _roleRepository.SaveBusinessUnitIdsAsync(roleId, string.Join(",", request.BusinessUnitIds));

        return result2;
    }

    public async Task<bool> DeleteAsync(int roleId)
    {
        // Prevent deleting Admin role
        if (roleId == 1)
            throw new ValidationException("Cannot delete the Admin role");

        return await _roleRepository.DeleteAsync(roleId);
    }

    public async Task<IEnumerable<PermissionGroupDTO>> GetAllPermissionsAsync()
    {
        var permissions = await _permissionRepository.GetAllAsync();

        return permissions
            .GroupBy(p => p.Module)
            .OrderBy(g => g.Min(p => p.DisplayOrder))
            .Select(g => new PermissionGroupDTO
            {
                Module = g.Key,
                Permissions = g.OrderBy(p => p.DisplayOrder).Select(p => new PermissionDTO
                {
                    PermissionId = p.PermissionId,
                    PermissionKey = p.PermissionKey,
                    Module = p.Module,
                    DisplayName = p.DisplayName,
                    DisplayOrder = p.DisplayOrder
                }).ToList()
            });
    }
}
