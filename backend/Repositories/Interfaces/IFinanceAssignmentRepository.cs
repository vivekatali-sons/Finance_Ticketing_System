using TicketingSystem.API.Models.DTOs;

namespace TicketingSystem.API.Repositories.Interfaces;

public interface IFinanceAssignmentRepository
{
    Task<IEnumerable<AutoAssignmentRuleDTO>> ListAsync();
    Task AddAsync(long itemId, long technicianId);
    Task RemoveAsync(long assignmentId);
}
