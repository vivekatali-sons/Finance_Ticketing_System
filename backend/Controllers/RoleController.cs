using TicketingSystem.API.Middleware;
using TicketingSystem.API.Models.DTOs;
using TicketingSystem.API.Services.Interfaces;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace TicketingSystem.API.Controllers;

[ApiController]
[Route("api/roles")]
[Authorize]
public class RoleController : ControllerBase
{
    private readonly IRoleService _roleService;

    public RoleController(IRoleService roleService)
    {
        _roleService = roleService;
    }

    [HttpGet]
    [RequirePermission("roles.view")]
    public async Task<ActionResult<ApiResponse<IEnumerable<RoleDTO>>>> GetAll()
    {
        var result = await _roleService.GetAllAsync();
        return Ok(ApiResponse<IEnumerable<RoleDTO>>.Ok(result));
    }

    [HttpGet("active")]
    [RequirePermission("roles.view")]
    public async Task<ActionResult<ApiResponse<IEnumerable<RoleSelectDTO>>>> GetActiveList()
    {
        var result = await _roleService.GetActiveListAsync();
        return Ok(ApiResponse<IEnumerable<RoleSelectDTO>>.Ok(result));
    }

    [HttpGet("permissions")]
    [RequirePermission("roles.manage")]
    public async Task<ActionResult<ApiResponse<IEnumerable<PermissionGroupDTO>>>> GetAllPermissions()
    {
        var result = await _roleService.GetAllPermissionsAsync();
        return Ok(ApiResponse<IEnumerable<PermissionGroupDTO>>.Ok(result));
    }

    [HttpGet("{id}")]
    [RequirePermission("roles.view")]
    public async Task<ActionResult<ApiResponse<RoleDTO>>> GetById(int id)
    {
        var result = await _roleService.GetByIdAsync(id);
        if (result == null)
            return NotFound(ApiResponse<RoleDTO>.Fail("Role not found"));
        return Ok(ApiResponse<RoleDTO>.Ok(result));
    }

    [HttpPost]
    [RequirePermission("roles.manage")]
    public async Task<ActionResult<ApiResponse<int>>> Create([FromBody] CreateRoleRequest request)
    {
        var roleId = await _roleService.CreateAsync(request);
        return Ok(ApiResponse<int>.Ok(roleId, "Role created successfully"));
    }

    [HttpPost("{id}")]
    [RequirePermission("roles.manage")]
    public async Task<ActionResult<ApiResponse<bool>>> Update(int id, [FromBody] UpdateRoleRequest request)
    {
        var result = await _roleService.UpdateAsync(id, request);
        return Ok(ApiResponse<bool>.Ok(result, "Role updated successfully"));
    }

    // POST (not DELETE): IIS blocks DELETE/PUT/PATCH in this deployment.
    [HttpPost("{id}/delete")]
    [RequirePermission("roles.manage")]
    public async Task<ActionResult<ApiResponse<bool>>> Delete(int id)
    {
        var result = await _roleService.DeleteAsync(id);
        return Ok(ApiResponse<bool>.Ok(result, "Role deleted successfully"));
    }
}
