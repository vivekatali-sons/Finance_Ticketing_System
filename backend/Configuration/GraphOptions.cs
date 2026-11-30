namespace TicketingSystem.API.Configuration;

// Microsoft Graph app credentials (same registration the poller uses). Used by the backend
// only for out-of-band ops that must work even when the poller is down: the poller-down /
// mailbox-full ALERT email, and the self-heal Sent-Items purge. ClientSecret comes from
// appsettings.Production.json (or the Graph__ClientSecret env var). Empty => alerting off.
public sealed class GraphOptions
{
    public const string SectionName = "Graph";
    public string TenantId { get; set; } = "";
    public string ClientId { get; set; } = "";
    public string ClientSecret { get; set; } = "";
    public string Mailbox { get; set; } = "";
    public bool IsConfigured =>
        !string.IsNullOrWhiteSpace(TenantId) && !string.IsNullOrWhiteSpace(ClientId)
        && !string.IsNullOrWhiteSpace(ClientSecret) && !string.IsNullOrWhiteSpace(Mailbox);
}
