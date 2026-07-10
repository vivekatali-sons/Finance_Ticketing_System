namespace Finance.GraphPoller.Configuration;

/// <summary>
/// Bound from the "Outbox" section of appsettings.json. Controls how the
/// OutboxWorker drains queued emails from Finance_EmailOutbox and sends them
/// through Microsoft Graph sendMail.
/// </summary>
public sealed class OutboxOptions
{
    public const string SectionName = "Outbox";

    /// <summary>Master on/off switch. Set false to stop the worker on a box.</summary>
    public bool Enabled         { get; set; } = true;

    /// <summary>How often the worker wakes up to drain queued rows.</summary>
    public int  IntervalSeconds { get; set; } = 10;

    /// <summary>How many rows one tick claims via usp_FinanceOutbox_FetchPending.</summary>
    public int  BatchSize       { get; set; } = 25;

    /// <summary>
    /// Rows stuck in status='sending' longer than this are flipped back to
    /// 'queued' by usp_FinanceOutbox_RequeueStuck. Covers the crash-mid-send case.
    /// </summary>
    public int  StuckSeconds    { get; set; } = 60;

    /// <summary>After N failed delivery attempts we stop retrying a row.</summary>
    public int  MaxRetryCount   { get; set; } = 3;
}
