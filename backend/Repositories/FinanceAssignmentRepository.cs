using TicketingSystem.API.Configuration;
using TicketingSystem.API.Models.DTOs;
using TicketingSystem.API.Repositories.Interfaces;

namespace TicketingSystem.API.Repositories;

// SP-backed CRUD over dbo.Finance_AutoAssignment. The pick-for-item logic
// lives inside usp_WorkOrder_Create — repos don't need to call it directly.
public class FinanceAssignmentRepository : BaseRepository, IFinanceAssignmentRepository
{
    public FinanceAssignmentRepository(DatabaseSettings dbSettings) : base(dbSettings) { }

    public async Task<IEnumerable<AutoAssignmentRuleDTO>> ListAsync()
        => await QueryAsync<AutoAssignmentRuleDTO>("usp_FinanceAssignment_List");

    public async Task AddAsync(long itemId, long technicianId)
        => await ExecuteAsync("usp_FinanceAssignment_Add",
            new { ItemId = itemId, TechnicianId = technicianId });

    public async Task RemoveAsync(long assignmentId)
        => await ExecuteAsync("usp_FinanceAssignment_Remove",
            new { AssignmentId = assignmentId });
}
