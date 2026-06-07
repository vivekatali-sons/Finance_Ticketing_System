using TicketingSystem.API.Models.DTOs;

namespace TicketingSystem.API.Repositories.Interfaces;

public interface IDashboardRepository
{
    Task<DashboardResponse> GetSummaryAsync(long? technicianId, string ticketScope, long? currentUserId, int? year);
}
