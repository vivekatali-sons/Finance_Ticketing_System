using TicketingSystem.API.Middleware;
using TicketingSystem.API.Models.DTOs;
using TicketingSystem.API.Models.Entities;
using TicketingSystem.API.Repositories.Interfaces;
using TicketingSystem.API.Services.Interfaces;

namespace TicketingSystem.API.Services;

// Backed entirely by IFinanceSLARepository — operates on Finance_SLADefinition
// (Item-keyed) and Finance_CategoryConfig. The legacy ISLARepository is no
// longer used by this service.
public class SLAService : ISLAService
{
    private readonly IFinanceSLARepository _financeSlaRepository;

    public SLAService(IFinanceSLARepository financeSlaRepository)
    {
        _financeSlaRepository = financeSlaRepository;
    }

    public async Task<SLAListResponse> GetAllAsync(SLAListRequest request)
    {
        var (slas, total, blank) = await _financeSlaRepository.ListAsync(
            request.Section, request.Search, request.OnlyBlank, request.Page, request.PageSize);
        return new SLAListResponse
        {
            Items = slas.Select(MapSlaToDto).ToList(),
            TotalCount = total,
            BlankCount = blank,
            Page = request.Page < 1 ? 1 : request.Page,
            PageSize = request.PageSize < 1 ? 25 : request.PageSize,
        };
    }

    public async Task<SLAListItemDTO?> GetByIdAsync(long slaId)
    {
        var sla = await _financeSlaRepository.GetByIdAsync(slaId);
        return sla == null ? null : MapSlaToDto(sla);
    }

    public async Task<SLAListItemDTO?> GetByItemAsync(long itemId)
    {
        var sla = await _financeSlaRepository.GetByItemAsync(itemId);
        return sla == null ? null : MapSlaToDto(sla);
    }

    public async Task<long> CreateAsync(CreateSLARequest request, int changedByUserId = 0)
    {
        if (string.IsNullOrWhiteSpace(request.SLAName))
            throw new ValidationException("SLA name is required");

        if (request.ItemId <= 0)
            throw new ValidationException("Item is required");

        if (request.ResolutionDays <= 0 && request.ResolutionHours <= 0)
            throw new ValidationException("Resolution time must be greater than 0 (specify days and/or hours)");

        // usp_FinanceSLA_Create THROWs 50011 if an SLA already exists for the item.
        var created = await _financeSlaRepository.CreateAsync(
            request.ItemId,
            request.SLAName,
            request.ResolutionDays,
            request.ResolutionHours,
            request.IsActive);

        await AuditAsync("SLA", created.SLAId, "Create",
            $"Created SLA \"{request.SLAName}\" for item {request.ItemId} — {request.ResolutionDays}d {request.ResolutionHours}h, {(request.IsActive ? "Active" : "Inactive")}",
            changedByUserId);

        return created.SLAId;
    }

    // Best-effort audit: never let a logging failure break the actual change.
    private async Task AuditAsync(string entityType, long? entityId, string action, string detail, int changedByUserId)
    {
        try { await _financeSlaRepository.LogConfigAuditAsync(entityType, entityId, action, detail, changedByUserId == 0 ? null : changedByUserId); }
        catch { /* audit is non-critical */ }
    }

    public async Task<bool> UpdateAsync(long slaId, UpdateSLARequest request, int changedByUserId = 0)
    {
        var existing = await _financeSlaRepository.GetByIdAsync(slaId);
        if (existing == null)
            throw new NotFoundException($"SLA {slaId} not found");

        await _financeSlaRepository.UpdateAsync(
            slaId,
            request.SLAName,
            request.ResolutionDays,
            request.ResolutionHours,
            request.IsActive);

        await AuditAsync("SLA", slaId, "Update",
            $"Updated SLA {slaId} — name=\"{request.SLAName ?? existing.SLAName}\", {request.ResolutionDays ?? existing.ResolutionDays}d {request.ResolutionHours ?? existing.ResolutionHours}h, active={request.IsActive ?? existing.IsActive}",
            changedByUserId);

        return true;
    }

    public async Task<bool> DeleteAsync(long slaId, int changedByUserId = 0)
    {
        var existing = await _financeSlaRepository.GetByIdAsync(slaId);
        if (existing == null)
            throw new NotFoundException($"SLA {slaId} not found");

        await _financeSlaRepository.DeleteAsync(slaId);

        await AuditAsync("SLA", slaId, "Delete",
            $"Deleted SLA \"{existing.SLAName}\" (item {existing.ItemId})", changedByUserId);

        return true;
    }

    public async Task<IEnumerable<CategoryConfigDTO>> ListCategoryConfigAsync()
    {
        var configs = await _financeSlaRepository.ListCategoryConfigAsync();
        return configs.Select(c => new CategoryConfigDTO
        {
            CategoryId = c.CategoryId,
            CategoryName = c.CategoryName ?? "",
            Description = c.Description,
            AttachmentsRequired = c.AttachmentsRequired,
            ModifiedDate = c.ModifiedDate,
        });
    }

    public async Task SetAttachmentsRequiredAsync(long categoryId, bool attachmentsRequired, int changedByUserId = 0)
    {
        await _financeSlaRepository.SetAttachmentsRequiredAsync(categoryId, attachmentsRequired);
        await AuditAsync("CategoryConfig", categoryId, "Update",
            $"Attachments {(attachmentsRequired ? "made MANDATORY" : "made optional")} for category {categoryId}", changedByUserId);
    }

    private static SLAListItemDTO MapSlaToDto(FinanceSLA s) => new()
    {
        SLAId = s.SLAId,
        SLAName = s.SLAName,
        CategoryId = s.CategoryId,
        CategoryName = s.CategoryName,
        SubCategoryId = s.SubCategoryId,
        SubCategoryName = s.SubCategoryName,
        ItemId = s.ItemId,
        ItemName = s.ItemName,
        ResolutionDays = s.ResolutionDays,
        ResolutionHours = s.ResolutionHours,
        IsActive = s.IsActive,
    };
}
