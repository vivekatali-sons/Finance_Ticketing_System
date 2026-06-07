using TicketingSystem.API.Models.DTOs;

namespace TicketingSystem.API.Services.Interfaces;

public interface IUserManagementService
{
    Task<UserListResponse> GetListAsync(UserListRequest request);
    Task<UserListItemDTO?> GetByIdAsync(int userId);
    Task<int> CreateAsync(CreateUserRequest request);
    Task<bool> UpdateAsync(int userId, UpdateUserRequest request);
    Task<bool> ToggleActiveAsync(int userId, ToggleUserActiveRequest request);
}
