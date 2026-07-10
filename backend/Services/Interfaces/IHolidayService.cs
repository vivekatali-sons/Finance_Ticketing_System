using TicketingSystem.API.Models.DTOs;

namespace TicketingSystem.API.Services.Interfaces;

public interface IHolidayService
{
    Task<IEnumerable<HolidayDTO>> GetAllAsync();
    Task<int> CreateAsync(CreateHolidayRequest request);
    Task<bool> DeleteAsync(int holidayId);
    Task<WorkingHoursDTO?> GetWorkingHoursAsync();
    Task<bool> UpdateWorkingHoursAsync(WorkingHoursDTO workingHours);
    Task<IEnumerable<TechnicianLeaveDTO>> GetTechnicianLeavesAsync();
    Task<int> CreateTechnicianLeaveAsync(CreateTechnicianLeaveRequest request, long? createdBy);
    Task<bool> DeleteTechnicianLeaveAsync(int leaveId);
}
