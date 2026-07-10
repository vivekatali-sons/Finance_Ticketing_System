using TicketingSystem.API.Middleware;
using TicketingSystem.API.Models.DTOs;
using TicketingSystem.API.Repositories.Interfaces;
using TicketingSystem.API.Services.Interfaces;

namespace TicketingSystem.API.Services;

public class HolidayService : IHolidayService
{
    private readonly IHolidayRepository _holidayRepository;

    public HolidayService(IHolidayRepository holidayRepository)
    {
        _holidayRepository = holidayRepository;
    }

    public async Task<IEnumerable<HolidayDTO>> GetAllAsync()
    {
        var holidays = await _holidayRepository.GetAllAsync();

        return holidays.Select(h => new HolidayDTO
        {
            HolidayId = h.HolidayId,
            HolidayDate = h.HolidayDate,
            Description = h.Description
        });
    }

    public async Task<int> CreateAsync(CreateHolidayRequest request)
    {
        if (request.HolidayDate == default)
            throw new ValidationException("Holiday date is required");

        return await _holidayRepository.CreateAsync(request);
    }

    public async Task<bool> DeleteAsync(int holidayId)
    {
        return await _holidayRepository.DeleteAsync(holidayId);
    }

    public async Task<WorkingHoursDTO?> GetWorkingHoursAsync()
    {
        var workingHours = await _holidayRepository.GetWorkingHoursAsync();
        if (workingHours == null)
        {
            // Return default working hours
            return new WorkingHoursDTO
            {
                StartTime = new TimeSpan(9, 0, 0),
                EndTime = new TimeSpan(18, 0, 0),
                MondayWorking = true,
                TuesdayWorking = true,
                WednesdayWorking = true,
                ThursdayWorking = true,
                FridayWorking = true,
                SaturdayWorking = false,
                SundayWorking = false
            };
        }

        return new WorkingHoursDTO
        {
            StartTime = workingHours.StartTime,
            EndTime = workingHours.EndTime,
            MondayWorking = workingHours.MondayWorking,
            TuesdayWorking = workingHours.TuesdayWorking,
            WednesdayWorking = workingHours.WednesdayWorking,
            ThursdayWorking = workingHours.ThursdayWorking,
            FridayWorking = workingHours.FridayWorking,
            SaturdayWorking = workingHours.SaturdayWorking,
            SundayWorking = workingHours.SundayWorking
        };
    }

    public async Task<bool> UpdateWorkingHoursAsync(WorkingHoursDTO workingHours)
    {
        if (workingHours.StartTime >= workingHours.EndTime)
            throw new ValidationException("Start time must be before end time");

        return await _holidayRepository.UpdateWorkingHoursAsync(workingHours);
    }

    public async Task<IEnumerable<TechnicianLeaveDTO>> GetTechnicianLeavesAsync()
        => await _holidayRepository.GetTechnicianLeavesAsync();

    public async Task<int> CreateTechnicianLeaveAsync(CreateTechnicianLeaveRequest request, long? createdBy)
    {
        if (request.UserId <= 0)
            throw new ValidationException("Technician is required");
        if (request.FromDate == default || request.ToDate == default)
            throw new ValidationException("Leave dates are required");
        if (request.ToDate.Date < request.FromDate.Date)
            throw new ValidationException("End date cannot be before start date");

        return await _holidayRepository.CreateTechnicianLeaveAsync(request, createdBy);
    }

    public async Task<bool> DeleteTechnicianLeaveAsync(int leaveId)
        => await _holidayRepository.DeleteTechnicianLeaveAsync(leaveId);
}
