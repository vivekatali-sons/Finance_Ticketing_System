using TicketingSystem.API.Models.Entities;

namespace TicketingSystem.API.Repositories.Interfaces;

public interface IApprovalRepository
{
    Task<long> CreateAsync(long workOrderId, long approverId, string approverEmail, string approverName, int sequence, string emailBody, long createdBy);
    Task<IEnumerable<Approval>> GetByWorkOrderIdAsync(long workOrderId);
    Task<ApprovalUpdateResult?> UpdateStatusAsync(long approvalId, string status, string? comments);
    Task<EmailFormat?> GetEmailFormatByTypeAsync(string formatType);
    Task<IEnumerable<EmailFormat>> GetAllEmailFormatsAsync();
}
