using System.Text;
using TicketingSystem.API.Configuration;
using TicketingSystem.API.Middleware;
using TicketingSystem.API.Repositories;
using TicketingSystem.API.Repositories.Interfaces;
using TicketingSystem.API.Services;
using TicketingSystem.API.Services.Interfaces;
using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.IdentityModel.Tokens;
using Microsoft.OpenApi;
using Microsoft.AspNetCore.ResponseCompression;
using System.IO.Compression;

var builder = WebApplication.CreateBuilder(args);
var config = builder.Configuration;

// Allow large attachment uploads (300 MB). Covers Kestrel (dotnet run), IIS
// in-process hosting (prod), and multipart form parsing. The IIS web.config also
// raises maxAllowedContentLength to match.
const long MaxUploadBytes = 300L * 1024 * 1024; // 300 MB
builder.WebHost.ConfigureKestrel(o =>
{
    o.Limits.MaxRequestBodySize = MaxUploadBytes;
    o.AddServerHeader = false;   // suppress the Kestrel "Server" header (info-disclosure finding)
});
builder.Services.Configure<Microsoft.AspNetCore.Builder.IISServerOptions>(o => o.MaxRequestBodySize = MaxUploadBytes);
builder.Services.Configure<Microsoft.AspNetCore.Http.Features.FormOptions>(o =>
{
    o.MultipartBodyLengthLimit = MaxUploadBytes;
    o.ValueLengthLimit = int.MaxValue;
    o.MultipartHeadersLengthLimit = int.MaxValue;
});

// ── Ensure logs directory exists (IIS stdout logs write here) ──
var logsDir = Path.Combine(AppContext.BaseDirectory, "logs");
Directory.CreateDirectory(logsDir);

// ── Database settings (required) ──
var dbSettings = new DatabaseSettings
{
    Server = config["Database:Server"] ?? throw new InvalidOperationException("Missing 'Database:Server' in appsettings.json."),
    Database = config["Database:Database"] ?? throw new InvalidOperationException("Missing 'Database:Database' in appsettings.json."),
    UserId = config["Database:UserId"] ?? throw new InvalidOperationException("Missing 'Database:UserId' in appsettings.json."),
    Password = config["Database:Password"] ?? throw new InvalidOperationException("Missing 'Database:Password' in appsettings.json.")
};

// ── JWT settings (required) ──
var jwtSettings = new JwtSettings
{
    Secret = config["Jwt:Secret"] ?? throw new InvalidOperationException("Missing 'Jwt:Secret' in appsettings.json."),
    Issuer = config["Jwt:Issuer"] ?? throw new InvalidOperationException("Missing 'Jwt:Issuer' in appsettings.json."),
    Audience = config["Jwt:Audience"] ?? throw new InvalidOperationException("Missing 'Jwt:Audience' in appsettings.json."),
    ExpiryMinutes = config.GetValue<int>("Jwt:ExpiryMinutes")
};

// ── SMTP settings (optional at runtime, surfaced via DI) ──
var smtpSettings = new SmtpSettings
{
    Host = config["Smtp:Host"] ?? string.Empty,
    Port = config.GetValue<int>("Smtp:Port"),
    User = config["Smtp:User"] ?? string.Empty,
    Password = config["Smtp:Password"] ?? string.Empty,
    From = config["Smtp:From"] ?? string.Empty,
    EnableSsl = config.GetValue<bool>("Smtp:EnableSsl")
};

builder.Services.AddSingleton(dbSettings);
builder.Services.AddSingleton(jwtSettings);
builder.Services.AddSingleton(smtpSettings);

// ── Poller health monitor (watchdog over the poller + fss@ mailbox) ──
builder.Services.Configure<TicketingSystem.API.Configuration.GraphOptions>(config.GetSection(TicketingSystem.API.Configuration.GraphOptions.SectionName));
builder.Services.Configure<TicketingSystem.API.Configuration.PollerMonitorOptions>(config.GetSection(TicketingSystem.API.Configuration.PollerMonitorOptions.SectionName));
builder.Services.AddSingleton<TicketingSystem.API.Services.GraphOpsService>();
builder.Services.AddScoped<TicketingSystem.API.Repositories.IPollerHealthRepository, TicketingSystem.API.Repositories.PollerHealthRepository>();
builder.Services.AddHostedService<TicketingSystem.API.Services.PollerHealthMonitor>();

// ── CORS (required; must be set in appsettings) ──
var corsOrigins = config.GetSection("Cors:AllowedOrigins").Get<string[]>()
    ?? throw new InvalidOperationException("Missing 'Cors:AllowedOrigins' in appsettings.json.");

builder.Services.AddCors(options =>
{
    options.AddPolicy("AllowFrontend", policy =>
    {
        policy.WithOrigins(corsOrigins)
              .AllowAnyHeader()
              .AllowAnyMethod()
              .AllowCredentials();
    });
});

// ── JWT Authentication ──
builder.Services.AddAuthentication(JwtBearerDefaults.AuthenticationScheme)
    .AddJwtBearer(options =>
    {
        options.TokenValidationParameters = new TokenValidationParameters
        {
            ValidateIssuer = true,
            ValidateAudience = true,
            ValidateLifetime = true,
            ValidateIssuerSigningKey = true,
            ValidIssuer = jwtSettings.Issuer,
            ValidAudience = jwtSettings.Audience,
            IssuerSigningKey = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(jwtSettings.Secret))
        };
    });

builder.Services.AddAuthorization();

// Compress API responses (the big win: a 2.3 MB HTML email body gzips to ~150-250 KB).
// application/json is not a default compressed type, so add it explicitly.
builder.Services.AddResponseCompression(o =>
{
    o.EnableForHttps = true;
    o.Providers.Add<BrotliCompressionProvider>();
    o.Providers.Add<GzipCompressionProvider>();
    o.MimeTypes = ResponseCompressionDefaults.MimeTypes.Concat(new[] { "application/json" });
});
builder.Services.Configure<BrotliCompressionProviderOptions>(o => o.Level = CompressionLevel.Fastest);
builder.Services.Configure<GzipCompressionProviderOptions>(o => o.Level = CompressionLevel.Fastest);

// ── EDP/Intranet connection for token-based SSO (separate DB from TicketingSystem) ──
var edpConnectionString = config.GetConnectionString("EDPConnection")
    ?? throw new InvalidOperationException("Missing 'ConnectionStrings:EDPConnection' in appsettings.json (required for EDP SSO).");

// ── Repositories ──
builder.Services.AddScoped<IWorkOrderRepository, WorkOrderRepository>();
builder.Services.AddScoped<IConversationRepository, ConversationRepository>();
builder.Services.AddScoped<ISLARepository, SLARepository>();
builder.Services.AddScoped<IFinanceSLARepository, FinanceSLARepository>();
builder.Services.AddScoped<IFinanceAssignmentRepository, FinanceAssignmentRepository>();
builder.Services.AddScoped<IFinanceConfigRepository, FinanceConfigRepository>();
builder.Services.AddScoped<IFinanceTaskRepository, FinanceTaskRepository>();
builder.Services.AddScoped<IHolidayRepository, HolidayRepository>();
builder.Services.AddScoped<ILookupRepository, LookupRepository>();
builder.Services.AddScoped<IUserRepository, UserRepository>();
builder.Services.AddScoped<IApprovalRepository, ApprovalRepository>();
builder.Services.AddScoped<IWhitelistedDomainRepository, WhitelistedDomainRepository>();
builder.Services.AddScoped<IEmailIntakeRepository, EmailIntakeRepository>();
builder.Services.AddScoped<IEmailRepository, EmailRepository>();
builder.Services.AddScoped<IEmailTemplateRepository, EmailTemplateRepository>();
builder.Services.AddScoped<IRoleRepository, RoleRepository>();
builder.Services.AddScoped<IPermissionRepository, PermissionRepository>();
builder.Services.AddScoped<IAuthRepository>(_ => new AuthRepository(edpConnectionString));
builder.Services.AddScoped<IAttachmentRepository, AttachmentRepository>();
builder.Services.AddScoped<IDashboardRepository, DashboardRepository>();

builder.Services.AddHttpContextAccessor();

// ── Services ──
builder.Services.AddScoped<IAuthService, AuthService>();
builder.Services.AddScoped<IWorkOrderService, WorkOrderService>();
builder.Services.AddScoped<IConversationService, ConversationService>();
builder.Services.AddScoped<ISLAService, SLAService>();
builder.Services.AddScoped<IHolidayService, HolidayService>();
builder.Services.AddScoped<ILookupService, LookupService>();
builder.Services.AddScoped<IEmailService, EmailService>();
builder.Services.AddScoped<IEmailTemplateService, EmailTemplateService>();
builder.Services.AddScoped<AttachmentPathResolver>();
builder.Services.AddScoped<AttachmentPolicy>();
builder.Services.AddScoped<INotificationService, NotificationService>();
builder.Services.AddScoped<IApprovalService, ApprovalService>();
builder.Services.AddScoped<IUserManagementService, UserManagementService>();
builder.Services.AddScoped<IRoleService, RoleService>();
builder.Services.AddScoped<IDashboardService, DashboardService>();

builder.Services.AddControllers();

// ── Swagger ──
builder.Services.AddEndpointsApiExplorer();
builder.Services.AddSwaggerGen(c =>
{
    c.SwaggerDoc("v1", new OpenApiInfo
    {
        Title = "Support Ticketing API",
        Version = "v1",
        Description = "API for Support Ticketing System"
    });

    c.AddSecurityDefinition("Bearer", new OpenApiSecurityScheme
    {
        Description = "JWT Authorization header using the Bearer scheme. Enter 'Bearer' [space] and then your token.",
        Name = "Authorization",
        In = ParameterLocation.Header,
        Type = SecuritySchemeType.ApiKey,
        Scheme = "Bearer"
    });

    c.AddSecurityRequirement(document =>
        new OpenApiSecurityRequirement
        {
            [new OpenApiSecuritySchemeReference("Bearer", document)] = new List<string>()
        }
    );
});

var app = builder.Build();

app.UseResponseCompression();

// ── Startup info (printed to stdout / IIS stdout log) ──
app.Logger.LogInformation("Starting Support Ticketing API");
app.Logger.LogInformation("Environment: {Env}", app.Environment.EnvironmentName);
app.Logger.LogInformation("Database: {Server}/{Database}", dbSettings.Server, dbSettings.Database);
app.Logger.LogInformation("CORS allowed origins: {Origins}", string.Join(", ", corsOrigins));
app.Logger.LogInformation("Logs directory: {LogsDir}", logsDir);

// ── Database health check on startup ──
try
{
    await DatabaseHealthCheck.EnsureDatabaseReady(dbSettings, app.Logger);
}
catch (Exception ex)
{
    app.Logger.LogError(ex, "Database health check failed. Application may not function correctly.");
}

// ── Middleware pipeline ──
if (app.Environment.IsDevelopment())
{
    app.UseSwagger();
    app.UseSwaggerUI();
}

// Security headers (2026-07-08 assessment hardening). Applied to every API response.
// The static SPA carries the same set via frontend web.config; the API mirrors it so a
// direct hit on /api is equally hardened.
app.Use(async (context, next) =>
{
    var h = context.Response.Headers;
    h["X-Content-Type-Options"] = "nosniff";
    h["X-Frame-Options"] = "DENY";
    h["X-XSS-Protection"] = "1; mode=block";
    h["Referrer-Policy"] = "strict-origin-when-cross-origin";
    h["Permissions-Policy"] = "camera=(), microphone=(), geolocation=(), payment=(), usb=()";
    h["Strict-Transport-Security"] = "max-age=31536000; includeSubDomains";
    h["Cross-Origin-Opener-Policy"] = "same-origin";
    h["Cross-Origin-Resource-Policy"] = "same-origin";
    h["X-Permitted-Cross-Domain-Policies"] = "none";
    // API returns JSON, never HTML, so a locked-down CSP costs nothing and satisfies the scan.
    h["Content-Security-Policy"] = "default-src 'none'; frame-ancestors 'none'; base-uri 'none'";
    // Strip server-fingerprinting headers the pentest flagged (info disclosure).
    h.Remove("X-Powered-By");
    h.Remove("X-AspNet-Version");
    h.Remove("X-AspNetMvc-Version");
    h.Remove("Server");
    await next();
});

app.UseCors("AllowFrontend");

app.UseAuthentication();
app.UseAuthorization();

app.UseMiddleware<ExceptionHandlingMiddleware>();

app.MapControllers();

app.Run();
