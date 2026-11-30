// Finance.GraphPoller — .NET 10 host that does THREE things in one process:
//
//   1. Polls the Finance Microsoft 365 mailbox via Graph delta query and
//      threads inbound replies onto existing Finance tickets as Conversations
//      (GraphPollerWorker, BackgroundService). Thread-only: unmatched mail is
//      logged + dropped, never auto-creates a ticket.
//   2. Drains Finance_EmailOutbox, sending outbound notifications/replies via
//      Graph sendMail with threading headers (OutboxWorker, BackgroundService).
//   3. Serves a small ops API (health / status / diagnostics / manual run +
//      reconcile triggers) on Kestrel.
//
// Hosting: one Windows Service ("Finance Graph Poller") runs all three.
//
// Startup modes:
//   exe                       → normal: web host + workers
//   exe --delta-test [hours]  → read-only Graph delta smoke test, exits
//   exe --reconcile [days]    → one-shot all-folders backfill of missed replies
//   exe --reconcile-test      → prints schedule + runs one isolated sweep

using Dapper;
using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.AspNetCore.Builder;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;
using Microsoft.IdentityModel.Tokens;
using Serilog;
using Finance.GraphPoller.Configuration;
using Finance.GraphPoller.Graph;
using Finance.GraphPoller.Infrastructure;
using Finance.GraphPoller.Persistence;
using Finance.GraphPoller.Workers;
using System.Diagnostics;
using System.Text;

// ── Crash visibility: install handlers BEFORE DI so an early throw still
//    writes to logs/crash-yyyyMMdd.log even before Serilog is bound. ──────────
static void WriteCrashFallback(string label, Exception? ex)
{
    try
    {
        var dir = Path.Combine(AppContext.BaseDirectory, "logs");
        Directory.CreateDirectory(dir);
        var file = Path.Combine(dir, $"crash-{DateTime.UtcNow:yyyyMMdd}.log");
        var line = $"[{DateTime.UtcNow:o}] {label}: {ex?.GetType().FullName}: {ex?.Message}\n{ex?.StackTrace}\n\n";
        File.AppendAllText(file, line);
    }
    catch { /* nothing left to do */ }
}

AppDomain.CurrentDomain.UnhandledException += (_, e) =>
{
    var ex = e.ExceptionObject as Exception;
    WriteCrashFallback("UnhandledException (terminating=" + e.IsTerminating + ")", ex);
    try { Log.Fatal(ex, "AppDomain.UnhandledException — process is dying"); Log.CloseAndFlush(); } catch { }
};

TaskScheduler.UnobservedTaskException += (_, e) =>
{
    WriteCrashFallback("UnobservedTaskException", e.Exception);
    try { Log.Error(e.Exception, "TaskScheduler.UnobservedTaskException"); } catch { }
    e.SetObserved();
};

var builder = WebApplication.CreateBuilder(args);

// A crashing BackgroundService must not take down the whole host; keep it
// alive and let the worker's own retry loop recover.
builder.Services.Configure<HostOptions>(o =>
{
    o.BackgroundServiceExceptionBehavior = BackgroundServiceExceptionBehavior.Ignore;
});

builder.Services.AddWindowsService(options =>
{
    options.ServiceName = "Finance Graph Poller";
});

// ── Serilog: rolling file + Event Log (Windows only) ─────────────────────────
builder.Host.UseSerilog((_, lc) =>
{
    lc.Enrich.FromLogContext()
      .WriteTo.Console()
      .WriteTo.File(
          path: Path.Combine(AppContext.BaseDirectory, "logs", "finance-poller-.log"),
          rollingInterval: RollingInterval.Day,
          retainedFileCountLimit: 14,
          shared: true);
    if (OperatingSystem.IsWindows())
    {
        lc.WriteTo.EventLog(
            source: "Finance.GraphPoller",
            logName: "Application",
            restrictedToMinimumLevel: Serilog.Events.LogEventLevel.Warning);
    }
});

// ── Typed options ────────────────────────────────────────────────────────────
builder.Services
    .Configure<GraphOptions>(builder.Configuration.GetSection(GraphOptions.SectionName))
    .Configure<PollerOptions>(builder.Configuration.GetSection(PollerOptions.SectionName))
    .Configure<OutboxOptions>(builder.Configuration.GetSection(OutboxOptions.SectionName))
    .Configure<ReconcileOptions>(builder.Configuration.GetSection(ReconcileOptions.SectionName))
    .Configure<SlaOptions>(builder.Configuration.GetSection(SlaOptions.SectionName))
    .Configure<InboundOptions>(builder.Configuration.GetSection(InboundOptions.SectionName))
    .Configure<MailboxCleanupOptions>(builder.Configuration.GetSection(MailboxCleanupOptions.SectionName));

// ── Singletons (stateless, safe to share) ────────────────────────────────────
builder.Services.AddSingleton<SqlConnectionFactory>();
builder.Services.AddSingleton<GraphClientFactory>();
builder.Services.AddSingleton<ConversationIngestRepository>();
builder.Services.AddSingleton<PollerStateRepository>();
builder.Services.AddSingleton<OutboxRepository>();
builder.Services.AddSingleton<EmailIngestionLogRepository>();
builder.Services.AddSingleton<SlaRepository>();

// ── Read-only Graph delta smoke test ─────────────────────────────────────────
if (args.Length >= 1 && string.Equals(args[0], "--delta-test", StringComparison.OrdinalIgnoreCase))
{
    var hours = args.Length >= 2 && int.TryParse(args[1], out var h) ? h : 24;
    var dtApp = builder.Build();
    var gf = dtApp.Services.GetRequiredService<GraphClientFactory>();
    var po = dtApp.Services.GetRequiredService<IOptions<PollerOptions>>().Value;
    var since = DateTimeOffset.UtcNow.AddHours(-Math.Abs(hours));
    var sel = new[] { "id", "internetMessageId", "subject", "from", "receivedDateTime", "isRead" };
    var deltaReq = gf.Client.Users[gf.Mailbox].MailFolders["inbox"].Messages.Delta;

    Console.WriteLine($"[delta-test] mailbox={gf.Mailbox}");
    Console.WriteLine($"[delta-test] initial sync: Inbox messages receivedDateTime ge {since:O}");
    var page = await deltaReq.GetAsDeltaGetResponseAsync(r =>
    {
        r.QueryParameters.Filter = $"receivedDateTime ge {since.ToUniversalTime():yyyy-MM-ddTHH:mm:ssZ}";
        r.QueryParameters.Select = sel;
        r.QueryParameters.Top = po.BatchSize;
    }, CancellationToken.None);

    int total = 0, pages = 0; string? deltaLink = null;
    while (page != null)
    {
        foreach (var m in page.Value ?? new())
        {
            total++;
            var subj = m.Subject ?? "";
            Console.WriteLine($"   • {(m.IsRead == true ? "READ  " : "unread")}  {m.ReceivedDateTime:u}  {m.From?.EmailAddress?.Address,-34}  {subj.Substring(0, Math.Min(48, subj.Length))}");
        }
        if (!string.IsNullOrEmpty(page.OdataDeltaLink)) { deltaLink = page.OdataDeltaLink; break; }
        if (string.IsNullOrEmpty(page.OdataNextLink) || ++pages > 200) break;
        page = await deltaReq.WithUrl(page.OdataNextLink).GetAsDeltaGetResponseAsync(cancellationToken: CancellationToken.None);
    }
    Console.WriteLine($"[delta-test] drained {total} message(s); deltaLink {(deltaLink != null ? $"OBTAINED ({deltaLink.Length} chars)" : "MISSING")}");

    var continuity = false;
    if (deltaLink != null)
    {
        var follow = await deltaReq.WithUrl(deltaLink).GetAsDeltaGetResponseAsync(cancellationToken: CancellationToken.None);
        string? d2 = null;
        while (follow != null)
        {
            if (!string.IsNullOrEmpty(follow.OdataDeltaLink)) { d2 = follow.OdataDeltaLink; break; }
            if (string.IsNullOrEmpty(follow.OdataNextLink)) break;
            follow = await deltaReq.WithUrl(follow.OdataNextLink).GetAsDeltaGetResponseAsync(cancellationToken: CancellationToken.None);
        }
        continuity = d2 != null;
    }
    Console.WriteLine($"[delta-test] RESULT: {((deltaLink != null && continuity) ? "VERIFIED — delta query + cursor continuity work" : "FAILED")}  (READ-ONLY)");
    return deltaLink != null && continuity ? 0 : 1;
}

// GraphPollerWorker is registered as Singleton + HostedService (same instance)
// so PollerController can resolve it and trigger PollOnceAsync on demand.
builder.Services.AddSingleton<GraphPollerWorker>();
builder.Services.AddHostedService(sp => sp.GetRequiredService<GraphPollerWorker>());

// ── One-shot reconciliation backfill ─────────────────────────────────────────
if (args.Length >= 1 && string.Equals(args[0], "--reconcile", StringComparison.OrdinalIgnoreCase))
{
    var days = args.Length >= 2 && int.TryParse(args[1], out var d) ? d : 2;
    var reconApp = builder.Build();
    var worker = reconApp.Services.GetRequiredService<GraphPollerWorker>();
    Console.WriteLine($"Reconciliation backfill starting (last {days}d). No mark-read.");
    var r = await worker.ReconcileAsync(days, CancellationToken.None);
    Console.WriteLine($"Reconcile done: fetched={r.fetched} threaded(MISSED)={r.threaded} duplicate={r.duplicate} skipped={r.skipped} errors={r.errors}");
    return 0;
}

// ── Test of the SCHEDULED reconcile (timing + isolated sweep) ─────────────────
if (args.Length >= 1 && string.Equals(args[0], "--reconcile-test", StringComparison.OrdinalIgnoreCase))
{
    var rtApp = builder.Build();
    var rcfg = rtApp.Services.GetRequiredService<IOptions<ReconcileOptions>>().Value;

    Console.WriteLine($"[reconcile-test] schedule: daily {rcfg.HourLocal:D2}:{rcfg.MinuteLocal:D2} local · lookback {rcfg.LookbackDays}d · all folders · enabled={rcfg.Enabled}");
    var cursor = DateTimeOffset.Now;
    for (var i = 0; i < 3; i++)
    {
        var n = ScheduledReconcileWorker.NextRun(cursor, rcfg.HourLocal, rcfg.MinuteLocal);
        Console.WriteLine($"   next run #{i + 1}: {n.LocalDateTime:yyyy-MM-dd HH:mm} local  (in {(n - DateTimeOffset.Now).TotalHours:n1}h)");
        cursor = n.AddMinutes(1);
    }

    Console.WriteLine("[reconcile-test] running ONE sweep now via an isolated worker instance...");
    var w = ActivatorUtilities.CreateInstance<GraphPollerWorker>(rtApp.Services);
    var res = await w.ReconcileAsync(rcfg.LookbackDays, CancellationToken.None);
    Console.WriteLine($"[reconcile-test] sweep done: fetched={res.fetched} threaded(MISSED)={res.threaded} duplicate={res.duplicate} skipped={res.skipped} errors={res.errors}");
    return res.errors == 0 ? 0 : 1;
}

builder.Services.AddHostedService<OutboxWorker>();
builder.Services.AddHostedService<ScheduledReconcileWorker>();
builder.Services.AddHostedService<SlaWarningWorker>();
// AutoClose is gated: it currently re-closes the whole stale-Completed set every run
// (the close is not sticking) and emits a TicketClosed notification each time — a burst
// engine after any downtime. Disabled via config until the usp_WorkOrder_AutoCloseStale
// idempotency is fixed. Set AutoClose:Enabled=true to re-enable.
if (builder.Configuration.GetValue("AutoClose:Enabled", true))
    builder.Services.AddHostedService<AutoCloseWorker>();
builder.Services.AddHostedService<MailboxCleanupWorker>();

// ── Ops API: controllers, JWT (shared with Finance backend), CORS, swagger ────
var apiSection = builder.Configuration.GetSection("Api");
var apiEnabled = apiSection.GetValue<bool>("Enabled", true);

if (apiEnabled)
{
    builder.Services.AddControllers();
    builder.Services.AddEndpointsApiExplorer();
    builder.Services.AddSwaggerGen();

    var jwtSecret = apiSection.GetValue<string>("JwtSecret")
        ?? Environment.GetEnvironmentVariable("JWT_SECRET")
        ?? throw new InvalidOperationException("Api:JwtSecret not configured (appsettings.json or JWT_SECRET env var).");

    builder.Services
        .AddAuthentication(JwtBearerDefaults.AuthenticationScheme)
        .AddJwtBearer(options =>
        {
            options.TokenValidationParameters = new TokenValidationParameters
            {
                ValidateIssuerSigningKey = true,
                IssuerSigningKey         = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(jwtSecret)),
                ValidateIssuer           = apiSection.GetValue<string>("JwtIssuer") != null,
                ValidIssuer              = apiSection.GetValue<string>("JwtIssuer"),
                ValidateAudience         = apiSection.GetValue<string>("JwtAudience") != null,
                ValidAudience            = apiSection.GetValue<string>("JwtAudience"),
                ValidateLifetime         = true,
                ClockSkew                = TimeSpan.FromMinutes(1),
            };
        });
    builder.Services.AddAuthorization();

    var corsOrigins = apiSection.GetSection("CorsOrigins").Get<string[]>() ?? Array.Empty<string>();
    builder.Services.AddCors(o => o.AddDefaultPolicy(policy =>
        policy.WithOrigins(corsOrigins).AllowAnyMethod().AllowAnyHeader().AllowCredentials()));
}

var app = builder.Build();

if (apiEnabled)
{
    if (app.Environment.IsDevelopment())
    {
        app.UseSwagger(c => c.RouteTemplate = "api/v2/swagger/{documentName}/swagger.json");
        app.UseSwaggerUI(c =>
        {
            c.SwaggerEndpoint("/api/v2/swagger/v1/swagger.json", "Finance Poller API v2");
            c.RoutePrefix = "api/v2/swagger";
        });
    }
    app.UseCors();
    app.UseAuthentication();
    app.UseAuthorization();
    app.MapControllers();

    // Public health endpoint for the backend watchdog (and manual checks): reports whether the
    // mailbox is sendable, the outbox queue depth, and the last heartbeat/send. No auth.
    app.MapGet("/health", async (Finance.GraphPoller.Infrastructure.SqlConnectionFactory factory) =>
    {
        try
        {
            await using var con = factory.Create();
            var row = await Dapper.SqlMapper.QuerySingleAsync(con, "usp_FinancePollerHealth_Signals",
                commandType: System.Data.CommandType.StoredProcedure);
            int quotaFails = (int)(row.RecentQuotaFailures ?? 0);
            bool sendable = quotaFails == 0;
            return Results.Json(new
            {
                status = sendable ? "healthy" : "mailbox_full",
                pollerUp = true,
                mailboxSendable = sendable,
                lastTickAt = (DateTime?)row.LastTickAt,
                lastSendAt = (DateTime?)row.LastSendAt,
                queueDepth = (int)(row.QueueDepth ?? 0),
                checkedAt = DateTime.UtcNow,
            });
        }
        catch (Exception ex) { return Results.Json(new { status = "error", error = ex.Message }, statusCode: 500); }
    });
}

// ── Startup boot checks (best-effort, never fatal) ───────────────────────────
{
    var logger = app.Services.GetRequiredService<ILogger<Program>>();
    var sw = Stopwatch.StartNew();
    var sep = new string('-', 72);

    logger.LogInformation(sep);
    logger.LogInformation("  Finance Graph Poller — boot checks starting");
    logger.LogInformation(sep);

    var graphOpts  = app.Services.GetRequiredService<IOptions<GraphOptions>>().Value;
    var pollerOpts = app.Services.GetRequiredService<IOptions<PollerOptions>>().Value;
    var outboxOpts = app.Services.GetRequiredService<IOptions<OutboxOptions>>().Value;
    logger.LogInformation("  [CFG] Tenant={TenantId}  ClientId={ClientId}  Mailbox={Mailbox}",
        graphOpts.TenantId, graphOpts.ClientId, string.IsNullOrWhiteSpace(graphOpts.Mailbox) ? "(unset)" : graphOpts.Mailbox);
    logger.LogInformation("  [CFG] Poller interval={PollSec}s batch={PollBatch}   Outbox interval={OutSec}s batch={OutBatch}",
        pollerOpts.IntervalSeconds, pollerOpts.BatchSize, outboxOpts.IntervalSeconds, outboxOpts.BatchSize);

    // DB connectivity — retry loop, not crash-on-first-fail.
    var sqlFactory = app.Services.GetRequiredService<SqlConnectionFactory>();
    {
        var delay = TimeSpan.FromSeconds(5);
        var maxDelay = TimeSpan.FromSeconds(60);
        var attempt = 0;
        while (true)
        {
            attempt++;
            try
            {
                using var conn = sqlFactory.Create();
                await conn.OpenAsync();
                var serverVer = await conn.ExecuteScalarAsync<string>("SELECT @@VERSION");
                logger.LogInformation("  [DB ] Connected -> {Server}/{Db}{Note}", conn.DataSource, conn.Database,
                    attempt > 1 ? $" (after {attempt} attempts)" : "");
                logger.LogInformation("  [DB ] Engine: {Version}", serverVer?.Split('\n')[0]?.Trim());
                break;
            }
            catch (Exception ex)
            {
                logger.LogWarning(ex, "  [DB ] connect attempt {Attempt} failed — retrying in {DelaySec}s. ({Msg})",
                    attempt, (int)delay.TotalSeconds, ex.Message);
                await Task.Delay(delay);
                delay = TimeSpan.FromSeconds(Math.Min(maxDelay.TotalSeconds, delay.TotalSeconds * 1.5));
            }
        }
    }

    // SP + table auto-install (sp_financepoller.sql, idempotent CREATE OR ALTER).
    try
    {
        var sqlPath = Path.Combine(AppContext.BaseDirectory, "database", "sp_financepoller.sql");
        if (!File.Exists(sqlPath))
        {
            logger.LogWarning("  [SP ] sp_financepoller.sql not found at {Path} — skipping auto-install", sqlPath);
        }
        else
        {
            var sqlText = await File.ReadAllTextAsync(sqlPath);
            var batches = System.Text.RegularExpressions.Regex
                .Split(sqlText, @"^\s*GO\s*$", System.Text.RegularExpressions.RegexOptions.IgnoreCase | System.Text.RegularExpressions.RegexOptions.Multiline)
                .Select(s => s.Trim()).Where(s => s.Length > 0).ToList();

            using var conn = sqlFactory.Create();
            await conn.OpenAsync();
            int ok = 0, failed = 0;
            foreach (var batch in batches)
            {
                try { await conn.ExecuteAsync(new CommandDefinition(batch, commandTimeout: 60)); ok++; }
                catch (Exception batchEx)
                {
                    failed++;
                    logger.LogWarning("  [SP ] batch failed (non-fatal): {Msg}",
                        batchEx.Message.Length > 160 ? batchEx.Message[..160] : batchEx.Message);
                }
            }
            logger.LogInformation("  [SP ] Applied {Ok}/{Total} batches from sp_financepoller.sql (failed={Failed})", ok, batches.Count, failed);

            using var verifyConn = sqlFactory.Create();
            await verifyConn.OpenAsync();
            var haveProcs = (await verifyConn.QueryAsync<string>(@"
                SELECT name FROM sys.procedures
                WHERE name LIKE 'usp_FinancePoller_%' OR name LIKE 'usp_FinanceOutbox_%' OR name LIKE 'usp_FinanceEmail%'
                ORDER BY name")).ToList();
            logger.LogInformation("  [SP ] Procs in DB: {Count} -> {Names}", haveProcs.Count, string.Join(", ", haveProcs));
            var haveTables = (await verifyConn.QueryAsync<string>(@"
                SELECT name FROM sys.tables
                WHERE name IN ('Finance_PollerState','Finance_EmailOutbox','Finance_EmailIngestionLog','Finance_TicketConversations','Conversations')
                ORDER BY name")).ToList();
            logger.LogInformation("  [SP ] Tables present: {Names}", string.Join(", ", haveTables));
        }
    }
    catch (Exception ex)
    {
        logger.LogError(ex, "  [SP ] Auto-install FAILED — poller will start anyway; expect runtime errors if procs are missing.");
    }

    // Graph smoke test — probe the actual Mail.Read permission (read 1 inbox
    // message), NOT /users/{id} (that needs User.Read.All and would give a
    // misleading failure even when mail works). Token acquisition + this read
    // together tell us exactly what the app can do.
    if (!string.IsNullOrWhiteSpace(graphOpts.ClientSecret) && !string.IsNullOrWhiteSpace(graphOpts.Mailbox))
    {
        try
        {
            var client = app.Services.GetRequiredService<GraphClientFactory>().Client;
            var page = await client.Users[graphOpts.Mailbox].MailFolders["inbox"].Messages.GetAsync(r =>
            {
                r.QueryParameters.Top = 1;
                r.QueryParameters.Select = new[] { "id", "subject" };
            });
            logger.LogInformation("  [GR ] Graph token OK + Mail.Read OK — inbox of {Mailbox} reachable. Inbound capture is live.", graphOpts.Mailbox);
        }
        catch (Microsoft.Graph.Models.ODataErrors.ODataError ex) when (ex.ResponseStatusCode == 403)
        {
            logger.LogWarning("  [GR ] Graph token OK but Mail.Read DENIED (403) for {Mailbox}. Inbound capture is OFF until Mail.Read is admin-consented for the app. Outbound send (Mail.Send) is unaffected.", graphOpts.Mailbox);
        }
        catch (Exception ex)
        {
            logger.LogError(ex, "  [GR ] Graph mail probe failed for {Mailbox}.", graphOpts.Mailbox);
        }
    }
    else
    {
        logger.LogWarning("  [GR ] Graph ClientSecret/Mailbox not set — skipping probe. Set Graph__ClientSecret + Graph:Mailbox to enable email.");
    }

    logger.LogInformation(sep);
    logger.LogInformation("  Boot checks complete in {Elapsed}ms — handing off to Kestrel + workers", sw.ElapsedMilliseconds);
    logger.LogInformation(sep);
}

try
{
    await app.RunAsync();
    Log.Information("Host shut down cleanly (exit code 0)");
}
catch (Exception ex)
{
    Log.Fatal(ex, "Host terminated unexpectedly — exiting with code 1 for the service manager to restart");
    WriteCrashFallback("Host.RunAsync threw", ex);
    return 1;
}
finally
{
    Log.CloseAndFlush();
}
return 0;
