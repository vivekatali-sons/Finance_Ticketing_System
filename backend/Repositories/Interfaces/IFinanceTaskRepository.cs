using TicketingSystem.API.Models.Entities;

namespace TicketingSystem.API.Repositories.Interfaces;

public interface IFinanceTaskRepository
{
    Task<long> CreateAsync(long parentWorkOrderId, string title, string? description,
        long? categoryId, long? subCategoryId, long? itemId, long? financeTaxonomyId,
        int? assignedToUserId, int createdByUserId, DateTime? dueDate, bool requiresApproval);

    Task<FinanceTask?> GetByIdAsync(long taskId);
    Task<IEnumerable<FinanceTask>> ListByTicketAsync(long workOrderId);
    Task<(IEnumerable<FinanceTask> Items, int TotalCount)> ListByAssigneeAsync(int userId, string? statusFilter, string? searchTerm, int page, int pageSize, bool scopeAll = false, string? assigneeUserIds = null,
        string? buIds = null, string? sectionIds = null, string? categoryNames = null, string? subCategoryNames = null);
    Task<(IEnumerable<FinanceTask> Items, int TotalCount)> ListByCreatorAsync(int userId, string? statusFilter, string? searchTerm, int page, int pageSize);
    Task<(IEnumerable<FinanceTask> Items, int TotalCount)> ReportAsync(int? assigneeUserId, string? statusFilter, string? searchTerm, DateTime? createdFrom, DateTime? createdTo, int page, int pageSize, string? categoryNames = null, string? subCategoryNames = null);
    Task<(IEnumerable<FinanceTask> Items, int TotalCount)> ApprovalHistoryAsync(int? approverUserId, string? decisionFilter, string? searchTerm, DateTime? from, DateTime? to, int page, int pageSize);
    Task<IEnumerable<FinanceTask>> ListPendingApprovalAsync(int approverUserId, bool isAdmin = false);
    Task CompleteAsync(long taskId, int userId, string? remarks = null);
    Task ApproveAsync(long taskId, int approverUserId, bool approved, string? remarks, bool isAdmin = false);
    Task UpdateStatusAsync(long taskId, string status, int? modifiedBy, string? onHoldReason = null);
    Task<int> ParentHasOpenTasksAsync(long workOrderId);
    // Put a task On Hold because an email was sent from it (awaiting reply). Pauses the
    // task SLA; the requester's reply resumes it via usp_FinanceSla_ResumeFromReply.
    Task SetOnHoldForEmailAsync(long taskId, int? userId);

    // Predefined tasks: optional ones offered for one-click add on a ticket,
    // and the spawn that creates one from its template (own pool/SLA).
    Task<IEnumerable<PredefinedTaskOption>> ListPredefinedOptionsAsync(long workOrderId);
    // Every task configured for the ticket's item (Add Task modal) — unfiltered.
    Task<IEnumerable<PredefinedTaskOption>> ListAllPredefinedForTicketAsync(long workOrderId);
    Task<long> SpawnPredefinedAsync(int predefinedTaskId, long workOrderId, int createdByUserId, string? description = null);

    // Reassignment / cancellation (with reason). Reassign also recalculates SLA.
    Task<IEnumerable<AssignableUser>> ListAssignableUsersAsync();
    Task ReassignAsync(long taskId, int newUserId, int modifiedBy, string? reason);
    Task ReassignApproverAsync(long taskId, int newApproverUserId, int? modifiedBy, string? reason);
    Task CancelAsync(long taskId, int userId, string? reason);

    Task InsertAttachmentAsync(long taskId, string fileName, string storedFileName, int? uploadedByUserId, string? attachmentType = null);
    Task<IEnumerable<FinanceTaskAttachment>> ListAttachmentsAsync(long taskId);
}
