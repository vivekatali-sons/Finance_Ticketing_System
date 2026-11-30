namespace TicketingSystem.API.Configuration;

// Backend watchdog over the Finance Graph poller + the fss@ mailbox. Detects a stale poller
// heartbeat (poller down) and recent outbound quota failures (mailbox full), logs every check
// to Finance_PollerHealthLog, and emails the recipients once/day while unhealthy — self-healing
// a full mailbox by purging old Sent Items first so the alert can actually go out.
public sealed class PollerMonitorOptions
{
    public const string SectionName = "PollerMonitor";

    public bool Enabled { get; set; } = true;
    // How often to check. Default 3 minutes (user asked for 1-5).
    public int IntervalMinutes { get; set; } = 3;
    // Heartbeat older than this => poller considered DOWN. Poller ticks every ~10s.
    public int HeartbeatStaleMinutes { get; set; } = 10;
    // Re-send the alert at most once per this many hours while the incident persists.
    public int AlertEveryHours { get; set; } = 24;
    // Who gets the alerts (from config; empty default so config replaces cleanly, not appends).
    public string[] AlertRecipients { get; set; } = Array.Empty<string>();
    // On mailbox-full, auto-purge Sent Items to free quota so the alert (and real mail) can send.
    public bool PurgeOnMailboxFull { get; set; } = true;
    // Max Sent Items to purge per check when self-healing.
    public int PurgeChunk { get; set; } = 8000;
}
