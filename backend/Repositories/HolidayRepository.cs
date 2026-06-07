using System.Data;
using Dapper;
using TicketingSystem.API.Configuration;
using TicketingSystem.API.Models.DTOs;
using TicketingSystem.API.Models.Entities;
using TicketingSystem.API.Repositories.Interfaces;

namespace TicketingSystem.API.Repositories;

public class HolidayRepository : BaseRepository, IHolidayRepository
{
    public HolidayRepository(DatabaseSettings dbSettings) : base(dbSettings) { }

    public async Task<IEnumerable<Holiday>> GetAllAsync()
    {
        return await QueryAsync<Holiday>("usp_Holiday_List");
    }

    public async Task<IEnumerable<Holiday>> GetByDateRangeAsync(DateTime startDate, DateTime endDate)
    {
        return await QueryAsync<Holiday>(
            "usp_Holiday_GetByDateRange",
            new { StartDate = startDate, EndDate = endDate }
        );
    }

    public async Task<int> CreateAsync(CreateHolidayRequest request)
    {
        using var connection = CreateConnection();

        var parameters = new DynamicParameters();
        parameters.Add("@HolidayDate", request.HolidayDate);
        parameters.Add("@Description", request.Description);
        parameters.Add("@NewHolidayId", dbType: DbType.Int32, direction: ParameterDirection.Output);

        await connection.ExecuteAsync(
            "usp_Holiday_Create",
            parameters,
            commandType: CommandType.StoredProcedure
        );

        return parameters.Get<int>("@NewHolidayId");
    }

    public async Task<bool> DeleteAsync(int holidayId)
    {
        var rowsAffected = await ExecuteAsync(
            "usp_Holiday_Delete",
            new { HolidayId = holidayId }
        );
        return rowsAffected > 0;
    }

    public async Task<WorkingHours?> GetWorkingHoursAsync()
    {
        return await QueryFirstOrDefaultAsync<WorkingHours>("usp_WorkingHours_Get");
    }

    public async Task<bool> UpdateWorkingHoursAsync(WorkingHoursDTO workingHours)
    {
        var rowsAffected = await ExecuteAsync(
            "usp_WorkingHours_Update",
            new
            {
                workingHours.StartTime,
                workingHours.EndTime,
                workingHours.MondayWorking,
                workingHours.TuesdayWorking,
                workingHours.WednesdayWorking,
                workingHours.ThursdayWorking,
                workingHours.FridayWorking,
                workingHours.SaturdayWorking,
                workingHours.SundayWorking
            }
        );
        return rowsAffected > 0;
    }
}
