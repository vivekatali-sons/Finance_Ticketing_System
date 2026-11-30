using System.Text;

namespace TicketingSystem.API.Services;

/// <summary>
/// Minimal, correct CSV builder for server-side exports. Emits a UTF-8 BOM so Excel
/// opens Arabic/accented names correctly, CRLF line endings, and RFC-4180 quoting.
/// Used by the list-export endpoints (tickets / tasks) which pull the FULL filtered
/// result set (not the current page) and stream it as a downloadable file.
/// </summary>
public static class CsvExport
{
    public static string Cell(object? v)
    {
        if (v is null) return "";
        var s = v switch
        {
            DateTime dt => dt.ToString("yyyy-MM-dd HH:mm"),
            bool b => b ? "Yes" : "No",
            _ => v.ToString() ?? ""
        };
        if (s.IndexOfAny(new[] { '"', ',', '\n', '\r' }) >= 0)
            s = "\"" + s.Replace("\"", "\"\"") + "\"";
        return s;
    }

    public static byte[] Build(IReadOnlyList<string> headers, IEnumerable<object?[]> rows)
    {
        var sb = new StringBuilder();
        sb.Append('﻿'); // UTF-8 BOM
        sb.Append(string.Join(",", headers.Select(Cell))).Append("\r\n");
        foreach (var r in rows)
            sb.Append(string.Join(",", r.Select(Cell))).Append("\r\n");
        return Encoding.UTF8.GetBytes(sb.ToString());
    }
}
