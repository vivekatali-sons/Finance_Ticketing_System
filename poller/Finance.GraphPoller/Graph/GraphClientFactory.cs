using Azure.Identity;
using Microsoft.Extensions.Options;
using Microsoft.Graph;
using Finance.GraphPoller.Configuration;

namespace Finance.GraphPoller.Graph;

/// <summary>
/// Thin wrapper around <see cref="GraphServiceClient"/> construction. Keeps
/// credential wiring out of the workers and lets us swap for a fake in tests.
/// App-only (client-credentials) auth — no interactive sign-in.
/// </summary>
public sealed class GraphClientFactory
{
    private readonly GraphServiceClient? _client;
    private readonly string? _configError;
    public string Mailbox { get; }

    public GraphClientFactory(IOptions<GraphOptions> opts)
    {
        var o = opts.Value;
        Mailbox = o.Mailbox ?? "";

        // Tolerate missing creds at construction so the host can still start,
        // apply DB migrations, and serve health endpoints before the Azure app
        // secret + mailbox are provisioned. The Client getter throws a clear
        // error only when something actually tries to call Graph; the worker
        // loops catch it per-tick and log, keeping the service alive.
        var missing =
            string.IsNullOrWhiteSpace(o.TenantId)     ? "Graph:TenantId" :
            string.IsNullOrWhiteSpace(o.ClientId)     ? "Graph:ClientId" :
            string.IsNullOrWhiteSpace(o.ClientSecret) ? "Graph:ClientSecret (set Graph__ClientSecret env var or user-secret)" :
            string.IsNullOrWhiteSpace(o.Mailbox)      ? "Graph:Mailbox" : null;

        if (missing != null)
        {
            _configError = $"{missing} is not configured — Graph email is disabled until it is set.";
            return;
        }

        var credential = new ClientSecretCredential(o.TenantId, o.ClientId, o.ClientSecret);
        _client = new GraphServiceClient(credential, new[] { "https://graph.microsoft.com/.default" });
    }

    public bool IsConfigured => _client != null;

    public GraphServiceClient Client =>
        _client ?? throw new InvalidOperationException(_configError ?? "Graph client is not configured.");
}
