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

    public int AssignedToUserId { get; set; }
    public string? AssignedToName { get; set; }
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
}
