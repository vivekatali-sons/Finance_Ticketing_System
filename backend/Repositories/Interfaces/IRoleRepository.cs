using TicketingSystem.API.Models.DTOs;
using TicketingSystem.API.Models.Entities;

namespace TicketingSystem.API.Repositories.Interfaces;

public interface IRoleRepository
{
    Task<IEnumerable<RoleDefinition>> GetAllAsync();
    Task<IEnumerable<RoleSelectDTO>> GetActiveListAsync();
    Task<RoleDefinition?> GetByIdAsync(int roleId);
    Task<int> CreateAsync(CreateRoleRequest request);
    Task<bool> UpdateAsync(int roleId, UpdateRoleRequest request);
    Task<bool> DeleteAsync(int roleId);
    Task<IEnumerable<long>> GetBusinessUnitIdsAsync(int roleId);
    Task SaveBusinessUnitIdsAsync(int roleId, string? businessUnitIdsCsv);
    Task<IEnumerable<(int RoleId, long BusinessUnitId)>> GetAllBusinessUnitMapAsync();
}
