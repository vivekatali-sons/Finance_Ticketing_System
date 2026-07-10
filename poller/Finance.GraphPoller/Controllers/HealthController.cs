using Microsoft.AspNetCore.Mvc;
using Finance.GraphPoller.Infrastructure;
using System.Reflection;

namespace Finance.GraphPoller.Controllers;

// GET /api/v2/health — UNAUTHENTICATED so monitoring probes can hit it.
[ApiController]
[Route("api/v2/health")]
public sealed class HealthController : ControllerBase
{
    private readonly SqlConnectionFactory _sqlFactory;

    public HealthController(SqlConnectionFactory sqlFactory) => _sqlFactory = sqlFactory;

    [HttpGet]
    public async Task<IActionResult> Get(CancellationToken ct)
    {
        string dbStatus;
        try
        {
            using var conn = _sqlFactory.Create();
            await conn.OpenAsync(ct);
            dbStatus = "connected";
        }
        catch (Exception ex)
        {
            dbStatus = $"error: {ex.Message.Split(Environment.NewLine)[0]}";
        }

        return Ok(new
        {
            status    = "ok",
            engine    = "finance-graph-poller",
            version   = Assembly.GetExecutingAssembly().GetName().Version?.ToString() ?? "0.0.0",
            uptime    = (int)(Environment.TickCount64 / 1000),
            timestamp = DateTimeOffset.UtcNow.ToString("O"),
            db        = dbStatus,
        });
    }
}
