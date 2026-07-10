using TicketingSystem.API.Models.DTOs;

namespace TicketingSystem.API.Services.Interfaces;

public interface IDashboardService
{
    Task<DashboardResponse> GetSummaryAsync(long? technicianId, int? year);
    Task<IEnumerable<TicketsByBuDTO>> GetTicketsByBusinessUnitAsync();
    Task<IEnumerable<TicketsByStatusDTO>> GetTicketsByStatusAsync(int? year);
    Task<IEnumerable<SectionCategoryDTO>> GetSectionCategoryBreakdownAsync(int? year);
    Task<DrilldownResponse> GetTicketDrilldownAsync(int? year, string? statusIds, bool overdue, int? sectionId, long? businessUnitId, long? technicianId, string? search, int page, int pageSize);
}
