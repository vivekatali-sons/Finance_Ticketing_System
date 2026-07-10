using System.Data;
using Dapper;
using TicketingSystem.API.Configuration;
using TicketingSystem.API.Models.DTOs;
using TicketingSystem.API.Repositories.Interfaces;

namespace TicketingSystem.API.Repositories;

public class DashboardRepository : BaseRepository, IDashboardRepository
{
    public DashboardRepository(DatabaseSettings dbSettings) : base(dbSettings) { }

    public async Task<DashboardResponse> GetSummaryAsync(long? technicianId, string ticketScope, long? currentUserId, int? year)
    {
        using var connection = CreateConnection();

        var parameters = new DynamicParameters();
        parameters.Add("@TechnicianId", technicianId);
        parameters.Add("@TicketScope", ticketScope);
        parameters.Add("@CurrentUserId", currentUserId);
        parameters.Add("@Year", year);

        using var multi = await connection.QueryMultipleAsync(
            "usp_Dashboard_Summary",
            parameters,
            commandType: CommandType.StoredProcedure,
            commandTimeout: 30
        );

        var response = new DashboardResponse
        {
            Summary = await multi.ReadFirstOrDefaultAsync<DashboardSummary>() ?? new DashboardSummary(),
            PriorityBreakdown = (await multi.ReadAsync<PriorityBreakdown>()).ToList(),
            CategoryBreakdown = (await multi.ReadAsync<CategoryBreakdown>()).ToList()
        };

        // Technician workload is only returned for manager view (technicianId = null)
        if (technicianId == null)
        {
            response.TechnicianWorkload = (await multi.ReadAsync<TechnicianWorkload>()).ToList();
        }

        // Monthly trend
        response.MonthlyTrend = (await multi.ReadAsync<MonthlyTrend>()).ToList();

        // SLA compliance by category
        response.CategorySlaBreakdown = (await multi.ReadAsync<CategorySlaBreakdown>()).ToList();

        return response;
    }

    public async Task<IEnumerable<TicketsByBuDTO>> GetTicketsByBusinessUnitAsync()
    {
        using var connection = CreateConnection();
        return await connection.QueryAsync<TicketsByBuDTO>(
            "usp_Dashboard_TicketsByBusinessUnit",
            commandType: CommandType.StoredProcedure,
            commandTimeout: 30
        );
    }

    public async Task<IEnumerable<TicketsByStatusDTO>> GetTicketsByStatusAsync(int? year)
    {
        using var connection = CreateConnection();
        return await connection.QueryAsync<TicketsByStatusDTO>(
            "usp_Dashboard_TicketsByStatus",
            new { Year = year },
            commandType: CommandType.StoredProcedure,
            commandTimeout: 30
        );
    }

    public async Task<IEnumerable<SectionCategoryDTO>> GetSectionCategoryBreakdownAsync(int? year)
    {
        using var connection = CreateConnection();
        return await connection.QueryAsync<SectionCategoryDTO>(
            "usp_Dashboard_SectionCategoryBreakdown",
            new { Year = year },
            commandType: CommandType.StoredProcedure,
            commandTimeout: 30
        );
    }

    public async Task<DrilldownResponse> GetTicketDrilldownAsync(int? year, string? statusIds, bool overdue, int? sectionId, long? businessUnitId, long? technicianId, string? search, int page, int pageSize)
    {
        using var connection = CreateConnection();
        using var multi = await connection.QueryMultipleAsync(
            "usp_Dashboard_TicketDrilldown",
            new { Year = year, StatusIds = statusIds, Overdue = overdue, SectionId = sectionId, BusinessUnitId = businessUnitId, TechnicianId = technicianId, SearchTerm = search, Page = page, PageSize = pageSize },
            commandType: CommandType.StoredProcedure,
            commandTimeout: 30
        );
        var bySection = (await multi.ReadAsync<DrilldownSectionDTO>()).ToList();
        var total = await multi.ReadFirstOrDefaultAsync<int>();
        var tickets = (await multi.ReadAsync<DrilldownTicketDTO>()).ToList();
        return new DrilldownResponse { BySection = bySection, Total = total, Tickets = tickets, Page = page, PageSize = pageSize };
    }
}
