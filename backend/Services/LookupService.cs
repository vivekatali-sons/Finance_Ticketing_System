using TicketingSystem.API.Models.DTOs;
using TicketingSystem.API.Models.Entities;
using TicketingSystem.API.Repositories.Interfaces;
using TicketingSystem.API.Services.Interfaces;

namespace TicketingSystem.API.Services;

public class LookupService : ILookupService
{
    private readonly ILookupRepository _lookupRepository;
    private readonly IFinanceSLARepository _financeSlaRepository;

    public LookupService(ILookupRepository lookupRepository, IFinanceSLARepository financeSlaRepository)
    {
        _lookupRepository = lookupRepository;
        _financeSlaRepository = financeSlaRepository;
    }

    // Single-roundtrip aggregator for the Tickets filter dropdowns.
    // Frontend caches this in AuthContext on bootstrap so dropdowns are
    // sourced from the master tables, not derived from the visible page.
    public async Task<LookupsBundle> GetFilterLookupsAsync()
    {
        var statusesTask    = _lookupRepository.GetStatusesAsync();
        var prioritiesTask  = _lookupRepository.GetPrioritiesAsync();
        var categoriesTask  = _lookupRepository.GetCategoriesAsync();
        var techniciansTask = _lookupRepository.GetTechniciansAsync();

        await Task.WhenAll(statusesTask, prioritiesTask, categoriesTask, techniciansTask);

        return new LookupsBundle
        {
            Statuses = statusesTask.Result.Select(s => new LookupItem
                { Id = s.StatusId, Name = s.StatusName ?? "", Description = s.Description, IsActive = s.IsActive }),
            Priorities = prioritiesTask.Result.Select(p => new LookupItem
                { Id = p.PriorityId, Name = p.PriorityName ?? "", Description = p.Description, IsActive = p.IsActive }),
            Categories = categoriesTask.Result.Select(MapCategory),
            Technicians = techniciansTask.Result.Select(t => new TechnicianLookup
                { Id = t.TechnicianId, Name = t.TechnicianName ?? "", IsActive = t.IsActive })
        };
    }

    public async Task<IEnumerable<LookupItem>> GetStatusesAsync()
    {
        var statuses = await _lookupRepository.GetStatusesAsync();
        return statuses.Select(s => new LookupItem
        {
            Id = s.StatusId,
            Name = s.StatusName ?? "",
            Description = s.Description,
            IsActive = s.IsActive
        });
    }

    public async Task<IEnumerable<LookupItem>> GetActiveStatusesAsync()
    {
        var statuses = await _lookupRepository.GetActiveStatusesAsync();
        return statuses.Select(s => new LookupItem
        {
            Id = s.StatusId,
            Name = s.StatusName ?? "",
            Description = s.Description,
            IsActive = s.IsActive
        });
    }

    public async Task<IEnumerable<StatusReasonDefinition>> GetStatusReasonsAsync(long statusId)
    {
        return await _lookupRepository.GetStatusReasonsByStatusAsync(statusId);
    }

    public async Task<IEnumerable<LookupItem>> GetPrioritiesAsync()
    {
        var priorities = await _lookupRepository.GetPrioritiesAsync();
        return priorities.Select(p => new LookupItem
        {
            Id = p.PriorityId,
            Name = p.PriorityName ?? "",
            Description = p.Description,
            IsActive = p.IsActive
        });
    }

    public async Task<IEnumerable<LookupItem>> GetCategoriesAsync()
    {
        var categories = await _lookupRepository.GetCategoriesAsync();
        return categories.Select(MapCategory);
    }

    public async Task<IEnumerable<LookupItem>> GetSubCategoriesAsync(long categoryId)
    {
        var subCategories = await _lookupRepository.GetSubCategoriesByCategoryAsync(categoryId);
        return subCategories.Select(s => new LookupItem
        {
            Id = s.SubCategoryId,
            Name = s.SubCategoryName ?? "",
            Description = s.Description,
            IsActive = s.IsActive
        });
    }

    public async Task<IEnumerable<LookupItem>> GetBusinessUnitsAsync()
    {
        var bus = await _lookupRepository.GetBusinessUnitsAsync();
        return bus.Select(MapBusinessUnitToLookup);
    }

    // ── Finance universal taxonomy cascade ──
    public Task<IEnumerable<FinanceSectionDTO>> GetFinanceSectionsAsync(long? businessUnitId = null)
        => _lookupRepository.GetFinanceSectionsAsync(businessUnitId);

    public Task<IEnumerable<FinanceTaxNameDTO>> GetFinanceMainCategoriesAsync(long businessUnitId, int sectionId)
        => _lookupRepository.GetFinanceMainCategoriesAsync(businessUnitId, sectionId);

    public Task<IEnumerable<FinanceTaxNameDTO>> GetFinanceSubCategoriesAsync(long businessUnitId, int sectionId, string mainCatName)
        => _lookupRepository.GetFinanceSubCategoriesAsync(businessUnitId, sectionId, mainCatName);

    public Task<IEnumerable<FinanceTaxItemDTO>> GetFinanceItemsAsync(long businessUnitId, int sectionId, string mainCatName, string subCatName)
        => _lookupRepository.GetFinanceItemsAsync(businessUnitId, sectionId, mainCatName, subCatName);

    public Task<IEnumerable<EmailSuggestionDTO>> GetEmailSuggestionsAsync(string q)
        => _lookupRepository.GetEmailSuggestionsAsync(q);

    public async Task<DueDatePreviewDTO> PreviewDueDateAsync(int slaDays)
        => new() { SlaDays = slaDays, DueDate = await _lookupRepository.PreviewDueDateAsync(slaDays) };

    public async Task<IEnumerable<BusinessUnitDTO>> GetAllBusinessUnitsAsync()
    {
        var bus = await _lookupRepository.GetAllBusinessUnitsAsync();
        return bus.Select(MapBusinessUnitToDto);
    }

    public async Task<BusinessUnitDTO?> GetBusinessUnitByIdAsync(long businessUnitId)
    {
        var bu = await _lookupRepository.GetBusinessUnitByIdAsync(businessUnitId);
        return bu == null ? null : MapBusinessUnitToDto(bu);
    }

    public async Task<BusinessUnitDTO> CreateBusinessUnitAsync(CreateBusinessUnitRequest request)
    {
        var trimmedName = (request.Name ?? "").Trim();
        if (string.IsNullOrWhiteSpace(trimmedName))
            throw new ArgumentException("Business unit name is required.");
        var created = await _lookupRepository.CreateBusinessUnitAsync(trimmedName, request.BUCode?.Trim(), request.IsActive);
        return MapBusinessUnitToDto(created);
    }

    public async Task<BusinessUnitDTO> UpdateBusinessUnitAsync(long businessUnitId, UpdateBusinessUnitRequest request)
    {
        var trimmedName = (request.Name ?? "").Trim();
        if (string.IsNullOrWhiteSpace(trimmedName))
            throw new ArgumentException("Business unit name is required.");
        var updated = await _lookupRepository.UpdateBusinessUnitAsync(businessUnitId, trimmedName, request.BUCode?.Trim(), request.IsActive);
        return MapBusinessUnitToDto(updated);
    }

    public Task ToggleBusinessUnitActiveAsync(long businessUnitId, bool isActive)
        => _lookupRepository.ToggleBusinessUnitActiveAsync(businessUnitId, isActive);

    public Task DeleteBusinessUnitAsync(long businessUnitId)
        => _lookupRepository.DeleteBusinessUnitAsync(businessUnitId);

    // Description carries the BU short code so the New Ticket form's BU
    // dropdown can both display and search by code (e.g. "ASH", "EAC AUH").
    private static LookupItem MapBusinessUnitToLookup(BusinessUnitDefinition b) => new()
    {
        Id = b.BusinessUnitId,
        Name = b.BusinessUnitName ?? "",
        Description = b.BUCode,
        IsActive = b.IsActive
    };

    private static BusinessUnitDTO MapBusinessUnitToDto(BusinessUnitDefinition b) => new()
    {
        Id = b.BusinessUnitId,
        Name = b.BusinessUnitName ?? "",
        BUCode = b.BUCode,
        IsActive = b.IsActive
    };

    public async Task<IEnumerable<ItemLookupItem>> GetItemsBySubCategoryAsync(long subCategoryId)
    {
        var items = await _lookupRepository.GetItemsBySubCategoryAsync(subCategoryId);
        return items.Select(MapItem);
    }

    // SLA now lives in Finance_SLADefinition (admin-configurable). The cached
    // values on ItemDefinition are legacy denormalisation that we no longer
    // read. SlaText is synthesised from days/hours so the form's existing
    // pill ("3d 0h") keeps formatting unchanged.
    public async Task<ItemSlaDTO?> GetSlaByItemAsync(long itemId)
    {
        var sla = await _financeSlaRepository.GetByItemAsync(itemId);
        if (sla == null) return null;
        return new ItemSlaDTO
        {
            ItemId = sla.ItemId,
            ItemName = sla.ItemName ?? "",
            SlaText = FormatSlaText(sla.ResolutionDays, sla.ResolutionHours),
            ResolutionDays = sla.ResolutionDays,
            ResolutionHours = sla.ResolutionHours
        };
    }

    private static string? FormatSlaText(int days, int hours)
    {
        if (days <= 0 && hours <= 0) return null;
        var parts = new List<string>();
        if (days > 0)  parts.Add(days == 1 ? "1 Day"  : $"{days} Days");
        if (hours > 0) parts.Add(hours == 1 ? "1 Hour" : $"{hours} Hours");
        return string.Join(" ", parts);
    }

    private static LookupItem MapCategory(CategoryDefinition c) => new()
    {
        Id = c.CategoryId,
        Name = c.CategoryName ?? "",
        Description = c.Description,
        IsActive = c.IsActive,
        AttachmentsRequired = c.AttachmentsRequired
    };

    private static ItemLookupItem MapItem(ItemDefinition i) => new()
    {
        Id = i.ItemId,
        Name = i.ItemName ?? "",
        SubCategoryId = i.SubCategoryId,
        SlaText = i.SlaText,
        ResolutionDays = i.ResolutionDays,
        ResolutionHours = i.ResolutionHours,
        IsActive = i.IsActive
    };

    public async Task<IEnumerable<Technician>> GetTechniciansAsync()
    {
        return await _lookupRepository.GetTechniciansAsync();
    }

    public async Task<IEnumerable<LookupItem>> GetTechnicianGroupsAsync()
    {
        var groups = await _lookupRepository.GetTechnicianGroupsAsync();
        return groups.Select(g => new LookupItem
        {
            Id = g.TechnicianGroupId,
            Name = g.GroupName ?? "",
            Description = g.Description,
            IsActive = g.IsActive
        });
    }

    public async Task<IEnumerable<Requester>> SearchRequestersAsync(string searchTerm)
    {
        if (string.IsNullOrWhiteSpace(searchTerm) || searchTerm.Length < 2)
            return Enumerable.Empty<Requester>();

        return await _lookupRepository.SearchRequestersAsync(searchTerm);
    }

    public async Task<IEnumerable<Requester>> GetAllRequestersAsync()
    {
        return await _lookupRepository.GetAllRequestersAsync();
    }

    public async Task<Requester?> GetRequesterByEmailAsync(string email)
    {
        if (string.IsNullOrWhiteSpace(email))
            return null;

        return await _lookupRepository.GetRequesterByEmailAsync(email);
    }

    public async Task<IEnumerable<LookupItem>> GetSitesAsync()
    {
        var sites = await _lookupRepository.GetSitesAsync();
        return sites.Select(s => new LookupItem
        {
            Id = s.SiteId,
            Name = s.SiteName ?? "",
            Description = s.Address,
            IsActive = s.IsActive
        });
    }

    public async Task<IEnumerable<LookupItem>> GetRequestTypesAsync()
    {
        var types = await _lookupRepository.GetRequestTypesAsync();
        return types.Select(t => new LookupItem
        {
            Id = t.RequestTypeId,
            Name = t.RequestTypeName ?? "",
            Description = t.Description,
            IsActive = t.IsActive
        });
    }

    public async Task<IEnumerable<LookupItem>> GetModesAsync()
    {
        var modes = await _lookupRepository.GetModesAsync();
        return modes.Select(m => new LookupItem
        {
            Id = m.ModeId,
            Name = m.ModeName ?? "",
            Description = m.Description,
            IsActive = m.IsActive
        });
    }

    // Straight pass-through: the SP already returns exactly what the filter dropdowns need.
    public async Task<TicketFilterOptionsDTO> GetTicketFilterOptionsAsync()
        => await _lookupRepository.GetTicketFilterOptionsAsync();

    public async Task<TaskFilterOptionsDTO> GetTaskFilterOptionsAsync()
        => await _lookupRepository.GetTaskFilterOptionsAsync();
}
