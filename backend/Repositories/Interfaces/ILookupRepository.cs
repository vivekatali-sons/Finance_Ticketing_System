using TicketingSystem.API.Models.Entities;
using TicketingSystem.API.Models.DTOs;

namespace TicketingSystem.API.Repositories.Interfaces;

public interface ILookupRepository
{
    // Finance universal taxonomy cascade
    Task<IEnumerable<FinanceSectionDTO>> GetFinanceSectionsAsync(long? businessUnitId = null);
    Task<IEnumerable<FinanceTaxNameDTO>> GetFinanceMainCategoriesAsync(long businessUnitId, int sectionId);
    Task<IEnumerable<FinanceTaxNameDTO>> GetFinanceSubCategoriesAsync(long businessUnitId, int sectionId, string mainCatName);
    Task<IEnumerable<FinanceTaxItemDTO>> GetFinanceItemsAsync(long businessUnitId, int sectionId, string mainCatName, string subCatName);
    Task<IEnumerable<EmailSuggestionDTO>> GetEmailSuggestionsAsync(string q);
    Task<DateTime?> PreviewDueDateAsync(int slaDays);

    Task<IEnumerable<StatusDefinition>> GetStatusesAsync();
    Task<IEnumerable<StatusDefinition>> GetActiveStatusesAsync();
    Task<IEnumerable<StatusReasonDefinition>> GetStatusReasonsByStatusAsync(long statusId);
    Task<IEnumerable<PriorityDefinition>> GetPrioritiesAsync();
    Task<IEnumerable<CategoryDefinition>> GetCategoriesAsync();
    Task<IEnumerable<SubCategoryDefinition>> GetSubCategoriesByCategoryAsync(long categoryId);
    Task<IEnumerable<BusinessUnitDefinition>> GetBusinessUnitsAsync();
    Task<IEnumerable<BusinessUnitDefinition>> GetAllBusinessUnitsAsync();
    Task<BusinessUnitDefinition?> GetBusinessUnitByIdAsync(long businessUnitId);
    Task<BusinessUnitDefinition> CreateBusinessUnitAsync(string name, string? buCode, bool isActive);
    Task<BusinessUnitDefinition> UpdateBusinessUnitAsync(long businessUnitId, string name, string? buCode, bool isActive);
    Task ToggleBusinessUnitActiveAsync(long businessUnitId, bool isActive);
    Task DeleteBusinessUnitAsync(long businessUnitId);

    Task<IEnumerable<ItemDefinition>> GetItemsBySubCategoryAsync(long subCategoryId);
    Task<ItemDefinition?> GetItemByIdAsync(long itemId);
    Task<IEnumerable<Technician>> GetTechniciansAsync();
    Task<IEnumerable<Technician>> GetTechniciansByCategoryAsync(long categoryId);
    Task<IEnumerable<TechnicianGroupDefinition>> GetTechnicianGroupsAsync();
    Task<IEnumerable<Requester>> SearchRequestersAsync(string searchTerm);
    Task<IEnumerable<Requester>> GetAllRequestersAsync();
    Task<Requester?> GetRequesterByIdAsync(long requesterId);
    Task<Requester?> GetRequesterByEmailAsync(string email);
    Task<IEnumerable<SiteDefinition>> GetSitesAsync();
    Task<IEnumerable<RequestTypeDefinition>> GetRequestTypesAsync();
    Task<IEnumerable<ModeDefinition>> GetModesAsync();
    Task<TicketFilterOptionsDTO> GetTicketFilterOptionsAsync();
    Task<TaskFilterOptionsDTO> GetTaskFilterOptionsAsync();
}
