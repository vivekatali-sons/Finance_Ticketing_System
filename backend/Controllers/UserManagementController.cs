using TicketingSystem.API.Middleware;
using TicketingSystem.API.Models.DTOs;
using TicketingSystem.API.Services.Interfaces;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace TicketingSystem.API.Controllers;

[ApiController]
[Route("api/users")]
[Authorize]
public class UserManagementController : ControllerBase
{
    private readonly IUserManagementService _userManagementService;

    public UserManagementController(IUserManagementService userManagementService)
    {
        _userManagementService = userManagementService;
    }

    [HttpGet]
    [RequirePermission("users.view")]
    public async Task<ActionResult<ApiResponse<UserListResponse>>> GetList([FromQuery] UserListRequest request)
    {
        // Admins are ghost users: only an Admin viewer may see Admin rows. Derive from the
        // JWT role claim and override whatever the client sent so it can't be spoofed.
        request.ViewerIsAdmin = string.Equals(
            User.FindFirst(System.Security.Claims.ClaimTypes.Role)?.Value, "Admin",
            StringComparison.OrdinalIgnoreCase);
        var result = await _userManagementService.GetListAsync(request);
        return Ok(ApiResponse<UserListResponse>.Ok(result));
    }

    [HttpGet("{id}")]
    [RequirePermission("users.view")]
    public async Task<ActionResult<ApiResponse<UserListItemDTO>>> GetById(int id)
    {
        var result = await _userManagementService.GetByIdAsync(id);
        if (result == null)
            return NotFound(ApiResponse<UserListItemDTO>.Fail("User not found"));
        return Ok(ApiResponse<UserListItemDTO>.Ok(result));
    }

    [HttpPost]
    [RequirePermission("users.manage")]
    public async Task<ActionResult<ApiResponse<int>>> Create([FromBody] CreateUserRequest request)
    {
        var userId = await _userManagementService.CreateAsync(request);
        return Ok(ApiResponse<int>.Ok(userId, "User created successfully"));
    }

    [HttpPost("{id}")]
    [RequirePermission("users.manage")]
    public async Task<ActionResult<ApiResponse<bool>>> Update(int id, [FromBody] UpdateUserRequest request)
    {
        var result = await _userManagementService.UpdateAsync(id, request);
        return Ok(ApiResponse<bool>.Ok(result, "User updated successfully"));
    }

    // POST (not PATCH) so prod IIS doesn't 405 us — WebDAV blocks PATCH/PUT.
    [HttpPost("{id}/active")]
    [RequirePermission("users.manage")]
    public async Task<ActionResult<ApiResponse<bool>>> ToggleActive(int id, [FromBody] ToggleUserActiveRequest request)
    {
        var result = await _userManagementService.ToggleActiveAsync(id, request);
        return Ok(ApiResponse<bool>.Ok(result));
    }
}
