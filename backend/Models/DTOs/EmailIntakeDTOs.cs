namespace TicketingSystem.API.Models.DTOs;

// One block/allow rule for who may create tickets by email.
public class EmailSenderRuleDTO
{
    public int Id { get; set; }
    public string RuleType { get; set; } = "";   // "block" | "allow"
    public string Pattern { get; set; } = "";     // a domain (ali-sons.com) or exact address (vivek@ali-sons.com)
    public bool IsActive { get; set; }
    public DateTime CreatedDate { get; set; }
}

// Settings row (first result set of usp_EmailIntake_Get).
public class EmailIntakeSettingsRow
{
    public string Policy { get; set; } = "all";           // all | external | internal
    public string InternalDomains { get; set; } = "";      // comma-separated
}

// Full payload the Email Intake tab loads.
public class EmailIntakeDTO
{
    public string Policy { get; set; } = "all";
    public string InternalDomains { get; set; } = "";
    public List<EmailSenderRuleDTO> Rules { get; set; } = new();
}

public class SaveEmailIntakeSettingsRequest
{
    public string Policy { get; set; } = "all";
    public string InternalDomains { get; set; } = "";
}

public class AddEmailSenderRuleRequest
{
    public string RuleType { get; set; } = "";
    public string Pattern { get; set; } = "";
}
