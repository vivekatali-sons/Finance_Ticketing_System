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
}
