using Dapper;
using Microsoft.Extensions.Logging;
using Finance.GraphPoller.Infrastructure;
using System.Data;
using System.Globalization;

namespace Finance.GraphPoller.Persistence;

/// <summary>
/// Key/value runtime store for the poller. All access goes through
/// <c>usp_FinancePoller_GetState</c> / <c>usp_FinancePoller_SetState</c> — no
/// inline SQL. Table + procs are defined in database/sp_financepoller.sql.
/// </summary>
public sealed class PollerStateRepository
{
    private readonly SqlConnectionFactory _connections;
    private readonly ILogger<PollerStateRepository> _log;

    public const string KeyLastPolled    = "finance.lastPolledAt";
    public const string KeyTickHeartbeat = "finance.lastTickAt";
    // Microsoft Graph delta-query cursor (full deltaLink/nextLink URL).
    public const string KeyDeltaLink      = "finance.deltaLink";

    public PollerStateRepository(SqlConnectionFactory connections, ILogger<PollerStateRepository> log)
    {
        _connections = connections;
        _log = log;
    }

    public async Task<DateTimeOffset> InitLastPolledIfMissingAsync(CancellationToken ct)
    {
        var existing = await GetAsync(KeyLastPolled, ct);
        if (existing != null
            && DateTimeOffset.TryParse(existing, CultureInfo.InvariantCulture, DateTimeStyles.RoundtripKind, out var parsed))
        {
            return parsed;
        }

        var now = DateTimeOffset.UtcNow;
        await SetAsync(KeyLastPolled, now.ToString("o", CultureInfo.InvariantCulture), ct);
        _log.LogInformation("First run — seeded {Key}={Value}; historical mail will be ignored.", KeyLastPolled, now);
        return now;
    }

    public Task SetLastPolledAsync(DateTimeOffset value, CancellationToken ct) =>
        SetAsync(KeyLastPolled, value.ToString("o", CultureInfo.InvariantCulture), ct);

    public Task SetTickHeartbeatAsync(DateTimeOffset value, CancellationToken ct) =>
        SetAsync(KeyTickHeartbeat, value.ToString("o", CultureInfo.InvariantCulture), ct);

    public async Task<string?> GetDeltaLinkAsync(CancellationToken ct)
    {
        var v = await GetAsync(KeyDeltaLink, ct);
        return string.IsNullOrWhiteSpace(v) ? null : v;
    }

    public Task SetDeltaLinkAsync(string deltaLink, CancellationToken ct) =>
        SetAsync(KeyDeltaLink, deltaLink, ct);

    public Task ClearDeltaLinkAsync(CancellationToken ct) =>
        SetAsync(KeyDeltaLink, string.Empty, ct);

    public Task<string?> GetStateAsync(string key, CancellationToken ct) => GetAsync(key, ct);

    // ── Dapper → stored procedure primitives ─────────────────────────────────
    private async Task<string?> GetAsync(string key, CancellationToken ct)
    {
        await using var conn = _connections.Create();
        return await conn.QuerySingleOrDefaultAsync<string?>(
            new CommandDefinition(
                commandText: "usp_FinancePoller_GetState",
                parameters: new { key },
                commandType: CommandType.StoredProcedure,
                cancellationToken: ct));
    }

    private async Task SetAsync(string key, string value, CancellationToken ct)
    {
        await using var conn = _connections.Create();
        await conn.ExecuteAsync(
            new CommandDefinition(
                commandText: "usp_FinancePoller_SetState",
                parameters: new { key, value },
                commandType: CommandType.StoredProcedure,
                cancellationToken: ct));
    }
}
