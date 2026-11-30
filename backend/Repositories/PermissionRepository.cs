using System.Data;
using Dapper;
using TicketingSystem.API.Configuration;
using TicketingSystem.API.Models.Entities;
using TicketingSystem.API.Repositories.Interfaces;

namespace TicketingSystem.API.Repositories;

public class PermissionRepository : BaseRepository, IPermissionRepository
{
    public PermissionRepository(DatabaseSettings dbSettings) : base(dbSettings) { }

    public async Task<IEnumerable<Permission>> GetAllAsync()
    {
        return await QueryAsync<Permission>("usp_Permission_GetAll");
    }

    public async Task<IEnumerable<string>> GetPermissionKeysByRoleIdAsync(int roleId)
    {
        using var connection = CreateConnection();
        var results = await connection.QueryAsync<dynamic>(
            "usp_RolePermission_GetByRoleId",
            new { RoleId = roleId },
            commandType: CommandType.StoredProcedure
        );
        return results.Select(r => (string)r.PermissionKey);
    }

    public async Task<IEnumerable<int>> GetPermissionIdsByRoleIdAsync(int roleId)
    {
        using var connection = CreateConnection();
        var results = await connection.QueryAsync<dynamic>(
            "usp_RolePermission_GetByRoleId",
            new { RoleId = roleId },
            commandType: CommandType.StoredProcedure
        );
        return results.Select(r => (int)r.PermissionId);
    }

    private static readonly HashSet<string> AllowedTicketScopes = new(StringComparer.OrdinalIgnoreCase)
    {
        "all", "own", "assigned"
    };

    public async Task SaveRolePermissionsAsync(int roleId, List<int> permissionIds, string ticketScope)
    {
        // Validate ticketScope against allowed values
        if (!AllowedTicketScopes.Contains(ticketScope))
            ticketScope = "all";

        var permissionIdsStr = string.Join(",", permissionIds);
        await ExecuteAsync("usp_RolePermission_Save", new
        {
            RoleId = roleId,
            PermissionIds = permissionIdsStr,
            TicketScope = ticketScope
        });
    }

    // All roles' permissions in one round-trip (for the roles list; avoids N+1).
    public async Task<IEnumerable<(int RoleId, int PermissionId, string PermissionKey)>> GetRolePermissionMapAsync()
    {
        using var connection = CreateConnection();
        var rows = await connection.QueryAsync<dynamic>(
            "usp_RolePermission_GetAllMap",
            commandType: CommandType.StoredProcedure
        );
        return rows.Select(r => ((int)r.RoleId, (int)r.PermissionId, (string)r.PermissionKey)).ToList();
    }

    public async Task<IEnumerable<string>> GetPermissionKeysByUserIdAsync(int userId)
    {
        using var connection = CreateConnection();
        using var multi = await connection.QueryMultipleAsync(
            "usp_User_GetPermissions",
            new { UserId = userId },
            commandType: CommandType.StoredProcedure
        );
        var permissions = await multi.ReadAsync<string>();
        return permissions;
    }

    public async Task<IEnumerable<string>> GetBlockedPermissionKeysByUserIdAsync(int userId)
    {
        using var connection = CreateConnection();
        return await connection.QueryAsync<string>(
            "usp_User_GetBlockedPermissions",
            new { UserId = userId },
            commandType: CommandType.StoredProcedure);
    }

    public async Task<string> GetTicketScopeByUserIdAsync(int userId)
    {
        using var connection = CreateConnection();
        using var multi = await connection.QueryMultipleAsync(
            "usp_User_GetPermissions",
            new { UserId = userId },
            commandType: CommandType.StoredProcedure
        );
        // Skip first result set (permissions)
        await multi.ReadAsync<string>();
        // Read second result set (ticket scope)
        var ticketScope = await multi.ReadFirstOrDefaultAsync<string>();
        return ticketScope ?? "all";
    }

    public async Task<string?> GetBusinessUnitScopeByUserIdAsync(long userId)
    {
        using var connection = CreateConnection();
        var buIds = await connection.QueryAsync<long>(
            "usp_RoleBusinessUnit_GetByUserId",
            new { UserId = userId },
            commandType: CommandType.StoredProcedure
        );
        var list = buIds.ToList();
        // No rows => role is unrestricted (all BUs). Return null so callers skip filtering.
        return list.Count == 0 ? null : string.Join(",", list);
    }
}
