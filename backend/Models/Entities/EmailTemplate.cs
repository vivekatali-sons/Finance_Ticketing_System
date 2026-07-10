namespace TicketingSystem.API.Models.Entities;

// One editable email template (Finance_EmailTemplate), keyed by category.
public class EmailTemplate
{
    public string TemplateKey { get; set; } = string.Empty;
    public string Subject { get; set; } = string.Empty;
    public string BodyHtml { get; set; } = string.Empty;
}
