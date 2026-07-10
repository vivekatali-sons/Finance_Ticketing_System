namespace TicketingSystem.API.Models.Entities;

// A user that a task can be (re)assigned to.
public class AssignableUser
{
    public int UserId { get; set; }
    public string FullName { get; set; } = string.Empty;
    public string? Email { get; set; }
}
