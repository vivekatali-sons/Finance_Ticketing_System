namespace Finance.GraphPoller.Configuration;

/// <summary>
/// Bound from the "Graph" section of appsettings.json (env vars override, e.g.
/// Graph__ClientSecret). Represents the Azure AD app registration the poller
/// uses to talk to Microsoft Graph via the client-credentials flow.
///
/// The app registration needs Microsoft Graph APPLICATION permissions
/// Mail.Read + Mail.ReadWrite (inbound poll + mark-read) AND Mail.Send
/// (outbound), all admin-consented. The Mailbox must be an Exchange Online
/// (M365) mailbox — Graph cannot reach an on-prem mailbox.
/// </summary>
public sealed class GraphOptions
{
    public const string SectionName = "Graph";

    public string TenantId     { get; set; } = "";
    public string ClientId     { get; set; } = "";
    public string ClientSecret { get; set; } = "";
    public string Mailbox      { get; set; } = "";
}
