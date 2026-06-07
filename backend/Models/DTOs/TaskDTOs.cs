namespace TicketingSystem.API.Models.DTOs;

// Wire-shape DTOs for the Finance Tasks feature. Mirrors the entity shape
// so the controllers can return entities as-is via Dapper (no extra mapping).

public class CreateTaskRequest
{
    public long ParentWorkOrderId { get; set; }
    public string Title { get; set; } = string.Empty;
    public string? Description { get; set; }
    public long? CategoryId { get; set; }
    public long? SubCategoryId { get; set; }
    public long? ItemId { get; set; }
    public int AssignedToUserId { get; set; }
    public DateTime? DueDate { get; set; }
}

public class UpdateTaskStatusRequest
{
    public string Status { get; set; } = string.Empty;
}

public class TaskDetailDTO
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
