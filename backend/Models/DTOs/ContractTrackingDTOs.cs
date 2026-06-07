namespace TicketingSystem.API.Models.DTOs;

public class ContractTrackingItem
{
    public long WorkOrderId { get; set; }
    public string? Title { get; set; }
    public string? RequesterName { get; set; }
    public DateTime CreatedDate { get; set; }
    public DateTime? DueDate { get; set; }
    public string? TicketStatus { get; set; }
    public string? Priority { get; set; }
    public string? Category { get; set; }
    public string? TechnicianName { get; set; }
    public long? TechnicianId { get; set; }
    public DateTime? FirstActionDate { get; set; }
    public double? ResponseTimeDays { get; set; }
    public DateTime? LastActionDate { get; set; }
    public DateTime? DateClosed { get; set; }
    public double? ResolutionTimeDays { get; set; }
    public string? InternalNotes { get; set; }
    public string? ReviewComments { get; set; }
    public bool IsOverdue { get; set; }
}
