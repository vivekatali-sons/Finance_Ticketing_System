using TicketingSystem.API.Models.DTOs;

namespace TicketingSystem.API.Services.Interfaces;

public interface IDashboardService
{
    Task<DashboardResponse> GetSummaryAsync(long? technicianId, int? year);
}
