using System.Data;
using Dapper;
using TicketingSystem.API.Configuration;
using TicketingSystem.API.Models.Entities;
using TicketingSystem.API.Repositories.Interfaces;

namespace TicketingSystem.API.Repositories;

// SP-backed access to Finance_TicketTasks + Finance_TaskAttachments. The
// Create SP returns the new TaskId via OUTPUT param; list/get SPs return
// rows that hydrate straight into FinanceTask entities.
public class FinanceTaskRepository : BaseRepository, IFinanceTaskRepository
{
    public FinanceTaskRepository(DatabaseSettings dbSettings) : base(dbSettings) { }

    public async Task<long> CreateAsync(long parentWorkOrderId, string title, string? description,
        long? categoryId, long? subCategoryId, long? itemId,
        int assignedToUserId, int createdByUserId, DateTime? dueDate)
    {
        using var connection = CreateConnection();
        var p = new DynamicParameters();
        p.Add("@ParentWorkOrderId", parentWorkOrderId);
        p.Add("@Title", title);
        p.Add("@Description", description);
        p.Add("@CategoryId", categoryId);
        p.Add("@SubCategoryId", subCategoryId);
        p.Add("@ItemId", itemId);
        p.Add("@AssignedToUserId", assignedToUserId);
        p.Add("@CreatedByUserId", createdByUserId);
        p.Add("@DueDate", dueDate);
        p.Add("@NewTaskId", dbType: DbType.Int64, direction: ParameterDirection.Output);

        await connection.ExecuteAsync("usp_FinanceTask_Create", p, commandType: CommandType.StoredProcedure);
        return p.Get<long>("@NewTaskId");
    }

    public async Task<FinanceTask?> GetByIdAsync(long taskId)
        => await QueryFirstOrDefaultAsync<FinanceTask>("usp_FinanceTask_GetById", new { TaskId = taskId });

    public async Task<IEnumerable<FinanceTask>> ListByTicketAsync(long workOrderId)
        => await QueryAsync<FinanceTask>("usp_FinanceTask_ListByTicket", new { WorkOrderId = workOrderId });

    public async Task<IEnumerable<FinanceTask>> ListByAssigneeAsync(int userId, string? statusFilter = null)
        => await QueryAsync<FinanceTask>("usp_FinanceTask_ListByAssignee",
            new { UserId = userId, StatusFilter = statusFilter });

    public async Task<IEnumerable<FinanceTask>> ListByCreatorAsync(int userId, string? statusFilter = null)
        => await QueryAsync<FinanceTask>("usp_FinanceTask_ListByCreator",
            new { UserId = userId, StatusFilter = statusFilter });

    public async Task UpdateStatusAsync(long taskId, string status, int? modifiedBy)
        => await ExecuteAsync("usp_FinanceTask_UpdateStatus",
            new { TaskId = taskId, Status = status, ModifiedBy = modifiedBy });

    public async Task<int> ParentHasOpenTasksAsync(long workOrderId)
    {
        using var connection = CreateConnection();
        var p = new DynamicParameters();
        p.Add("@WorkOrderId", workOrderId);
        p.Add("@OpenCount", dbType: DbType.Int32, direction: ParameterDirection.Output);
        await connection.ExecuteAsync("usp_FinanceTask_ParentHasOpenTasks", p, commandType: CommandType.StoredProcedure);
        return p.Get<int>("@OpenCount");
    }

    public async Task InsertAttachmentAsync(long taskId, string fileName, string storedFileName, int? uploadedByUserId)
        => await ExecuteAsync("usp_FinanceTaskAttachment_Insert",
            new { TaskId = taskId, FileName = fileName, StoredFileName = storedFileName, UploadedByUserId = uploadedByUserId });

    public async Task<IEnumerable<FinanceTaskAttachment>> ListAttachmentsAsync(long taskId)
        => await QueryAsync<FinanceTaskAttachment>("usp_FinanceTaskAttachment_ListByTask", new { TaskId = taskId });
}
