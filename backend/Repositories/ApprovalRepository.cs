using TicketingSystem.API.Configuration;
using TicketingSystem.API.Models.Entities;
using TicketingSystem.API.Repositories.Interfaces;
using Dapper;
using System.Data;

namespace TicketingSystem.API.Repositories;

public class ApprovalRepository : BaseRepository, IApprovalRepository
{
    public ApprovalRepository(DatabaseSettings dbSettings) : base(dbSettings) { }

    public async Task<long> CreateAsync(long workOrderId, long approverId, string approverEmail, string approverName, int sequence, string emailBody, long createdBy)
    {
        var parameters = new DynamicParameters();
        parameters.Add("@WorkOrderId", workOrderId);
        parameters.Add("@ApproverId", approverId);
        parameters.Add("@ApproverEmail", approverEmail);
        parameters.Add("@ApproverName", approverName);
        parameters.Add("@Sequence", sequence);
        parameters.Add("@EmailBody", emailBody);
        parameters.Add("@CreatedBy", createdBy);
        parameters.Add("@ApprovalId", dbType: DbType.Int64, direction: ParameterDirection.Output);

        var result = await QueryFirstOrDefaultAsync<ApprovalCreateResult>(
            "usp_Approval_Create",
            parameters,
            commandTimeout: 120
        );

        return result?.ApprovalId ?? 0;
    }

    public async Task<IEnumerable<Approval>> GetByWorkOrderIdAsync(long workOrderId)
    {
        return await QueryAsync<Approval>(
            "usp_Approval_GetByWorkOrderId",
            new { WorkOrderId = workOrderId }
        );
    }

    public async Task<IEnumerable<TicketingSystem.API.Models.DTOs.PendingTicketApproval>> ListPendingForUserAsync(long userId, bool scopeAll = false)
    {
        return await QueryAsync<TicketingSystem.API.Models.DTOs.PendingTicketApproval>(
            "usp_Approval_ListPendingForUser", new { UserId = userId, ScopeAll = scopeAll });
    }

    public async Task ReassignApproverAsync(long approvalId, int newApproverUserId, long? modifiedBy, string? reason)
        => await ExecuteAsync("usp_Approval_ReassignApprover",
            new { ApprovalId = approvalId, NewApproverUserId = newApproverUserId, ModifiedBy = modifiedBy, Reason = reason });

    public async Task OnSendForApprovalAsync(long workOrderId, long? createdByUserId, string? approverName)
    {
        await ExecuteAsync("usp_Approval_OnSendForApproval",
            new { WorkOrderId = workOrderId, CreatedByUserId = createdByUserId, ApproverName = approverName });
    }

    public async Task ResumeAfterApprovalAsync(long workOrderId, long? modifiedBy)
    {
        await ExecuteAsync("usp_Approval_ResumeAfterApproval",
            new { WorkOrderId = workOrderId, ModifiedBy = modifiedBy });
    }

    public async Task<ApprovalUpdateResult?> UpdateStatusAsync(long approvalId, string status, string? comments)
    {
        return await QueryFirstOrDefaultAsync<ApprovalUpdateResult>(
            "usp_Approval_UpdateStatus",
            new { ApprovalId = approvalId, Status = status, Comments = comments }
        );
    }

    public async Task<EmailFormat?> GetEmailFormatByTypeAsync(string formatType)
    {
        return await QueryFirstOrDefaultAsync<EmailFormat>(
            "usp_EmailFormat_GetByType",
            new { FormatType = formatType }
        );
    }

    public async Task<IEnumerable<EmailFormat>> GetAllEmailFormatsAsync()
    {
        return await QueryAsync<EmailFormat>("usp_EmailFormat_GetAll", new { });
    }
}
