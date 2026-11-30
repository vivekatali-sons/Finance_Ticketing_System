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

        var roleClaim = user.FindFirst(ClaimTypes.Role)?.Value;
        var userIdClaim = user.FindFirst(ClaimTypes.NameIdentifier)?.Value;
        int.TryParse(userIdClaim, out var userId);

        // Per-user config lockout: an explicit block overrides EVEN the Admin bypass, so a named
        // user can be barred from a specific write permission (e.g. sla.manage, users.manage)
        // without losing the rest of their admin rights. Checked before the Admin bypass below.
        if (userId > 0)
        {
            const string BlockCacheKey = "__blockedPermissions";
            if (http.Items[BlockCacheKey] is not HashSet<string> blocked)
            {
                var repo0 = http.RequestServices.GetRequiredService<IPermissionRepository>();
                var blockedKeys = await repo0.GetBlockedPermissionKeysByUserIdAsync(userId);
                blocked = new HashSet<string>(blockedKeys, StringComparer.OrdinalIgnoreCase);
                http.Items[BlockCacheKey] = blocked;
            }
            if (blocked.Contains(_permission))
            {
                context.Result = new ForbidResult();
                return;
            }
        }

        // Admin role otherwise has all permissions (live role read from JWT is fine —
        // role changes still require re-login, but permission edits take effect immediately)
        if (roleClaim == "Admin") return;

        if (userId <= 0)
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
