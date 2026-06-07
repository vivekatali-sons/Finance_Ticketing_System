using TicketingSystem.API.Configuration;
using TicketingSystem.API.Models.Entities;
using TicketingSystem.API.Repositories.Interfaces;

namespace TicketingSystem.API.Repositories;

public class LookupRepository : BaseRepository, ILookupRepository
{
    public LookupRepository(DatabaseSettings dbSettings) : base(dbSettings) { }

    public async Task<IEnumerable<StatusDefinition>> GetStatusesAsync()
    {
        return await QueryAsync<StatusDefinition>("usp_Status_List");
    }

    public async Task<IEnumerable<StatusDefinition>> GetActiveStatusesAsync()
    {
        return await QueryAsync<StatusDefinition>(
            "usp_Status_List",
            new { ActiveOnly = 1 }
        );
    }

    public async Task<IEnumerable<StatusReasonDefinition>> GetStatusReasonsByStatusAsync(long statusId)
    {
        return await QueryAsync<StatusReasonDefinition>(
            "usp_StatusReason_ListByStatus",
            new { StatusId = statusId }
        );
    }

    public async Task<IEnumerable<PriorityDefinition>> GetPrioritiesAsync()
    {
        return await QueryAsync<PriorityDefinition>("usp_Priority_List");
    }

    public async Task<IEnumerable<CategoryDefinition>> GetCategoriesAsync()
    {
        return await QueryAsync<CategoryDefinition>("usp_Category_List");
    }

    public async Task<IEnumerable<SubCategoryDefinition>> GetSubCategoriesByCategoryAsync(long categoryId)
    {
        return await QueryAsync<SubCategoryDefinition>(
            "usp_SubCategory_ListByCategory",
            new { CategoryId = categoryId }
        );
    }

    public async Task<IEnumerable<BusinessUnitDefinition>> GetBusinessUnitsAsync()
    {
        return await QueryAsync<BusinessUnitDefinition>("usp_BusinessUnit_List");
    }

    // Admin variant — includes inactive rows. Used by the Business Units admin page.
    public async Task<IEnumerable<BusinessUnitDefinition>> GetAllBusinessUnitsAsync()
    {
        return await QueryAsync<BusinessUnitDefinition>("usp_BusinessUnit_ListAll");
    }

    public async Task<BusinessUnitDefinition?> GetBusinessUnitByIdAsync(long businessUnitId)
    {
        return await QueryFirstOrDefaultAsync<BusinessUnitDefinition>(
            "usp_BusinessUnit_GetById",
            new { BusinessUnitId = businessUnitId }
        );
    }

    public async Task<BusinessUnitDefinition> CreateBusinessUnitAsync(string name, string? buGroup, bool isActive)
    {
        return await QuerySingleAsync<BusinessUnitDefinition>(
            "usp_BusinessUnit_Create",
            new { BusinessUnitName = name, BUGroup = buGroup, IsActive = isActive }
        );
    }

    public async Task<BusinessUnitDefinition> UpdateBusinessUnitAsync(long businessUnitId, string name, string? buGroup, bool isActive)
    {
        return await QuerySingleAsync<BusinessUnitDefinition>(
            "usp_BusinessUnit_Update",
            new { BusinessUnitId = businessUnitId, BusinessUnitName = name, BUGroup = buGroup, IsActive = isActive }
        );
    }

    public async Task ToggleBusinessUnitActiveAsync(long businessUnitId, bool isActive)
    {
        await ExecuteAsync(
            "usp_BusinessUnit_ToggleActive",
            new { BusinessUnitId = businessUnitId, IsActive = isActive }
        );
    }

    public async Task DeleteBusinessUnitAsync(long businessUnitId)
    {
        await ExecuteAsync(
            "usp_BusinessUnit_Delete",
            new { BusinessUnitId = businessUnitId }
        );
    }

    public async Task<IEnumerable<ItemDefinition>> GetItemsBySubCategoryAsync(long subCategoryId)
    {
        return await QueryAsync<ItemDefinition>(
            "usp_Item_ListBySubCategory",
            new { SubCategoryId = subCategoryId }
        );
    }

    public async Task<ItemDefinition?> GetItemByIdAsync(long itemId)
    {
        return await QueryFirstOrDefaultAsync<ItemDefinition>(
            "usp_Item_GetById",
            new { ItemId = itemId }
        );
    }

    public async Task<IEnumerable<Technician>> GetTechniciansAsync()
    {
        return await QueryAsync<Technician>("usp_Technician_List");
    }

    public async Task<IEnumerable<Technician>> GetTechniciansByCategoryAsync(long categoryId)
    {
        return await QueryAsync<Technician>(
            "usp_Technician_ListByCategory",
            new { CategoryId = categoryId }
        );
    }

    public async Task<IEnumerable<TechnicianGroupDefinition>> GetTechnicianGroupsAsync()
    {
        return await QueryAsync<TechnicianGroupDefinition>("usp_TechnicianGroup_List");
    }

    public async Task<IEnumerable<Requester>> SearchRequestersAsync(string searchTerm)
    {
        return await QueryAsync<Requester>(
            "usp_Requester_Search",
            new { SearchTerm = searchTerm },
            commandTimeout: 120
        );
    }

    public async Task<IEnumerable<Requester>> GetAllRequestersAsync()
    {
        return await QueryAsync<Requester>("usp_Requester_List");
    }

    public async Task<Requester?> GetRequesterByIdAsync(long requesterId)
    {
        return await QueryFirstOrDefaultAsync<Requester>(
            "usp_Requester_GetById",
            new { RequesterId = requesterId }
        );
    }

    public async Task<Requester?> GetRequesterByEmailAsync(string email)
    {
        return await QueryFirstOrDefaultAsync<Requester>(
            "usp_Requester_GetByEmail",
            new { Email = email }
        );
    }

    public async Task<IEnumerable<SiteDefinition>> GetSitesAsync()
    {
        return await QueryAsync<SiteDefinition>("usp_Site_List");
    }

    public async Task<IEnumerable<RequestTypeDefinition>> GetRequestTypesAsync()
    {
        return await QueryAsync<RequestTypeDefinition>("usp_RequestType_List");
    }

    public async Task<IEnumerable<ModeDefinition>> GetModesAsync()
    {
        return await QueryAsync<ModeDefinition>("usp_Mode_List");
    }
}
