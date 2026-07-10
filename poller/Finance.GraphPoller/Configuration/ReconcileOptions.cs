namespace Finance.GraphPoller.Configuration;

/// <summary>Bound from the "Reconcile" section of appsettings.json.</summary>
public sealed class ReconcileOptions
{
    public const string SectionName = "Reconcile";

    /// <summary>Run the daily all-folders reconcile sweep. Default true.</summary>
    public bool Enabled { get; set; } = true;

    /// <summary>Local hour of day to run, 24h clock. Default 18 = 6:00 PM.</summary>
    public int HourLocal { get; set; } = 18;

    /// <summary>Local minute of the hour to run. Default 0.</summary>
    public int MinuteLocal { get; set; } = 0;

    /// <summary>
    /// Days of mail to re-scan each run. Overlap is deduped by messageId, so a
    /// value &gt; 1 simply buys safety against a skipped run. Default 2.
    /// </summary>
    public int LookbackDays { get; set; } = 2;
}
