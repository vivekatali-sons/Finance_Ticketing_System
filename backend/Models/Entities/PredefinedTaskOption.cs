namespace TicketingSystem.API.Models.Entities;

// A predefined task offered for a ticket's taxonomy node. Mandatory ones
// auto-spawn on ticket creation; optional ones are offered for one-click add.
public class PredefinedTaskOption
{
    public int PredefinedTaskId { get; set; }
    public string TaskName { get; set; } = string.Empty;
    public bool IsMandatory { get; set; }
    public string? SlaText { get; set; }
    public int SlaDays { get; set; }
    public string? Priority { get; set; }
    public string? AttachmentsHint { get; set; }
}
