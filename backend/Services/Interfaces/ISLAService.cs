using TicketingSystem.API.Models.DTOs;

namespace TicketingSystem.API.Services.Interfaces;

// Finance-only SLA service. The legacy SLARepository / SLADefinition path is
// no longer wired through this service — it stays in the codebase strictly
// to leave the legal contract data alone, but this app's SLA Management
// page reads only what comes out of here.
public interface ISLAService
{
    Task<IEnumerable<SLAListItemDTO>> GetAllAsync();
    Task<SLAListItemDTO?> GetByIdAsync(long slaId);
    Task<SLAListItemDTO?> GetByItemAsync(long itemId);
    Task<long> CreateAsync(CreateSLARequest request);
    Task<bool> UpdateAsync(long slaId, UpdateSLARequest request);
    Task<bool> DeleteAsync(long slaId);

    Task<IEnumerable<CategoryConfigDTO>> ListCategoryConfigAsync();
    Task SetAttachmentsRequiredAsync(long categoryId, bool attachmentsRequired);
}
