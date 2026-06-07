using System.Data;
using Dapper;
using TicketingSystem.API.Configuration;
using TicketingSystem.API.Models.DTOs;
using TicketingSystem.API.Models.Entities;
using TicketingSystem.API.Repositories.Interfaces;

namespace TicketingSystem.API.Repositories;

public class RoleRepository : BaseRepository, IRoleRepository
{
    public RoleRepository(DatabaseSettings dbSettings) : base(dbSettings) { }

    public async Task<IEnumerable<RoleDefinition>> GetAllAsync()
    {
        return await QueryAsync<RoleDefinition>("usp_Role_List");
    }

    public async Task<IEnumerable<RoleSelectDTO>> GetActiveListAsync()
    {
        return await QueryAsync<RoleSelectDTO>("usp_Role_GetActiveList");
    }

    public async Task<RoleDefinition?> GetByIdAsync(int roleId)
    {
        return await QueryFirstOrDefaultAsync<RoleDefinition>(
            "usp_Role_GetById", new { RoleId = roleId });
    }

    public async Task<int> CreateAsync(CreateRoleRequest request)
    {
        using var connection = CreateConnection();
        var parameters = new DynamicParameters();
        parameters.Add("@RoleName", request.RoleName);
        parameters.Add("@Description", request.Description);
        parameters.Add("@TicketScope", request.TicketScope);
        parameters.Add("@NewRoleId", dbType: DbType.Int32, direction: ParameterDirection.Output);

        await connection.ExecuteAsync("usp_Role_Create", parameters,
            commandType: CommandType.StoredProcedure);

        return parameters.Get<int>("@NewRoleId");
    }

    public async Task<bool> UpdateAsync(int roleId, UpdateRoleRequest request)
    {
        var rowsAffected = await ExecuteAsync("usp_Role_Update", new
        {
            RoleId = roleId,
            request.RoleName,
            request.Description,
            request.IsActive,
            request.TicketScope
        });
        return rowsAffected > 0;
    }

    public async Task<bool> DeleteAsync(int roleId)
    {
        var rowsAffected = await ExecuteAsync("usp_Role_Delete", new { RoleId = roleId });
        return rowsAffected > 0;
    }
}
