using System.Collections.Concurrent;
using System.Text.RegularExpressions;
using TicketingSystem.API.Models.Entities;
using TicketingSystem.API.Repositories.Interfaces;
using TicketingSystem.API.Services.Interfaces;

namespace TicketingSystem.API.Services;

/// <summary>
/// Renders DB-stored email templates (Finance_EmailTemplate). Templates are
/// cached briefly so edits via SP/DB take effect within ~60s without a redeploy.
/// If a key is missing/inactive (or the DB is unreachable) a built-in default is
/// used so notifications never break.
/// </summary>
public class EmailTemplateService : IEmailTemplateService
{
    private readonly IEmailTemplateRepository _repo;
    private readonly ILogger<EmailTemplateService> _logger;
    private static readonly TimeSpan CacheTtl = TimeSpan.FromSeconds(60);
    private readonly ConcurrentDictionary<string, (EmailTemplate? Tpl, DateTime FetchedUtc)> _cache = new();

    public EmailTemplateService(IEmailTemplateRepository repo, ILogger<EmailTemplateService> logger)
    {
        _repo = repo;
        _logger = logger;
    }

    public async Task<(string Subject, string Body)> RenderAsync(string templateKey, IReadOnlyDictionary<string, string?> tokens)
    {
        var tpl = await GetCachedAsync(templateKey);
        var subject = tpl?.Subject ?? $"{{{{Heading}}}}";          // fallback: heading as subject
        var body = tpl?.BodyHtml ?? FallbackBody;
        return (Strip(Substitute(subject, tokens)), Strip(Substitute(body, tokens)));
    }

    private async Task<EmailTemplate?> GetCachedAsync(string key)
    {
        if (_cache.TryGetValue(key, out var hit) && DateTime.UtcNow - hit.FetchedUtc < CacheTtl)
            return hit.Tpl;
        try
        {
            var tpl = await _repo.GetAsync(key);
            _cache[key] = (tpl, DateTime.UtcNow);
            return tpl;
        }
        catch (Exception ex)
        {
            _logger.LogWarning(ex, "Email template '{Key}' load failed; using built-in fallback.", key);
            // Cache the miss briefly so a DB blip doesn't hammer every send.
            _cache[key] = (null, DateTime.UtcNow);
            return null;
        }
    }

    private static string Substitute(string template, IReadOnlyDictionary<string, string?> tokens)
    {
        if (string.IsNullOrEmpty(template)) return template;
        foreach (var kv in tokens)
            template = template.Replace("{{" + kv.Key + "}}", kv.Value ?? string.Empty, StringComparison.OrdinalIgnoreCase);
        return template;
    }

    // Remove any tokens the caller didn't supply so they never leak into the email.
    private static string Strip(string s) => Regex.Replace(s, @"\{\{[^}]+\}\}", string.Empty);

    // Built-in content FRAGMENT used only if a DB template row is missing/unreachable.
    // The surrounding Ali & Sons letterhead (header/footer) is added centrally by
    // FinanceEmailLetterhead.Wrap at enqueue time, so this is content only.
    private const string FallbackBody = @"<h2>{{Heading}}</h2>
<p>{{Intro}}</p>
<div class=""card"">{{Rows}}</div>
{{Extra}}
<p style=""margin-top:18px;""><a href=""{{CtaUrl}}"" class=""btn"">{{CtaLabel}}</a></p>";
}
