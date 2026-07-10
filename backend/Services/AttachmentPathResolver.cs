using TicketingSystem.API.Repositories.Interfaces;

namespace TicketingSystem.API.Services;

// Shared resolver: maps a stored attachment path (AttachmentDTO.AttachmentPath) to an
// absolute disk path by probing the DB-driven search roots. Used by both the download
// endpoint and approval-email attachments so they resolve files identically (DRY).
public class AttachmentPathResolver
{
    private readonly IAttachmentRepository _attachmentRepository;
    public AttachmentPathResolver(IAttachmentRepository attachmentRepository) => _attachmentRepository = attachmentRepository;

    // DB-driven roots, cached ~60s so edits to Finance_AttachmentRoot take effect without
    // a redeploy. Hardcoded list is the fallback if the table is empty/unreachable.
    private static readonly string[] FallbackRoots =
        { "uploads/Workorder", "uploads/Request", "Uploads/req_attachments", "fileattachment" };
    private static (List<string> roots, DateTime fetchedUtc)? _rootCache;
    private static readonly TimeSpan RootCacheTtl = TimeSpan.FromSeconds(60);

    public async Task<List<string>> GetSearchRootsAsync()
    {
        if (_rootCache is { } hit && DateTime.UtcNow - hit.fetchedUtc < RootCacheTtl)
            return hit.roots;
        List<string> dbRoots;
        try { dbRoots = (await _attachmentRepository.GetSearchRootsAsync()).Where(s => !string.IsNullOrWhiteSpace(s)).ToList(); }
        catch { dbRoots = new List<string>(); }
        if (dbRoots.Count == 0) dbRoots = FallbackRoots.ToList();

        // Resolve relative roots against BOTH the working dir AND the app's base directory.
        // Under IIS the working dir is often C:\Windows\System32\inetsrv (NOT the app folder),
        // so a relative root would resolve wrong and every file would 404. AppContext.BaseDirectory
        // is the deployed app folder and is stable regardless of how the host launches us.
        var bases = new[] { Directory.GetCurrentDirectory(), AppContext.BaseDirectory };
        var resolved = new List<string>();
        var envBase = Environment.GetEnvironmentVariable("ATTACHMENT_BASE_PATH");
        if (!string.IsNullOrWhiteSpace(envBase)) resolved.Add(Path.GetFullPath(envBase));
        foreach (var r in dbRoots)
        {
            if (Path.IsPathRooted(r)) resolved.Add(Path.GetFullPath(r));
            else foreach (var b in bases) resolved.Add(Path.GetFullPath(Path.Combine(b, r)));
        }
        foreach (var b in bases) resolved.Add(Path.GetFullPath(b)); // last-resort app-root probe
        resolved = resolved.Distinct(StringComparer.OrdinalIgnoreCase).ToList();
        _rootCache = (resolved, DateTime.UtcNow);
        return resolved;
    }

    // Stored path -> absolute disk path (or null if not found). Most-specific-first candidate
    // probing (full stored path down to bare filename) with a per-root traversal guard.
    public async Task<string?> ResolveAsync(string storedPath)
    {
        if (string.IsNullOrWhiteSpace(storedPath)) return null;
        var fileName = Path.GetFileName(storedPath);
        var rel = storedPath.Replace('\\', '/').TrimStart('~', '.', '/');
        var roots = await GetSearchRootsAsync();
        var parts = rel.Split('/', StringSplitOptions.RemoveEmptyEntries);
        var candidates = new List<string>();
        for (int take = parts.Length; take >= 1; take--) candidates.Add(string.Join('/', parts[^take..]));
        if (candidates.Count == 0) candidates.Add(fileName);
        foreach (var cand in candidates)
            foreach (var root in roots)
            {
                var full = Path.GetFullPath(Path.Combine(root, cand));
                if (full.StartsWith(root, StringComparison.OrdinalIgnoreCase) && File.Exists(full)) return full;
            }
        return null;
    }
}
