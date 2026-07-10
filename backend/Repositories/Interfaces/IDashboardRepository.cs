using TicketingSystem.API.Models.DTOs;

namespace TicketingSystem.API.Repositories.Interfaces;

public interface IDashboardRepository
{
    Task<DashboardResponse> GetSummaryAsync(long? technicianId, string ticketScope, long? currentUserId, int? year);
    /// <summary>Open tickets grouped by Business Unit (new-system tickets only) for the full-width chart.</summary>
    Task<IEnumerable<TicketsByBuDTO>> GetTicketsByBusinessUnitAsync();
    /// <summary>Tickets grouped by status (dynamic, new-system, year-scoped) for the donut.</summary>
    Task<IEnumerable<TicketsByStatusDTO>> GetTicketsByStatusAsync(int? year);
    /// <summary>Section -> Category grouped breakdown (new-system, year-scoped).</summary>
    Task<IEnumerable<SectionCategoryDTO>> GetSectionCategoryBreakdownAsync(int? year);
    /// <summary>Accurate KPI-card drill-down: new-system tickets behind a card, paged + section bifurcation.</summary>
    Task<DrilldownResponse> GetTicketDrilldownAsync(int? year, string? statusIds, bool overdue, int? sectionId, long? businessUnitId, long? technicianId, string? search, int page, int pageSize);
}
