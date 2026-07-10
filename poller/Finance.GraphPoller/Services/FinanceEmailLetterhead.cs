namespace Finance.GraphPoller.Services;

/// <summary>
/// Wraps outbound finance email bodies in the standard Ali &amp; Sons letterhead
/// (header band with the corporate logo + a sign-off / disclaimer footer). This
/// is a verbatim copy of the backend's TicketingSystem.API.Services.FinanceEmailLetterhead
/// so that emails the POLLER originates (e.g. the inbound-email acknowledgement
/// enqueued by usp_FinanceEmail_CreateUnassignedTicket) carry the exact same chrome
/// as backend-composed emails. The logo is referenced as <c>cid:finance-logo</c>;
/// OutboxWorker attaches the matching inline image (Assets/finance-logo.png) at send.
///
/// The wrap is applied in OutboxWorker.SendViaGraphAsync and is idempotent: bodies
/// the backend already wrapped (full HTML documents carrying the sentinel) pass
/// through untouched, so only the poller's raw fragments get branded.
/// Keep in sync with backend/Services/FinanceEmailLetterhead.cs.
/// </summary>
public static class FinanceEmailLetterhead
{
    // Stamped at the top of every wrapped body so a second pass is a no-op.
    public const string Sentinel = "<!--fin-lh-->";

    private const string Navy   = "#0F2B5B";
    private const string Green  = "#2E7D32";
    private const string Silver = "#D1D5DB";

    /// <summary>True if the body already carries the letterhead or is a full HTML document.</summary>
    public static bool IsWrapped(string? body) =>
        !string.IsNullOrEmpty(body) &&
        (body.Contains(Sentinel, StringComparison.OrdinalIgnoreCase) ||
         body.Contains("<html", StringComparison.OrdinalIgnoreCase));

    /// <summary>Wraps an inner content fragment in the Ali &amp; Sons letterhead. Idempotent.</summary>
    public static string Wrap(string? innerHtml, long? ticketId = null)
    {
        var inner = innerHtml ?? string.Empty;
        if (IsWrapped(inner)) return inner;   // already a full doc / already wrapped

        var reference = ticketId.HasValue
            ? $@"<br/>Reference:&nbsp;<span style=""background:#F1F5F9;border-radius:4px;padding:2px 8px;font-family:Consolas,Menlo,monospace;font-size:12px;color:{Navy};"">FIN-{ticketId.Value}</span>"
            : string.Empty;

        return $@"{Sentinel}<!DOCTYPE html><html><head><meta charset=""utf-8""><meta name=""viewport"" content=""width=device-width,initial-scale=1""><style>
body{{margin:0;padding:0;background:#EEF1F5;font-family:Arial,Helvetica,sans-serif;line-height:1.6;color:#333;}}
.fin-shell{{max-width:640px;margin:0 auto;background:#FFFFFF;}}
.fin-content{{padding:24px 28px;color:#333;font-size:14px;}}
.fin-content h2{{font-size:17px;color:{Navy};margin:0 0 10px 0;font-family:Georgia,'Times New Roman',serif;}}
.fin-content p{{margin:0 0 12px 0;}}
.card{{background:#F8FAFC;padding:14px 16px;border-left:4px solid {Navy};margin:14px 0;border-radius:0 4px 4px 0;}}
.meta{{color:#555;font-size:13px;margin:2px 0;}}
.btn{{display:inline-block;padding:10px 22px;background:{Navy};color:#ffffff !important;text-decoration:none;border-radius:4px;font-weight:bold;}}
</style></head>
<body><div class=""fin-shell"">
<!-- top ribbon -->
<table cellpadding=""0"" cellspacing=""0"" border=""0"" style=""width:100%;border-collapse:collapse;"">
  <tr>
    <td width=""32%"" style=""height:8px;background:{Silver};line-height:0;font-size:0;"">&nbsp;</td>
    <td width=""68%"" style=""height:8px;background:{Green};line-height:0;font-size:0;"">&nbsp;</td>
  </tr>
</table>
<!-- logo + wordmark band -->
<table cellpadding=""0"" cellspacing=""0"" border=""0"" style=""width:100%;background:#FFFFFF;border-bottom:1px solid #E5EAF0;border-collapse:collapse;"">
  <tr>
    <td style=""padding:18px 28px;"">
      <table cellpadding=""0"" cellspacing=""0"" border=""0"">
        <tr>
          <td style=""vertical-align:middle;padding-right:14px;"">
            <img src=""cid:finance-logo"" width=""46"" height=""46"" alt=""Ali & Sons"" style=""display:block;border:0;"" />
          </td>
          <td style=""vertical-align:middle;font-family:Georgia,'Times New Roman',serif;"">
            <div style=""font-size:20px;font-weight:600;color:{Navy};letter-spacing:.3px;"">Ali &amp; Sons</div>
            <div style=""font-size:12px;color:{Green};letter-spacing:1px;text-transform:uppercase;"">Finance Desk</div>
          </td>
        </tr>
      </table>
    </td>
  </tr>
</table>
<!-- content -->
<div class=""fin-content"">{inner}</div>
<!-- sign-off -->
<table cellpadding=""0"" cellspacing=""0"" border=""0"" style=""width:100%;background:#FFFFFF;border-collapse:collapse;"">
  <tr>
    <td style=""padding:0 28px 20px 28px;"">
      <hr style=""border:none;border-top:1px solid #E5EAF0;margin:8px 0 14px 0;"" />
      <p style=""margin:0;font-size:13px;color:#6B7280;"">
        Thank you and have a nice day.<br/><br/>
        <strong style=""color:{Navy};font-family:Georgia,'Times New Roman',serif;font-weight:600;"">Finance Department</strong><br/>
        <span style=""color:{Green};"">Ali &amp; Sons Holding</span>
      </p>
    </td>
  </tr>
</table>
<!-- disclaimer -->
<table cellpadding=""0"" cellspacing=""0"" border=""0"" style=""width:100%;background:#F6F8FB;border-top:2px solid {Green};border-collapse:collapse;"">
  <tr>
    <td style=""padding:14px 28px;font-size:11px;color:#9CA3AF;text-align:center;"">
      This email was sent from the <strong>Ali &amp; Sons</strong> Finance Ticketing System.{reference}<br/>
      You can reply directly to this email to add a note to the ticket.
    </td>
  </tr>
</table>
</div></body></html>";
    }
}
