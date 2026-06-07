using System.Data;
using Dapper;
using TicketingSystem.API.Configuration;
using TicketingSystem.API.Models.DTOs;
using TicketingSystem.API.Models.Entities;
using TicketingSystem.API.Repositories.Interfaces;

namespace TicketingSystem.API.Repositories;

public class SLARepository : BaseRepository, ISLARepository
{
    public SLARepository(DatabaseSettings dbSettings) : base(dbSettings) { }

    public async Task<IEnumerable<SLADefinition>> GetAllAsync()
    {
        return await QueryAsync<SLADefinition>("usp_SLA_List");
    }

    public async Task<SLADefinition?> GetByIdAsync(long slaId)
    {
        return await QueryFirstOrDefaultAsync<SLADefinition>(
            "usp_SLA_GetById",
            new { SLAId = slaId }
        );
    }

    public async Task<SLADefinition?> GetByCategoryAsync(long categoryId, long? subCategoryId = null)
    {
        return await QueryFirstOrDefaultAsync<SLADefinition>(
            "usp_SLA_GetByCategory",
            new { CategoryId = categoryId, SubCategoryId = subCategoryId }
        );
    }

    public async Task<bool> UpdateAsync(long slaId, UpdateSLARequest request)
    {
        var rowsAffected = await ExecuteAsync(
            "usp_SLA_Update",
            new
            {
                SLAId = slaId,
                request.SLAName,
                request.ResolutionDays,
                request.ResolutionHours,
                request.IsActive
            }
        );
        return rowsAffected > 0;
    }

    public async Task<bool> DeleteAsync(long slaId)
    {
        var rowsAffected = await ExecuteAsync(
            "usp_SLA_Delete",
            new { SLAId = slaId }
        );
        return rowsAffected > 0;
    }
}
