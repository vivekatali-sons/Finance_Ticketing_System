namespace Finance.GraphPoller.Configuration;

/// <summary>
/// Bound from the "MailboxCleanup" section. DAILY purge of old Sent Items so the
/// fss@ mailbox never fills up again (a full mailbox blocks Graph delta sync AND
/// sendMail with ErrorQuotaExceeded — the whole email outage). Runs once a day at
/// a configured local time (default 00:00 midnight) and permanent-deletes Sent Items
/// older than RetentionDays (straight to Recoverable Items, so the primary quota is
/// freed; admin-recoverable for the retention window).
/// </summary>
public sealed class MailboxCleanupOptions
{
    public const string SectionName = "MailboxCleanup";

    /// <summary>Run the daily Sent-Items cleanup. Default true.</summary>
    public bool Enabled { get; set; } = true;

    /// <summary>Local hour (24h) to run. Default 0 = 00:00 midnight.</summary>
    public int HourLocal { get; set; } = 0;

    /// <summary>Local minute to run. Default 0.</summary>
    public int MinuteLocal { get; set; } = 0;

    /// <summary>Delete Sent Items older than this many days (keep recent for reference). Default 2.</summary>
    public int RetentionDays { get; set; } = 2;

    /// <summary>Safety cap on deletions per run. Default 200000.</summary>
    public int MaxPerRun { get; set; } = 200000;

    /// <summary>Well-known folder to clean. Default sentitems.</summary>
    public string Folder { get; set; } = "sentitems";
}
