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
        long? categoryId, long? subCategoryId, long? itemId, long? financeTaxonomyId,
        int? assignedToUserId, int createdByUserId, DateTime? dueDate, bool requiresApproval)
    {
        using var connection = CreateConnection();
        var p = new DynamicParameters();
        p.Add("@RequiresApproval", requiresApproval);
        p.Add("@ParentWorkOrderId", parentWorkOrderId);
        p.Add("@Title", title);
        p.Add("@Description", description);
        p.Add("@CategoryId", categoryId);
        p.Add("@SubCategoryId", subCategoryId);
        p.Add("@ItemId", itemId);
        p.Add("@FinanceTaxonomyId", financeTaxonomyId);
        p.Add("@AssignedToUserId", assignedToUserId > 0 ? assignedToUserId : (int?)null);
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

    public async Task<(IEnumerable<FinanceTask> Items, int TotalCount)> ListByAssigneeAsync(int userId, string? statusFilter, string? searchTerm, int page, int pageSize, bool scopeAll = false, string? assigneeUserIds = null,
        string? buIds = null, string? sectionIds = null, string? categoryNames = null, string? subCategoryNames = null)
        => await PagedTaskListAsync("usp_FinanceTask_ListByAssignee", userId, statusFilter, searchTerm, page, pageSize, scopeAll, assigneeUserIds, buIds, sectionIds, categoryNames, subCategoryNames);

    public async Task<(IEnumerable<FinanceTask> Items, int TotalCount)> ListByCreatorAsync(int userId, string? statusFilter, string? searchTerm, int page, int pageSize)
        => await PagedTaskListAsync("usp_FinanceTask_ListByCreator", userId, statusFilter, searchTerm, page, pageSize);

    // Report: all tasks across tickets, optional filters (assignee/status/date/search), paged.
    public async Task<(IEnumerable<FinanceTask> Items, int TotalCount)> ReportAsync(
        int? assigneeUserId, string? statusFilter, string? searchTerm, DateTime? createdFrom, DateTime? createdTo, int page, int pageSize,
        string? categoryNames = null, string? subCategoryNames = null)
    {
        using var connection = CreateConnection();
        var p = new DynamicParameters();
        p.Add("@AssigneeUserId", assigneeUserId);
        p.Add("@StatusFilter", string.IsNullOrWhiteSpace(statusFilter) ? null : statusFilter);
        p.Add("@CategoryNames", string.IsNullOrWhiteSpace(categoryNames) ? null : categoryNames);
        p.Add("@SubCategoryNames", string.IsNullOrWhiteSpace(subCategoryNames) ? null : subCategoryNames);
        p.Add("@SearchTerm", string.IsNullOrWhiteSpace(searchTerm) ? null : searchTerm);
        p.Add("@CreatedDateFrom", createdFrom);
        p.Add("@CreatedDateTo", createdTo);
        p.Add("@Page", page < 1 ? 1 : page);
        p.Add("@PageSize", pageSize < 1 ? 50 : pageSize);
        p.Add("@TotalCount", dbType: DbType.Int32, direction: ParameterDirection.Output);
        var items = await connection.QueryAsync<FinanceTask>("usp_FinanceTask_Report", p, commandType: CommandType.StoredProcedure);
        return (items, p.Get<int>("@TotalCount"));
    }

    public async Task<(IEnumerable<FinanceTask> Items, int TotalCount)> ApprovalHistoryAsync(
        int? approverUserId, string? decisionFilter, string? searchTerm, DateTime? from, DateTime? to, int page, int pageSize)
    {
        using var connection = CreateConnection();
        var p = new DynamicParameters();
        p.Add("@ApproverUserId", approverUserId);
        p.Add("@DecisionFilter", string.IsNullOrWhiteSpace(decisionFilter) ? null : decisionFilter);
        p.Add("@SearchTerm", string.IsNullOrWhiteSpace(searchTerm) ? null : searchTerm);
        p.Add("@CreatedDateFrom", from);
        p.Add("@CreatedDateTo", to);
        p.Add("@Page", page < 1 ? 1 : page);
        p.Add("@PageSize", pageSize < 1 ? 50 : pageSize);
        p.Add("@TotalCount", dbType: DbType.Int32, direction: ParameterDirection.Output);
        var items = await connection.QueryAsync<FinanceTask>("usp_FinanceApproval_History", p, commandType: CommandType.StoredProcedure);
        return (items, p.Get<int>("@TotalCount"));
    }

    private async Task<(IEnumerable<FinanceTask> Items, int TotalCount)> PagedTaskListAsync(
        string storedProcedure, int userId, string? statusFilter, string? searchTerm, int page, int pageSize, bool? scopeAll = null, string? assigneeUserIds = null,
        string? buIds = null, string? sectionIds = null, string? categoryNames = null, string? subCategoryNames = null)
    {
        using var connection = CreateConnection();
        var p = new DynamicParameters();
        p.Add("@UserId", userId);
        p.Add("@StatusFilter", string.IsNullOrWhiteSpace(statusFilter) ? null : statusFilter);
        p.Add("@SearchTerm", string.IsNullOrWhiteSpace(searchTerm) ? null : searchTerm);
        p.Add("@Page", page < 1 ? 1 : page);
        p.Add("@PageSize", pageSize < 1 ? 20 : pageSize);
        // Only usp_FinanceTask_ListByAssignee accepts these (ListByCreator does not).
        if (scopeAll.HasValue)
        {
            p.Add("@ScopeAll", scopeAll.Value);
            p.Add("@AssigneeUserIds", string.IsNullOrWhiteSpace(assigneeUserIds) ? null : assigneeUserIds);
            p.Add("@BuIds", string.IsNullOrWhiteSpace(buIds) ? null : buIds);
            p.Add("@SectionIds", string.IsNullOrWhiteSpace(sectionIds) ? null : sectionIds);
            p.Add("@CategoryNames", string.IsNullOrWhiteSpace(categoryNames) ? null : categoryNames);
            p.Add("@SubCategoryNames", string.IsNullOrWhiteSpace(subCategoryNames) ? null : subCategoryNames);
        }
        p.Add("@TotalCount", dbType: DbType.Int32, direction: ParameterDirection.Output);
        var items = await connection.QueryAsync<FinanceTask>(storedProcedure, p, commandType: CommandType.StoredProcedure);
        return (items, p.Get<int>("@TotalCount"));
    }

    public async Task<IEnumerable<FinanceTask>> ListPendingApprovalAsync(int approverUserId, bool isAdmin = false)
        => await QueryAsync<FinanceTask>("usp_FinanceTask_ListPendingApproval", new { ApproverUserId = approverUserId, IsAdmin = isAdmin });

    public async Task CompleteAsync(long taskId, int userId, string? remarks = null)
        => await ExecuteAsync("usp_FinanceTask_Complete", new { TaskId = taskId, UserId = userId, Remarks = remarks });

    public async Task ApproveAsync(long taskId, int approverUserId, bool approved, string? remarks, bool isAdmin = false)
        => await ExecuteAsync("usp_FinanceTask_Approve",
            new { TaskId = taskId, ApproverUserId = approverUserId, Approved = approved, Remarks = remarks, IsAdmin = isAdmin });

    public async Task UpdateStatusAsync(long taskId, string status, int? modifiedBy, string? onHoldReason = null)
        => await ExecuteAsync("usp_FinanceTask_UpdateStatus",
            new { TaskId = taskId, Status = status, ModifiedBy = modifiedBy, OnHoldReason = onHoldReason });

    public async Task SetOnHoldForEmailAsync(long taskId, int? userId)
        => await ExecuteAsync("usp_FinanceTask_SetOnHoldForEmail",
            new { TaskId = taskId, UserId = userId });

    public async Task<int> ParentHasOpenTasksAsync(long workOrderId)
    {
        using var connection = CreateConnection();
        var p = new DynamicParameters();
        p.Add("@WorkOrderId", workOrderId);
        p.Add("@OpenCount", dbType: DbType.Int32, direction: ParameterDirection.Output);
        await connection.ExecuteAsync("usp_FinanceTask_ParentHasOpenTasks", p, commandType: CommandType.StoredProcedure);
        return p.Get<int>("@OpenCount");
    }

    public async Task<IEnumerable<PredefinedTaskOption>> ListPredefinedOptionsAsync(long workOrderId)
        => await QueryAsync<PredefinedTaskOption>("usp_Finance_PredefinedTask_OptionsForTicket", new { WorkOrderId = workOrderId });

    public async Task<IEnumerable<PredefinedTaskOption>> ListAllPredefinedForTicketAsync(long workOrderId)
        => await QueryAsync<PredefinedTaskOption>("usp_Finance_PredefinedTask_AllForTicket", new { WorkOrderId = workOrderId });

    public async Task<long> SpawnPredefinedAsync(int predefinedTaskId, long workOrderId, int createdByUserId, string? description = null)
    {
        using var connection = CreateConnection();
        var p = new DynamicParameters();
        p.Add("@PredefinedTaskId", predefinedTaskId);
        p.Add("@ParentWorkOrderId", workOrderId);
        p.Add("@CreatedByUserId", createdByUserId);
        p.Add("@Description", string.IsNullOrWhiteSpace(description) ? null : description.Trim());
        p.Add("@NewTaskId", dbType: DbType.Int64, direction: ParameterDirection.Output);
        await connection.ExecuteAsync("usp_FinanceTask_SpawnPredefined", p, commandType: CommandType.StoredProcedure);
        return p.Get<long>("@NewTaskId");
    }

    public async Task<IEnumerable<AssignableUser>> ListAssignableUsersAsync()
        => await QueryAsync<AssignableUser>("usp_Finance_AssignableUsers", new { });

    public async Task ReassignAsync(long taskId, int newUserId, int modifiedBy, string? reason)
        => await ExecuteAsync("usp_FinanceTask_Reassign",
            new { TaskId = taskId, NewUserId = newUserId, ModifiedBy = modifiedBy, Reason = reason });

    public async Task ReassignApproverAsync(long taskId, int newApproverUserId, int? modifiedBy, string? reason)
        => await ExecuteAsync("usp_FinanceTask_ReassignApprover",
            new { TaskId = taskId, NewApproverUserId = newApproverUserId, ModifiedBy = modifiedBy, Reason = reason });

    public async Task CancelAsync(long taskId, int userId, string? reason)
        => await ExecuteAsync("usp_FinanceTask_Cancel",
            new { TaskId = taskId, UserId = userId, Reason = reason });

    public async Task InsertAttachmentAsync(long taskId, string fileName, string storedFileName, int? uploadedByUserId, string? attachmentType = null)
        => await ExecuteAsync("usp_FinanceTaskAttachment_Insert",
            new { TaskId = taskId, FileName = fileName, StoredFileName = storedFileName, UploadedByUserId = uploadedByUserId, AttachmentType = attachmentType });

    public async Task<IEnumerable<FinanceTaskAttachment>> ListAttachmentsAsync(long taskId)
        => await QueryAsync<FinanceTaskAttachment>("usp_FinanceTaskAttachment_ListByTask", new { TaskId = taskId });
}
