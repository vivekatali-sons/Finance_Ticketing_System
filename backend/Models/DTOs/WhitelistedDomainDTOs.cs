namespace TicketingSystem.API.Models.DTOs;

public class WhitelistedDomainDTO
{
    public int DomainId { get; set; }
    public string Domain { get; set; } = string.Empty;
    public bool IsActive { get; set; }
    public DateTime CreatedDate { get; set; }
}

public class CreateWhitelistedDomainRequest
{
    public string Domain { get; set; } = string.Empty;
}
