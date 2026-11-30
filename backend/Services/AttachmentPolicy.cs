using TicketingSystem.API.Repositories.Interfaces;

namespace TicketingSystem.API.Services;

// DB-driven upload file-type policy. The accepted extensions live in
// dbo.Finance_AttachmentType and are OWNED by the process team | add / block /
// re-enable any type with usp_Finance_AttachmentType_Set, no redeploy. Every upload
// surface (create ticket, add resolution, task completion, task approval, conversation
// reply) validates against this one list so they stay consistent by construction.
//
// The list is cached ~60s (same pattern as AttachmentPathResolver), so a change via
// the SP takes effect within a minute without a restart. The hardcoded set is only a
// fallback if the table is empty or unreachable.
public class AttachmentPolicy
{
    private readonly IAttachmentRepository _attachmentRepository;
    public AttachmentPolicy(IAttachmentRepository attachmentRepository) => _attachmentRepository = attachmentRepository;

    public const int MaxFileMb = 300;
    public const long MaxFileBytes = MaxFileMb * 1024L * 1024L;

    // Fallback = the historical union across the three controllers, minus svg/executables.
    private static readonly string[] FallbackExts =
    {
        "pdf", "doc", "docx", "xls", "xlsx", "csv", "txt", "ppt", "pptx", "ods", "odt", "rtf",
        "jpg", "jpeg", "png", "gif", "bmp", "webp", "tif", "tiff", "heic", "heif",
        "zip", "rar", "7z", "eml", "msg"
    };

    private static (HashSet<string> exts, DateTime fetchedUtc)? _cache;
    private static readonly TimeSpan CacheTtl = TimeSpan.FromSeconds(60);

    public async Task<HashSet<string>> GetAllowedExtensionsAsync()
    {
        if (_cache is { } hit && DateTime.UtcNow - hit.fetchedUtc < CacheTtl)
            return hit.exts;

        List<string> db;
        try
        {
            db = (await _attachmentRepository.GetActiveAttachmentExtensionsAsync())
                 .Where(s => !string.IsNullOrWhiteSpace(s))
                 .Select(Normalize)
                 .Where(s => s.Length > 0)
                 .ToList();
        }
        catch { db = new List<string>(); }

        if (db.Count == 0) db = FallbackExts.ToList();
        var set = new HashSet<string>(db, StringComparer.OrdinalIgnoreCase);
        _cache = (set, DateTime.UtcNow);
        return set;
    }

    // Normalize any of ".PDF" / "pdf" / "  .Pdf " to "pdf".
    private static string Normalize(string ext)
    {
        if (string.IsNullOrWhiteSpace(ext)) return "";
        return ext.Trim().TrimStart('.').ToLowerInvariant();
    }

    // True if the file's extension is currently allowed. Accepts a full filename
    // ("invoice.pdf") or a bare extension ("pdf" / ".pdf").
    public async Task<bool> IsAllowedAsync(string fileNameOrExt)
    {
        var ext = Normalize(Path.GetExtension(fileNameOrExt));
        if (ext.Length == 0) ext = Normalize(fileNameOrExt); // caller passed a bare extension
        if (ext.Length == 0) return false;
        var set = await GetAllowedExtensionsAsync();
        return set.Contains(ext);
    }

    // Sorted list for the lookup endpoint / UI hint.
    public async Task<List<string>> GetAllowedListAsync()
    {
        var set = await GetAllowedExtensionsAsync();
        return set.OrderBy(x => x, StringComparer.Ordinal).ToList();
    }
}
