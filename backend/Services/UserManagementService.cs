using TicketingSystem.API.Middleware;
using TicketingSystem.API.Models.DTOs;
using TicketingSystem.API.Repositories.Interfaces;
using TicketingSystem.API.Services.Interfaces;

namespace TicketingSystem.API.Services;

public class UserManagementService : IUserManagementService
{
    private readonly IUserRepository _userRepository;

    public UserManagementService(IUserRepository userRepository)
    {
        _userRepository = userRepository;
    }

    private static void ValidatePassword(string password)
    {
        if (string.IsNullOrWhiteSpace(password))
            throw new ValidationException("Password is required");
        if (password.Length < 8)
            throw new ValidationException("Password must be at least 8 characters");
        if (!password.Any(char.IsUpper))
            throw new ValidationException("Password must contain at least one uppercase letter");
        if (!password.Any(char.IsLower))
            throw new ValidationException("Password must contain at least one lowercase letter");
        if (!password.Any(char.IsDigit))
            throw new ValidationException("Password must contain at least one number");
        if (!password.Any(c => !char.IsLetterOrDigit(c)))
            throw new ValidationException("Password must contain at least one special character");
    }

    public async Task<UserListResponse> GetListAsync(UserListRequest request)
    {
        var (items, totalCount) = await _userRepository.GetListAsync(request);
        return new UserListResponse
        {
            Items = items.ToList(),
            TotalCount = totalCount,
            Page = request.Page,
            PageSize = request.PageSize
        };
    }

    public async Task<UserListItemDTO?> GetByIdAsync(int userId)
    {
        var user = await _userRepository.GetByIdAsync(userId);
        if (user == null) return null;

        return new UserListItemDTO
        {
            UserId = user.UserId,
            Username = user.Username,
            Email = user.Email,
            FullName = user.FullName,
            Role = user.Role,
            RoleId = user.RoleId,
            IsActive = user.IsActive,
            CreatedDate = user.CreatedDate
        };
    }

    public async Task<int> CreateAsync(CreateUserRequest request)
    {
        if (string.IsNullOrWhiteSpace(request.Username))
            throw new ValidationException("Username is required");
        ValidatePassword(request.Password);

        var existing = await _userRepository.GetByUsernameAsync(request.Username);
        if (existing != null)
            throw new ValidationException("A user with this username already exists");

        var passwordHash = BCrypt.Net.BCrypt.HashPassword(request.Password);

        return await _userRepository.CreateAsync(
            request.Username, passwordHash, request.Email, request.FullName, request.RoleId, request.LineManagerUserId);
    }

    public async Task<bool> UpdateAsync(int userId, UpdateUserRequest request)
    {
        var user = await _userRepository.GetByIdAsync(userId);
        if (user == null) throw new NotFoundException("User not found");

        return await _userRepository.UpdateAsync(userId, request);
    }

    public async Task<bool> ToggleActiveAsync(int userId, ToggleUserActiveRequest request)
    {
        return await _userRepository.ToggleActiveAsync(userId, request.IsActive);
    }
}
