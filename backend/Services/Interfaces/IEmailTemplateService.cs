namespace TicketingSystem.API.Services.Interfaces;

public interface IEmailTemplateService
{
    /// <summary>
    /// Renders the DB-stored template for <paramref name="templateKey"/> by
    /// substituting {{tokens}} into its subject + body. Falls back to a built-in
    /// template if the DB has none. Returns (subject, htmlBody).
    /// </summary>
    Task<(string Subject, string Body)> RenderAsync(string templateKey, IReadOnlyDictionary<string, string?> tokens);
}
