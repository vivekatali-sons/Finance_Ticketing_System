namespace TicketingSystem.API.Models.Entities;

public class RoleDefinition
{
    public int RoleId { get; set; }
    public string RoleName { get; set; } = string.Empty;
    public string? Description { get; set; }
    public bool IsActive { get; set; } = true;
    public DateTime? CreatedDate { get; set; }
    public string TicketScope { get; set; } = "all";
}
