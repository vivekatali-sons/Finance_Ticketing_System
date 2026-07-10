namespace TicketingSystem.API.Models.DTOs;

public class ApprovalDTO
{
    public long ApprovalId { get; set; }
    public long WorkOrderId { get; set; }
    public long ApproverId { get; set; }
    public string? ApproverEmail { get; set; }
    public string? ApproverName { get; set; }
    public int Sequence { get; set; }
    public string? Status { get; set; }
    public string? EmailBody { get; set; }
    public string? ApproverComments { get; set; }
    public DateTime? ActionDate { get; set; }
    public DateTime? CreatedOn { get; set; }
    public bool IsCurrentApprover { get; set; }
}

public class CreateApprovalRequest
{
    public long WorkOrderId { get; set; }
    public List<ApproverItem> Approvers { get; set; } = new();
    public string? EmailBody { get; set; }
    public string? EmailSubject { get; set; }
    // Stored paths (AttachmentDTO.AttachmentPath) of ticket attachments to include
    // with the approval email. Resolved to disk + shipped via the Graph outbox.
    public List<string>? AttachmentPaths { get; set; }
}

public class ApproverItem
{
    public long ApproverId { get; set; }
    public string? ApproverEmail { get; set; }
    public string? ApproverName { get; set; }
    public int Sequence { get; set; }
}

public class UpdateApprovalStatusRequest
{
    public string Status { get; set; } = string.Empty;
    public string? Comments { get; set; }
}

public class ApprovalStatusUpdateResult
{
    public long ApprovalId { get; set; }
    public long WorkOrderId { get; set; }
    public string? Status { get; set; }
    public int RemainingApprovals { get; set; }
    public string? ApprovalResult { get; set; }
}

public class EmailFormatDTO
{
    public long EmailFormatId { get; set; }
    public string? FormatType { get; set; }
    public string? EmailSubject { get; set; }
    public string? EmailBody { get; set; }
}

public class ApprovalSummary
{
    public int TotalApprovers { get; set; }
    public int ApprovedCount { get; set; }
    public int PendingCount { get; set; }
    public int RejectedCount { get; set; }
    public string? OverallStatus { get; set; }
    public List<ApprovalDTO> Approvals { get; set; } = new();
}

// One pending ticket-level approval awaiting the current user (My Approvals).
public class PendingTicketApproval
{
    public long ApprovalId { get; set; }
    public long WorkOrderId { get; set; }
    public string? TicketTitle { get; set; }
    public int Sequence { get; set; }
    public string? ApproverName { get; set; }
    public string? ApproverEmail { get; set; }
    public DateTime? CreatedOn { get; set; }
    public string? RequesterName { get; set; }
    public DateTime? DueDate { get; set; }
    public string? CategoryName { get; set; }
    // WHO the underlying ticket is assigned to (its technician) | admin "All Approvals".
    public string? AssignedToName { get; set; }
}
