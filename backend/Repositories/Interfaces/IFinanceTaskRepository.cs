using TicketingSystem.API.Models.Entities;

namespace TicketingSystem.API.Repositories.Interfaces;

public interface IFinanceTaskRepository
{
    Task<long> CreateAsync(long parentWorkOrderId, string title, string? description,
        long? categoryId, long? subCategoryId, long? itemId,
        int assignedToUserId, int createdByUserId, DateTime? dueDate);

    Task<FinanceTask?> GetByIdAsync(long taskId);
    Task<IEnumerable<FinanceTask>> ListByTicketAsync(long workOrderId);
    Task<IEnumerable<FinanceTask>> ListByAssigneeAsync(int userId, string? statusFilter = null);
    Task<IEnumerable<FinanceTask>> ListByCreatorAsync(int userId, string? statusFilter = null);
    Task UpdateStatusAsync(long taskId, string status, int? modifiedBy);
    Task<int> ParentHasOpenTasksAsync(long workOrderId);

    Task InsertAttachmentAsync(long taskId, string fileName, string storedFileName, int? uploadedByUserId);
    Task<IEnumerable<FinanceTaskAttachment>> ListAttachmentsAsync(long taskId);
}
