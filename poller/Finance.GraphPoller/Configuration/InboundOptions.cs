namespace Finance.GraphPoller.Configuration;

/// <summary>
/// Bound from the "Inbound" section of appsettings.json. Controls what happens
/// when an INTERNAL (@ali-sons.com) sender emails the finance mailbox to raise a
/// NEW request: instead of creating an Unassigned ticket, the poller emails them
/// back pointing to the FSS portal (staff raise tickets in the app, not by email).
///
/// Only affects NEW-request emails from internal senders. Replies to an existing
/// ticket (subject carries [FIN-&lt;id&gt;]) still thread normally, and EXTERNAL
/// vendors still create tickets by email — both unchanged.
/// </summary>
public sealed class InboundOptions
{
    public const string SectionName = "Inbound";

    /// <summary>Master switch for the "please use the portal" auto-reply to internal senders.</summary>
    public bool PortalReplyEnabled { get; set; } = true;

    /// <summary>
    /// Domains treated as internal staff. A NEW-request email from any of these gets
    /// the portal reply instead of a ticket (unless the exact address is whitelisted).
    /// </summary>
    public string[] InternalDomains { get; set; } = new[] { "ali-sons.com" };

    /// <summary>
    /// Exceptions: exact addresses that MAY still create tickets by email even though
    /// their domain is internal (e.g. service accounts, forwarders, specific staff).
    /// </summary>
    public string[] Whitelist { get; set; } = System.Array.Empty<string>();

    /// <summary>Portal URL shown in the reply (defaults to the prod FSS portal).</summary>
    public string PortalUrl { get; set; } = "https://fss.ali-sons.com";
}
