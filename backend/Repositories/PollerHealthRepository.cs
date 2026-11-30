using TicketingSystem.API.Configuration;

namespace TicketingSystem.API.Repositories;

public sealed class PollerSignals
{
    public DateTime? LastTickAt { get; set; }
    public int QueueDepth { get; set; }
    public DateTime? LastSendAt { get; set; }
    public int RecentQuotaFailures { get; set; }
}

public sealed class PollerHealthStatus
{
    public string? PrevStatus { get; set; }
    public DateTime? PrevIncidentStartAt { get; set; }
    public DateTime? LastAlertAt { get; set; }
    public DateTime? LastHealthyAt { get; set; }
}

public interface IPollerHealthRepository
{
    Task<PollerSignals> GetSignalsAsync();
    Task<PollerHealthStatus> GetStatusAsync();
    Task RecordAsync(string status, bool pollerUp, bool mailboxSendable, int? queueDepth,
        DateTime? lastTickAt, DateTime? lastSendAt, string? detail, bool alertSent, DateTime? incidentStartAt);
}

public sealed class PollerHealthRepository : BaseRepository, IPollerHealthRepository
{
    public PollerHealthRepository(DatabaseSettings dbSettings) : base(dbSettings) { }

    public async Task<PollerSignals> GetSignalsAsync()
        => (await QueryAsync<PollerSignals>("usp_FinancePollerHealth_Signals")).FirstOrDefault() ?? new PollerSignals();

    public async Task<PollerHealthStatus> GetStatusAsync()
        => (await QueryAsync<PollerHealthStatus>("usp_FinancePollerHealth_Status")).FirstOrDefault() ?? new PollerHealthStatus();

    public async Task RecordAsync(string status, bool pollerUp, bool mailboxSendable, int? queueDepth,
        DateTime? lastTickAt, DateTime? lastSendAt, string? detail, bool alertSent, DateTime? incidentStartAt)
        => await ExecuteAsync("usp_FinancePollerHealth_Record", new
        {
            Status = status, PollerUp = pollerUp, MailboxSendable = mailboxSendable, QueueDepth = queueDepth,
            LastTickAt = lastTickAt, LastSendAt = lastSendAt, Detail = detail, AlertSent = alertSent, IncidentStartAt = incidentStartAt,
        });
}
