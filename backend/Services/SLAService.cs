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

    public async Task<IEnumerable<SLAListItemDTO>> GetAllAsync()
    {
        var slas = await _financeSlaRepository.ListAsync();
        return slas.Select(MapSlaToDto);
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

    public async Task<long> CreateAsync(CreateSLARequest request)
    {
        if (string.IsNullOrWhiteSpace(request.SLAName))
            throw new ValidationException("SLA name is required");

        if (request.ItemId <= 0)
            throw new ValidationException("Item is required");

        if (request.ResolutionDays <= 0 && request.ResolutionHours <= 0)
            throw new ValidationException("Resolution time must be greater than 0 (specify days and/or hours)");

        var created = await _financeSlaRepository.CreateAsync(
            request.ItemId,
            request.SLAName,
            request.ResolutionDays,
            request.ResolutionHours,
            request.IsActive);

        return created.SLAId;
    }

    public async Task<bool> UpdateAsync(long slaId, UpdateSLARequest request)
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

        return true;
    }

    public async Task<bool> DeleteAsync(long slaId)
    {
        var existing = await _financeSlaRepository.GetByIdAsync(slaId);
        if (existing == null)
            throw new NotFoundException($"SLA {slaId} not found");

        await _financeSlaRepository.DeleteAsync(slaId);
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

    public Task SetAttachmentsRequiredAsync(long categoryId, bool attachmentsRequired)
        => _financeSlaRepository.SetAttachmentsRequiredAsync(categoryId, attachmentsRequired);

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
