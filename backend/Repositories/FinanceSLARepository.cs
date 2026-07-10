using System.Data;
using Dapper;
using TicketingSystem.API.Configuration;
using TicketingSystem.API.Models.Entities;
using TicketingSystem.API.Repositories.Interfaces;

namespace TicketingSystem.API.Repositories;

// SP-backed access for Finance-only SLAs (Finance_SLADefinition) and per-
// category config (Finance_CategoryConfig). Separate from SLARepository to
// keep the legacy SLA path (used by the legal-contract template heritage)
// fully isolated.
public class FinanceSLARepository : BaseRepository, IFinanceSLARepository
{
    public FinanceSLARepository(DatabaseSettings dbSettings) : base(dbSettings) { }

    public async Task<(IEnumerable<FinanceSLA> Items, int TotalCount, int BlankCount)> ListAsync(
        string? section, string? search, bool onlyBlank, int page, int pageSize)
    {
        using var connection = CreateConnection();
        var p = new DynamicParameters();
        p.Add("@Section", string.IsNullOrWhiteSpace(section) ? null : section);
        p.Add("@Search", string.IsNullOrWhiteSpace(search) ? null : search);
        p.Add("@OnlyBlank", onlyBlank);
        p.Add("@Page", page < 1 ? 1 : page);
        p.Add("@PageSize", pageSize < 1 ? 25 : pageSize);
        p.Add("@TotalCount", dbType: DbType.Int32, direction: ParameterDirection.Output);
        p.Add("@BlankCount", dbType: DbType.Int32, direction: ParameterDirection.Output);

        var items = await connection.QueryAsync<FinanceSLA>(
            "usp_FinanceSLA_List", p, commandType: CommandType.StoredProcedure);

        return (items, p.Get<int>("@TotalCount"), p.Get<int>("@BlankCount"));
    }

    public async Task<FinanceSLA?> GetByIdAsync(long slaId)
        => await QueryFirstOrDefaultAsync<FinanceSLA>(
            "usp_FinanceSLA_GetById", new { SLAId = slaId });

    public async Task<FinanceSLA?> GetByItemAsync(long itemId)
        => await QueryFirstOrDefaultAsync<FinanceSLA>(
            "usp_FinanceSLA_GetByItem", new { ItemId = itemId });

    public async Task<FinanceSLA> CreateAsync(long itemId, string slaName, int resolutionDays, int resolutionHours, bool isActive)
        => await QuerySingleAsync<FinanceSLA>(
            "usp_FinanceSLA_Create",
            new { ItemId = itemId, SLAName = slaName, ResolutionDays = resolutionDays, ResolutionHours = resolutionHours, IsActive = isActive });

    public async Task<FinanceSLA> UpdateAsync(long slaId, string? slaName, int? resolutionDays, int? resolutionHours, bool? isActive)
        => await QuerySingleAsync<FinanceSLA>(
            "usp_FinanceSLA_Update",
            new { SLAId = slaId, SLAName = slaName, ResolutionDays = resolutionDays, ResolutionHours = resolutionHours, IsActive = isActive });

    public async Task DeleteAsync(long slaId)
        => await ExecuteAsync("usp_FinanceSLA_Delete", new { SLAId = slaId });

    public async Task<IEnumerable<FinanceCategoryConfig>> ListCategoryConfigAsync()
        => await QueryAsync<FinanceCategoryConfig>("usp_FinanceCategoryConfig_List");

    public async Task SetAttachmentsRequiredAsync(long categoryId, bool attachmentsRequired)
        => await ExecuteAsync(
            "usp_FinanceCategoryConfig_SetAttachmentsRequired",
            new { CategoryId = categoryId, AttachmentsRequired = attachmentsRequired });

    public async Task LogConfigAuditAsync(string entityType, long? entityId, string action, string? detail, int? changedByUserId)
        => await ExecuteAsync(
            "usp_Finance_ConfigAudit_Log",
            new { EntityType = entityType, EntityId = entityId, Action = action, Detail = detail, ChangedByUserId = changedByUserId });
}
