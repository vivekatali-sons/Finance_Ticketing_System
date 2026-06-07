using System.Security.Claims;
using TicketingSystem.API.Models.DTOs;
using TicketingSystem.API.Repositories.Interfaces;
using TicketingSystem.API.Services.Interfaces;

namespace TicketingSystem.API.Services;

public class DashboardService : IDashboardService
{
    private readonly IDashboardRepository _dashboardRepository;
    private readonly IPermissionRepository _permissionRepository;
    private readonly IHttpContextAccessor _httpContextAccessor;

    public DashboardService(
        IDashboardRepository dashboardRepository,
        IPermissionRepository permissionRepository,
        IHttpContextAccessor httpContextAccessor)
    {
        _dashboardRepository = dashboardRepository;
        _permissionRepository = permissionRepository;
        _httpContextAccessor = httpContextAccessor;
    }

    public async Task<DashboardResponse> GetSummaryAsync(long? technicianId, int? year)
    {
        var userId = GetCurrentUserId();
        var ticketScope = await GetTicketScope(userId);

        return await _dashboardRepository.GetSummaryAsync(technicianId, ticketScope, userId, year);
    }

    private long GetCurrentUserId()
    {
        var userIdClaim = _httpContextAccessor.HttpContext?.User?.FindFirst(ClaimTypes.NameIdentifier)?.Value;
        return long.TryParse(userIdClaim, out var id) ? id : 0;
    }

    private async Task<string> GetTicketScope(long userId)
    {
        var scope = await _permissionRepository.GetTicketScopeByUserIdAsync((int)userId);
        return scope ?? "own";
    }
}
