using TicketingSystem.API.Models.Entities;
using TicketingSystem.API.Models.DTOs;

namespace TicketingSystem.API.Repositories.Interfaces;

public interface IApprovalRepository
{
    Task<long> CreateAsync(long workOrderId, long approverId, string approverEmail, string approverName, int sequence, string emailBody, long createdBy);
    Task<IEnumerable<Approval>> GetByWorkOrderIdAsync(long workOrderId);
    Task<IEnumerable<PendingTicketApproval>> ListPendingForUserAsync(long userId, bool scopeAll = false);
    Task ReassignApproverAsync(long approvalId, int newApproverUserId, long? modifiedBy, string? reason);
    Task OnSendForApprovalAsync(long workOrderId, long? createdByUserId, string? approverName);
    Task ResumeAfterApprovalAsync(long workOrderId, long? modifiedBy);
    Task<ApprovalUpdateResult?> UpdateStatusAsync(long approvalId, string status, string? comments);
    Task<EmailFormat?> GetEmailFormatByTypeAsync(string formatType);
    Task<IEnumerable<EmailFormat>> GetAllEmailFormatsAsync();
}
