using TicketingSystem.API.Models.DTOs;
using TicketingSystem.API.Models.Entities;

namespace TicketingSystem.API.Repositories.Interfaces;

public interface IHolidayRepository
{
    Task<IEnumerable<Holiday>> GetAllAsync();
    Task<IEnumerable<Holiday>> GetByDateRangeAsync(DateTime startDate, DateTime endDate);
    Task<int> CreateAsync(CreateHolidayRequest request);
    Task<bool> DeleteAsync(int holidayId);
    Task<WorkingHours?> GetWorkingHoursAsync();
    Task<bool> UpdateWorkingHoursAsync(WorkingHoursDTO workingHours);
    Task<IEnumerable<TechnicianLeaveDTO>> GetTechnicianLeavesAsync();
    Task<int> CreateTechnicianLeaveAsync(CreateTechnicianLeaveRequest request, long? createdBy);
    Task<bool> DeleteTechnicianLeaveAsync(int leaveId);
}
