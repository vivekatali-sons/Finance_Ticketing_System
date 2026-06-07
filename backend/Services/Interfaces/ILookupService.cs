using TicketingSystem.API.Models.DTOs;
using TicketingSystem.API.Models.Entities;

namespace TicketingSystem.API.Services.Interfaces;

public interface ILookupService
{
    Task<LookupsBundle> GetFilterLookupsAsync();
    Task<IEnumerable<LookupItem>> GetStatusesAsync();
    Task<IEnumerable<LookupItem>> GetActiveStatusesAsync();
    Task<IEnumerable<StatusReasonDefinition>> GetStatusReasonsAsync(long statusId);
    Task<IEnumerable<LookupItem>> GetPrioritiesAsync();
    Task<IEnumerable<LookupItem>> GetCategoriesAsync();
    Task<IEnumerable<LookupItem>> GetSubCategoriesAsync(long categoryId);
    Task<IEnumerable<LookupItem>> GetBusinessUnitsAsync();

    // Admin Business Units management
    Task<IEnumerable<BusinessUnitDTO>> GetAllBusinessUnitsAsync();
    Task<BusinessUnitDTO?> GetBusinessUnitByIdAsync(long businessUnitId);
    Task<BusinessUnitDTO> CreateBusinessUnitAsync(CreateBusinessUnitRequest request);
    Task<BusinessUnitDTO> UpdateBusinessUnitAsync(long businessUnitId, UpdateBusinessUnitRequest request);
    Task ToggleBusinessUnitActiveAsync(long businessUnitId, bool isActive);
    Task DeleteBusinessUnitAsync(long businessUnitId);

    Task<IEnumerable<ItemLookupItem>> GetItemsBySubCategoryAsync(long subCategoryId);
    Task<ItemSlaDTO?> GetSlaByItemAsync(long itemId);
    Task<IEnumerable<Technician>> GetTechniciansAsync();
    Task<IEnumerable<LookupItem>> GetTechnicianGroupsAsync();
    Task<IEnumerable<Requester>> SearchRequestersAsync(string searchTerm);
    Task<IEnumerable<Requester>> GetAllRequestersAsync();
    Task<Requester?> GetRequesterByEmailAsync(string email);
    Task<IEnumerable<LookupItem>> GetSitesAsync();
    Task<IEnumerable<LookupItem>> GetRequestTypesAsync();
    Task<IEnumerable<LookupItem>> GetModesAsync();
}
