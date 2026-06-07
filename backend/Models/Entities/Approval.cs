namespace TicketingSystem.API.Models.Entities;

public class Approval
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
    public long? CreatedBy { get; set; }
    public DateTime? CreatedOn { get; set; }
    public bool IsActive { get; set; }
    public bool IsCurrentApprover { get; set; }
}

public class ApprovalCreateResult
{
    public long ApprovalId { get; set; }
}

public class ApprovalUpdateResult
{
    public long ApprovalId { get; set; }
    public long WorkOrderId { get; set; }
    public string? Status { get; set; }
    public int RemainingApprovals { get; set; }
    public string? ApprovalResult { get; set; }
}

public class EmailFormat
{
    public long EmailFormatId { get; set; }
    public string? FormatType { get; set; }
    public string? EmailSubject { get; set; }
    public string? EmailBody { get; set; }
    public bool IsActive { get; set; }
}
