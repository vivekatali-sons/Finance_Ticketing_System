namespace Finance.GraphPoller.Configuration;

/// <summary>
/// Bound from the "Sla" section of appsettings.json. Controls the SlaWarningWorker,
/// which periodically calls usp_FinanceSla_DispatchWarnings to queue staged
/// "due soon" reminder emails to ticket assignees as their DUEBYTIME approaches.
/// The warning STAGES themselves (4h / 2h / 1h / 30m) are data, held in
/// Finance_SlaWarningThreshold — change them there, no redeploy.
/// </summary>
public sealed class SlaOptions
{
    public const string SectionName = "Sla";

    /// <summary>Master on/off switch. Set false to stop SLA reminders on a box.</summary>
    public bool Enabled { get; set; } = true;

    /// <summary>
    /// How often the worker sweeps for tickets that have crossed a warning stage.
    /// 300s (5 min) gives reminders that land within a few minutes of each stage
    /// boundary without hammering the DB. The 30-minute stage is the tightest, so
    /// keep this comfortably below 30 min.
    /// </summary>
    public int IntervalSeconds { get; set; } = 300;

    /// <summary>
    /// Base URL of the Finance frontend, used to build the "View ticket" link in
    /// the reminder email. Overridable via Sla__FrontendBaseUrl in prod.
    /// </summary>
    public string FrontendBaseUrl { get; set; } = "https://fss.ali-sons.com";
}
