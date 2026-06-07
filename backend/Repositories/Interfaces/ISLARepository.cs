using TicketingSystem.API.Models.DTOs;
using TicketingSystem.API.Models.Entities;

namespace TicketingSystem.API.Repositories.Interfaces;

// Legacy SLA access against dbo.SLADefinition. Retained read-only after the
// Finance refactor — writes flow through IFinanceSLARepository (which operates
// on dbo.Finance_SLADefinition) so the legal-contract SLA data stays
// untouched. Update is kept for the now-unused legacy admin path; Create was
// removed because the only DTO that drove it (CreateSLARequest) is now
// Finance-shaped.
public interface ISLARepository
{
    Task<IEnumerable<SLADefinition>> GetAllAsync();
    Task<SLADefinition?> GetByIdAsync(long slaId);
    Task<SLADefinition?> GetByCategoryAsync(long categoryId, long? subCategoryId = null);
    Task<bool> UpdateAsync(long slaId, UpdateSLARequest request);
    Task<bool> DeleteAsync(long slaId);
}
