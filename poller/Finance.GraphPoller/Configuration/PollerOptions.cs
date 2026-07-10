namespace Finance.GraphPoller.Configuration;

/// <summary>Bound from the "Poller" section of appsettings.json.</summary>
public sealed class PollerOptions
{
    public const string SectionName = "Poller";

    public int IntervalSeconds { get; set; } = 30;
    public int BatchSize       { get; set; } = 50;

    /// <summary>
    /// Use the Microsoft Graph delta-query ingestion path: Graph tracks mailbox
    /// changes server-side and returns a deltaLink cursor, so ingestion never
    /// depends on receivedDateTime precision or a watermark jumping past an
    /// unprocessed message. Defaults to true.
    /// </summary>
    public bool UseDeltaQuery { get; set; } = true;

    /// <summary>
    /// Comma-separated list of email domains allowed to thread replies in.
    /// Empty / null = open (any domain). Senders not in this list have their
    /// message marked read and skipped (logged as skipped_domain). Example:
    /// "ali-sons.com".
    /// </summary>
    public string? AllowedSenderDomains { get; set; }
}
