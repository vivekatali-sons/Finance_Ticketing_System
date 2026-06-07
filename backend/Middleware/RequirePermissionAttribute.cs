using System.Security.Claims;
using TicketingSystem.API.Repositories.Interfaces;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.Filters;

namespace TicketingSystem.API.Middleware;

[AttributeUsage(AttributeTargets.Method | AttributeTargets.Class, AllowMultiple = true)]
public class RequirePermissionAttribute : Attribute, IAsyncAuthorizationFilter
{
    private const string CacheKey = "__livePermissions";
    private readonly string _permission;

    public RequirePermissionAttribute(string permission)
    {
        _permission = permission;
    }

    public async Task OnAuthorizationAsync(AuthorizationFilterContext context)
    {
        var http = context.HttpContext;
        var user = http.User;
        if (!(user.Identity?.IsAuthenticated ?? false))
        {
            context.Result = new UnauthorizedResult();
            return;
        }

        // Admin role always has all permissions (live role read from JWT is fine —
        // role changes still require re-login, but permission edits take effect immediately)
        var roleClaim = user.FindFirst(ClaimTypes.Role)?.Value;
        if (roleClaim == "Admin") return;

        var userIdClaim = user.FindFirst(ClaimTypes.NameIdentifier)?.Value;
        if (!int.TryParse(userIdClaim, out var userId))
        {
            context.Result = new ForbidResult();
            return;
        }

        // Per-request cache: avoid hitting DB multiple times in the same request
        if (http.Items[CacheKey] is not HashSet<string> permissions)
        {
            var repo = http.RequestServices.GetRequiredService<IPermissionRepository>();
            var keys = await repo.GetPermissionKeysByUserIdAsync(userId);
            permissions = new HashSet<string>(keys, StringComparer.OrdinalIgnoreCase);
            http.Items[CacheKey] = permissions;
        }

        if (!permissions.Contains(_permission))
        {
            context.Result = new ForbidResult();
        }
    }
}
