namespace TicketingSystem.API.Models.Entities;

// Persistence shape for Finance_TicketTasks. The SPs return this exact shape
// (column aliases match), so Dapper hydrates it directly without mapping.
public class FinanceTask
{
    public long TaskId { get; set; }
    public long ParentWorkOrderId { get; set; }
    public string? ParentTicketTitle { get; set; }
    public string Title { get; set; } = string.Empty;
    public string? Description { get; set; }

    public long? CategoryId { get; set; }
    public string? CategoryName { get; set; }
    public long? SubCategoryId { get; set; }
    public string? SubCategoryName { get; set; }
    public long? ItemId { get; set; }
    public string? ItemName { get; set; }
    public long? FinanceTaxonomyId { get; set; }

    public int AssignedToUserId { get; set; }
    public string? AssignedToName { get; set; }
    public string? AssignedToRole { get; set; }   // assignee's role/designation (for the completion panel)
    public string? AssignedToEmail { get; set; }

    public int CreatedByUserId { get; set; }
    public string? CreatedByName { get; set; }

    public string Status { get; set; } = "Pending";
    public DateTime? DueDate { get; set; }
    public string? SlaText { get; set; }

    public DateTime CreatedDate { get; set; }
    public DateTime? ModifiedDate { get; set; }
    public DateTime? CompletedDate { get; set; }

    public bool IsOverdue { get; set; }

    // Parent ticket's Business Unit + Section (for the My Tasks table).
    public string? BusinessUnitName { get; set; }
    public string? BuCode { get; set; }
    public string? SectionName { get; set; }
    public string? SectionCode { get; set; }

    // Imported mandatory tasks (e.g. Vendor Reconciliation) cannot be cancelled.
    public bool IsMandatory { get; set; }

    // Approval workflow
    public bool RequiresApproval { get; set; }
    public string? ApprovalStatus { get; set; }   // null | Pending | Approved | Rejected
    public int? ApproverUserId { get; set; }
    public string? ApproverName { get; set; }
    public string? ApproverRole { get; set; }   // approver's role/designation (for the signed-copy panel)
    public string? ApprovalRemarks { get; set; }
    public DateTime? ApprovalDate { get; set; }
    public string? CompletionRemarks { get; set; }

    // Rework tracking: set when a task is completed again after having been rejected
    // (reject -> rework -> re-approve). Surfaced in the task/approval reports.
    public bool WasReworked { get; set; }
    public int ReworkCount { get; set; }
}

public class FinanceTaskAttachment
{
    public long AttachmentId { get; set; }
    public long TaskId { get; set; }
    public string FileName { get; set; } = string.Empty;
    public string StoredFileName { get; set; } = string.Empty;
    public int? UploadedByUserId { get; set; }
    public string? UploadedByName { get; set; }
    public DateTime UploadedDate { get; set; }
    /// <summary>'Completion' (assignee evidence) or 'Approval' (approver's signed copy).</summary>
    public string? AttachmentType { get; set; }
}
