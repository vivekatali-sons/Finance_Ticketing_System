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
    // Finance universal taxonomy leaf (the chosen Item). When set, SLA + due
    // date derive from Finance_Taxonomy; Category/Sub-Category are inherited
    // from the parent ticket on the client.
    public long? FinanceTaxonomyId { get; set; }
    // Optional: when null, the create SP auto-assigns by round-robin from the
    // item's pool (final fallback Ahmad/Jeanar).
    public int? AssignedToUserId { get; set; }
    public DateTime? DueDate { get; set; }
    // First task on a ticket always requires approval (forced server-side);
    // sub-tasks set this via the checkbox.
    public bool RequiresApproval { get; set; }
}

public class UpdateTaskStatusRequest
{
    public string Status { get; set; } = string.Empty;
    // Mandatory when Status == "On Hold" (enforced by the SP + the hold modal).
    public string? Reason { get; set; }
}

public class ApproveTaskRequest
{
    public bool Approved { get; set; }
    public string? Remarks { get; set; }
}

public class ReassignTaskRequest
{
    public int AssignedToUserId { get; set; }
    public string? Reason { get; set; }
}

public class CancelTaskRequest
{
    public string? Reason { get; set; }
}

public class CompleteTaskRequest
{
    public string? Remarks { get; set; }
}

// Optional remarks/comments attached when one-click adding a predefined task.
public class AddPredefinedTaskRequest
{
    public string? Remarks { get; set; }
}

public class FinanceTaskListResponse
{
    public List<Entities.FinanceTask> Items { get; set; } = new();
    public int TotalCount { get; set; }
    public int Page { get; set; }
    public int PageSize { get; set; }
    public int TotalPages => PageSize > 0 ? (int)System.Math.Ceiling((double)TotalCount / PageSize) : 0;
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
