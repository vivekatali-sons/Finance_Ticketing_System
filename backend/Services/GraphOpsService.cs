using System.Net.Http.Json;
using System.Text;
using System.Text.Json;
using Microsoft.Extensions.Options;
using TicketingSystem.API.Configuration;

namespace TicketingSystem.API.Services;

// Out-of-band Microsoft Graph ops for the health monitor: send an alert email and purge
// old Sent Items to free mailbox quota. Raw HTTP (no Graph SDK dependency) using the app
// registration's client-credentials flow. Works even when the poller is offline.
public sealed class GraphOpsService
{
    private static readonly HttpClient Http = new() { Timeout = TimeSpan.FromSeconds(60) };
    private readonly GraphOptions _cfg;
    private readonly ILogger<GraphOpsService> _log;
    private string? _token;
    private DateTimeOffset _tokenExpiry;

    public GraphOpsService(IOptions<GraphOptions> cfg, ILogger<GraphOpsService> log) { _cfg = cfg.Value; _log = log; }

    public bool IsConfigured => _cfg.IsConfigured;

    private async Task<string?> TokenAsync(CancellationToken ct)
    {
        if (_token != null && DateTimeOffset.UtcNow < _tokenExpiry) return _token;
        var form = new FormUrlEncodedContent(new Dictionary<string, string>
        {
            ["client_id"] = _cfg.ClientId, ["client_secret"] = _cfg.ClientSecret,
            ["scope"] = "https://graph.microsoft.com/.default", ["grant_type"] = "client_credentials",
        });
        using var resp = await Http.PostAsync($"https://login.microsoftonline.com/{_cfg.TenantId}/oauth2/v2.0/token", form, ct);
        if (!resp.IsSuccessStatusCode) { _log.LogWarning("Graph token failed: {Code}", resp.StatusCode); return null; }
        var json = await resp.Content.ReadFromJsonAsync<JsonElement>(cancellationToken: ct);
        _token = json.GetProperty("access_token").GetString();
        _tokenExpiry = DateTimeOffset.UtcNow.AddSeconds(json.TryGetProperty("expires_in", out var e) ? e.GetInt32() - 120 : 3000);
        return _token;
    }

    // Send a plain-HTML alert. Returns true on success. False (not thrown) on any failure —
    // e.g. ErrorQuotaExceeded when the mailbox is still full.
    public async Task<bool> SendAlertAsync(IEnumerable<string> to, string subject, string html, CancellationToken ct)
    {
        var token = await TokenAsync(ct);
        if (token == null) return false;
        var body = new
        {
            message = new
            {
                subject,
                body = new { contentType = "HTML", content = html },
                toRecipients = to.Select(a => new { emailAddress = new { address = a } }).ToArray(),
            },
            saveToSentItems = false,
        };
        using var req = new HttpRequestMessage(HttpMethod.Post, $"https://graph.microsoft.com/v1.0/users/{_cfg.Mailbox}/sendMail");
        req.Headers.Add("Authorization", "Bearer " + token);
        req.Content = new StringContent(JsonSerializer.Serialize(body), Encoding.UTF8, "application/json");
        using var resp = await Http.SendAsync(req, ct);
        if (resp.IsSuccessStatusCode) return true;
        _log.LogWarning("Graph alert send failed: {Code} {Body}", resp.StatusCode, await resp.Content.ReadAsStringAsync(ct));
        return false;
    }

    // Self-heal: permanent-delete up to maxDeletes oldest Sent Items to free primary quota so
    // sending works again. Returns how many were purged.
    public async Task<int> PurgeSentItemsAsync(int maxDeletes, CancellationToken ct)
    {
        var token = await TokenAsync(ct);
        if (token == null) return 0;
        int purged = 0;
        while (purged < maxDeletes && !ct.IsCancellationRequested)
        {
            using var listReq = new HttpRequestMessage(HttpMethod.Get,
                $"https://graph.microsoft.com/v1.0/users/{_cfg.Mailbox}/mailFolders/sentitems/messages?$top=25&$select=id");
            listReq.Headers.Add("Authorization", "Bearer " + token);
            using var listResp = await Http.SendAsync(listReq, ct);
            if (!listResp.IsSuccessStatusCode) break;
            var page = await listResp.Content.ReadFromJsonAsync<JsonElement>(cancellationToken: ct);
            if (!page.TryGetProperty("value", out var arr) || arr.GetArrayLength() == 0) break;
            foreach (var m in arr.EnumerateArray())
            {
                var id = m.GetProperty("id").GetString();
                if (string.IsNullOrEmpty(id)) continue;
                using var del = new HttpRequestMessage(HttpMethod.Post,
                    $"https://graph.microsoft.com/beta/users/{_cfg.Mailbox}/messages/{Uri.EscapeDataString(id)}/permanentDelete");
                del.Headers.Add("Authorization", "Bearer " + token);
                using var delResp = await Http.SendAsync(del, ct);
                if (delResp.IsSuccessStatusCode) purged++;
                else if ((int)delResp.StatusCode == 429) { await Task.Delay(2000, ct); }
                if (purged >= maxDeletes) break;
            }
        }
        if (purged > 0) _log.LogInformation("Self-heal purged {Count} Sent Items to free mailbox quota.", purged);
        return purged;
    }
}
