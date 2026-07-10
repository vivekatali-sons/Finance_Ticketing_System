using TicketingSystem.API.Models.Entities;

namespace TicketingSystem.API.Repositories.Interfaces;

public interface IFinanceSLARepository
{
    // Returns the paged item-collapsed SLA rows plus the filtered total and the GLOBAL
    // blank count (active items with no SLA, for the warning banner).
    Task<(IEnumerable<FinanceSLA> Items, int TotalCount, int BlankCount)> ListAsync(
        string? section, string? search, bool onlyBlank, int page, int pageSize);
    Task<FinanceSLA?> GetByIdAsync(long slaId);
    Task<FinanceSLA?> GetByItemAsync(long itemId);
    Task<FinanceSLA> CreateAsync(long itemId, string slaName, int resolutionDays, int resolutionHours, bool isActive);
    Task<FinanceSLA> UpdateAsync(long slaId, string? slaName, int? resolutionDays, int? resolutionHours, bool? isActive);
    Task DeleteAsync(long slaId);

    Task<IEnumerable<FinanceCategoryConfig>> ListCategoryConfigAsync();
    Task SetAttachmentsRequiredAsync(long categoryId, bool attachmentsRequired);

    // Audit trail for admin config changes (who changed what).
    Task LogConfigAuditAsync(string entityType, long? entityId, string action, string? detail, int? changedByUserId);
}
