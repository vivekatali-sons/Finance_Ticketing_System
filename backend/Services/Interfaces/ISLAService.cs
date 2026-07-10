using TicketingSystem.API.Models.DTOs;

namespace TicketingSystem.API.Services.Interfaces;

// Finance-only SLA service. The legacy SLARepository / SLADefinition path is
// no longer wired through this service — it stays in the codebase strictly
// to leave the legal contract data alone, but this app's SLA Management
// page reads only what comes out of here.
public interface ISLAService
{
    Task<SLAListResponse> GetAllAsync(SLAListRequest request);
    Task<SLAListItemDTO?> GetByIdAsync(long slaId);
    Task<SLAListItemDTO?> GetByItemAsync(long itemId);
    Task<long> CreateAsync(CreateSLARequest request, int changedByUserId = 0);
    Task<bool> UpdateAsync(long slaId, UpdateSLARequest request, int changedByUserId = 0);
    Task<bool> DeleteAsync(long slaId, int changedByUserId = 0);

    Task<IEnumerable<CategoryConfigDTO>> ListCategoryConfigAsync();
    Task SetAttachmentsRequiredAsync(long categoryId, bool attachmentsRequired, int changedByUserId = 0);
}
