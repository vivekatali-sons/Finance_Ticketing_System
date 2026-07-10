using System.Data;
using Dapper;
using TicketingSystem.API.Configuration;
using TicketingSystem.API.Models.DTOs;
using TicketingSystem.API.Models.Entities;
using TicketingSystem.API.Repositories.Interfaces;

namespace TicketingSystem.API.Repositories;

public class UserRepository : BaseRepository, IUserRepository
{
    public UserRepository(DatabaseSettings dbSettings) : base(dbSettings) { }

    public async Task<User?> GetByUsernameAsync(string username)
    {
        return await QueryFirstOrDefaultAsync<User>(
            "usp_User_GetByUsername",
            new { Username = username }
        );
    }

    public async Task<User?> GetByIdAsync(int userId)
    {
        return await QueryFirstOrDefaultAsync<User>(
            "usp_User_GetById",
            new { UserId = userId }
        );
    }

    public async Task<bool> ValidateCredentialsAsync(string username, string passwordHash)
    {
        var result = await QueryFirstOrDefaultAsync<int>(
            "usp_User_ValidateLogin",
            new { Username = username, PasswordHash = passwordHash }
        );
        return result > 0;
    }

    public async Task<(IEnumerable<UserListItemDTO> Items, int TotalCount)> GetListAsync(UserListRequest request)
    {
        using var connection = CreateConnection();
        var parameters = new DynamicParameters();
        parameters.Add("@Page", request.Page);
        parameters.Add("@PageSize", request.PageSize);
        parameters.Add("@SearchTerm", request.SearchTerm);
        parameters.Add("@Role", request.Role);
        parameters.Add("@IsActive", request.IsActive);
        parameters.Add("@SortBy", request.SortBy);
        parameters.Add("@SortDirection", request.SortDirection);
        parameters.Add("@ViewerIsAdmin", request.ViewerIsAdmin);
        parameters.Add("@TotalCount", dbType: DbType.Int32, direction: ParameterDirection.Output);

        var items = await connection.QueryAsync<UserListItemDTO>(
            "usp_User_List", parameters, commandType: CommandType.StoredProcedure);

        var totalCount = parameters.Get<int>("@TotalCount");
        return (items, totalCount);
    }

    public async Task<int> CreateAsync(string username, string passwordHash, string? email, string? fullName, int roleId, int? lineManagerUserId = null)
    {
        using var connection = CreateConnection();
        var parameters = new DynamicParameters();
        parameters.Add("@Username", username);
        parameters.Add("@PasswordHash", passwordHash);
        parameters.Add("@Email", email);
        parameters.Add("@FullName", fullName);
        parameters.Add("@RoleId", roleId);
        parameters.Add("@LineManagerUserId", lineManagerUserId);
        parameters.Add("@NewUserId", dbType: DbType.Int32, direction: ParameterDirection.Output);

        await connection.ExecuteAsync("usp_User_Create", parameters,
            commandType: CommandType.StoredProcedure);

        return parameters.Get<int>("@NewUserId");
    }

    public async Task<bool> UpdateAsync(int userId, UpdateUserRequest request)
    {
        var rowsAffected = await ExecuteAsync("usp_User_Update", new
        {
            UserId = userId,
            request.Email,
            request.FullName,
            request.RoleId,
            request.IsActive,
            request.LineManagerUserId
        });
        return rowsAffected > 0;
    }

    public async Task<bool> ResetPasswordAsync(int userId, string newPasswordHash)
    {
        var rowsAffected = await ExecuteAsync("usp_User_ResetPassword", new
        {
            UserId = userId,
            NewPasswordHash = newPasswordHash
        });
        return rowsAffected > 0;
    }

    public async Task<bool> ToggleActiveAsync(int userId, bool isActive)
    {
        var rowsAffected = await ExecuteAsync("usp_User_ToggleActive", new
        {
            UserId = userId,
            IsActive = isActive
        });
        return rowsAffected > 0;
    }
}
