using TicketingSystem.API.Models.DTOs;
using TicketingSystem.API.Models.Entities;

namespace TicketingSystem.API.Services.Interfaces;

public interface ILookupService
{
    // Finance universal taxonomy cascade
    Task<IEnumerable<FinanceSectionDTO>> GetFinanceSectionsAsync(long? businessUnitId = null);
    Task<IEnumerable<FinanceTaxNameDTO>> GetFinanceMainCategoriesAsync(long businessUnitId, int sectionId);
    Task<IEnumerable<FinanceTaxNameDTO>> GetFinanceSubCategoriesAsync(long businessUnitId, int sectionId, string mainCatName);
    Task<IEnumerable<FinanceTaxItemDTO>> GetFinanceItemsAsync(long businessUnitId, int sectionId, string mainCatName, string subCatName);
    Task<IEnumerable<EmailSuggestionDTO>> GetEmailSuggestionsAsync(string q);
    Task<DueDatePreviewDTO> PreviewDueDateAsync(int slaDays);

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
    Task<TicketFilterOptionsDTO> GetTicketFilterOptionsAsync();
    Task<TaskFilterOptionsDTO> GetTaskFilterOptionsAsync();
}
