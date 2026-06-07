using TicketingSystem.API.Models.DTOs;

namespace TicketingSystem.API.Services.Interfaces;

public interface IApprovalService
{
    Task<ApprovalSummary> GetByWorkOrderIdAsync(long workOrderId);
    Task<bool> CreateApprovalsAsync(CreateApprovalRequest request, long createdBy);
    Task<ApprovalStatusUpdateResult?> UpdateStatusAsync(long approvalId, UpdateApprovalStatusRequest request, long? actionByUserId = null);
    Task<IEnumerable<EmailFormatDTO>> GetEmailFormatsAsync();
    Task<EmailFormatDTO?> GetEmailFormatByTypeAsync(string formatType);
}
