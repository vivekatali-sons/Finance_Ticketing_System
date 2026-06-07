namespace TicketingSystem.API.Models.Entities;

public class Permission
{
    public int PermissionId { get; set; }
    public string PermissionKey { get; set; } = string.Empty;
    public string Module { get; set; } = string.Empty;
    public string DisplayName { get; set; } = string.Empty;
    public int DisplayOrder { get; set; }
}
