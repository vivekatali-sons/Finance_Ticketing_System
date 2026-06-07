using TicketingSystem.API.Models.Entities;

namespace TicketingSystem.API.Repositories.Interfaces;

public interface IFinanceSLARepository
{
    Task<IEnumerable<FinanceSLA>> ListAsync();
    Task<FinanceSLA?> GetByIdAsync(long slaId);
    Task<FinanceSLA?> GetByItemAsync(long itemId);
    Task<FinanceSLA> CreateAsync(long itemId, string slaName, int resolutionDays, int resolutionHours, bool isActive);
    Task<FinanceSLA> UpdateAsync(long slaId, string? slaName, int? resolutionDays, int? resolutionHours, bool? isActive);
    Task DeleteAsync(long slaId);

    Task<IEnumerable<FinanceCategoryConfig>> ListCategoryConfigAsync();
    Task SetAttachmentsRequiredAsync(long categoryId, bool attachmentsRequired);
}
