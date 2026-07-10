/* =============================================================================
   2026-07-07  V2 SLA-email gate: allow MIGRATED IN-PROGRESS tickets, lock down legacy
   -----------------------------------------------------------------------------
   RUN AGAINST: FSS_ServiceDesk_V2 (the new system).
   Two changes, both to guarantee V2 only ever SLA-emails the RIGHT tickets:

   (A) usp_FinanceSla_DispatchWarnings: remove the `WORKORDERID >= 2026000000`
       floor. SLA eligibility now rests purely on STATUS + DUE DATE:
         - s.ISPENDING = 1 AND s.STATUSSTOPCLOCK = 0  => only "In Progress" (status 1);
           excludes Closed(3)/Completed(4)/Cancelled(602) and On-Hold(2)/Unassigned(600).
         - DUEBYTIME IS NOT NULL                       => never emails no-date tickets.
         - DUEBYTIME > @now                            => never emails already-breached
                                                          (so migration causes NO retro spam).
       Net: new-system AND migrated OPEN tickets with a valid, future due date get SLA
       warnings; everything closed / on-hold / unassigned / no-date / breached / archived
       (archive lives outside dbo.WorkOrder) is excluded.

   (B) Neutralize the legacy ManageEngine SLA senders in V2 so no legacy code path can
       ever queue SLA mail here. V2 uses Finance_EmailOutbox + the Graph poller only.
   Idempotent (CREATE OR ALTER). Reversible: legacy bodies restorable from source control.
   ============================================================================= */
SET NOCOUNT ON;
GO

-- (A) -------------------------------------------------------------------------
CREATE OR ALTER PROCEDURE dbo.usp_FinanceSla_DispatchWarnings
    @frontendBaseUrl NVARCHAR(200) = N'https://fss.ali-sons.com',
    @now             DATETIME      = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    IF @now IS NULL SET @now = GETDATE();
    SET @frontendBaseUrl = RTRIM(LEFT(ISNULL(@frontendBaseUrl, N''), 200));
    IF RIGHT(@frontendBaseUrl, 1) = N'/' SET @frontendBaseUrl = LEFT(@frontendBaseUrl, LEN(@frontendBaseUrl) - 1);

    DECLARE @lhHead NVARCHAR(MAX) = N'<!--fin-lh--><!DOCTYPE html><html><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><style>'
        + N'body{margin:0;padding:0;background:#EEF1F5;font-family:Arial,Helvetica,sans-serif;line-height:1.6;color:#333;}'
        + N'.fin-shell{max-width:640px;margin:0 auto;background:#FFFFFF;}'
        + N'.fin-content{padding:24px 28px;color:#333;font-size:14px;}'
        + N'.fin-content h2{font-size:17px;color:#0F2B5B;margin:0 0 10px 0;font-family:Georgia,''Times New Roman'',serif;}'
        + N'.fin-content p{margin:0 0 12px 0;}'
        + N'.card{background:#F8FAFC;padding:14px 16px;border-left:4px solid #0F2B5B;margin:14px 0;border-radius:0 4px 4px 0;}'
        + N'.meta{color:#555;font-size:13px;margin:2px 0;}'
        + N'.btn{display:inline-block;padding:10px 22px;background:#0F2B5B;color:#ffffff !important;text-decoration:none;border-radius:4px;font-weight:bold;}'
        + N'.due{color:#B42318;font-weight:bold;}'
        + N'</style></head><body><div class="fin-shell">'
        + N'<table cellpadding="0" cellspacing="0" border="0" style="width:100%;border-collapse:collapse;"><tr>'
        + N'<td width="32%" style="height:8px;background:#D1D5DB;line-height:0;font-size:0;">&nbsp;</td>'
        + N'<td width="68%" style="height:8px;background:#2E7D32;line-height:0;font-size:0;">&nbsp;</td></tr></table>'
        + N'<table cellpadding="0" cellspacing="0" border="0" style="width:100%;background:#FFFFFF;border-bottom:1px solid #E5EAF0;border-collapse:collapse;"><tr>'
        + N'<td style="padding:18px 28px;"><table cellpadding="0" cellspacing="0" border="0"><tr>'
        + N'<td style="vertical-align:middle;padding-right:14px;"><img src="cid:finance-logo" width="46" height="46" alt="Ali & Sons" style="display:block;border:0;" /></td>'
        + N'<td style="vertical-align:middle;font-family:Georgia,''Times New Roman'',serif;">'
        + N'<div style="font-size:20px;font-weight:600;color:#0F2B5B;letter-spacing:.3px;">Ali &amp; Sons</div>'
        + N'<div style="font-size:12px;color:#2E7D32;letter-spacing:1px;text-transform:uppercase;">Finance Desk</div>'
        + N'</td></tr></table></td></tr></table><div class="fin-content">';

    DECLARE @lhFootA NVARCHAR(MAX) = N'</div>'
        + N'<table cellpadding="0" cellspacing="0" border="0" style="width:100%;background:#FFFFFF;border-collapse:collapse;"><tr>'
        + N'<td style="padding:0 28px 20px 28px;"><hr style="border:none;border-top:1px solid #E5EAF0;margin:8px 0 14px 0;" />'
        + N'<p style="margin:0;font-size:13px;color:#6B7280;">Thank you and have a nice day.<br/><br/>'
        + N'<strong style="color:#0F2B5B;font-family:Georgia,''Times New Roman'',serif;font-weight:600;">Finance Department</strong><br/>'
        + N'<span style="color:#2E7D32;">Ali &amp; Sons Holding</span></p></td></tr></table>'
        + N'<table cellpadding="0" cellspacing="0" border="0" style="width:100%;background:#F6F8FB;border-top:2px solid #2E7D32;border-collapse:collapse;"><tr>'
        + N'<td style="padding:14px 28px;font-size:11px;color:#9CA3AF;text-align:center;">'
        + N'This email was sent from the <strong>Ali &amp; Sons</strong> Finance Ticketing System.';
    DECLARE @lhFootB NVARCHAR(MAX) = N'<br/>You can reply directly to this email to add a note to the ticket.'
        + N'</td></tr></table></div></body></html>';

    ;WITH active AS (
        SELECT  w.WORKORDERID, w.TITLE, w.DUEBYTIME, w.CATEGORYID, w.PRIORITYID,
                tech.Emp_EmailID  AS RecipientEmail,
                tech.TECHNICIAN_NAME AS RecipientName,
                DATEDIFF(MINUTE, @now, w.DUEBYTIME) AS RemainingMin
        FROM dbo.WorkOrder w
        INNER JOIN dbo.StatusDefinition s ON w.STATUSID = s.STATUSID
        INNER JOIN dbo.Technicians tech   ON w.TECHNICIANID = tech.TECHNICIANID AND ISNULL(tech.ISDELETED, 0) = 0
        WHERE s.ISPENDING = 1 AND s.STATUSSTOPCLOCK = 0   -- ONLY In-Progress (status 1); excludes Closed/Completed/Cancelled/On-Hold/Unassigned
          -- NOTE: no WORKORDERID floor. New-system AND migrated tickets qualify;
          --       the status + due-date guards below keep it to open, dated, not-yet-breached ones.
          AND w.DUEBYTIME IS NOT NULL                     -- never email tickets with no due date
          AND w.DUEBYTIME > @now                          -- never email already-breached (no retro spam on migrated tickets)
          AND tech.Emp_EmailID IS NOT NULL
          AND LEN(LTRIM(RTRIM(tech.Emp_EmailID))) > 3
          AND CHARINDEX('@', tech.Emp_EmailID) > 1
          AND w.SlaPausedSince IS NULL
          AND NOT EXISTS (SELECT 1 FROM dbo.Finance_TicketTasks tk
                          WHERE tk.ParentWorkOrderId = w.WORKORDERID AND tk.Status = N'Awaiting Approval')
    ),
    banded AS (
        SELECT a.*, th.ThresholdId, th.MinutesBeforeDue, th.Name AS StageName, th.Label AS StageLabel
        FROM active a
        CROSS APPLY (
            SELECT TOP 1 t.ThresholdId, t.MinutesBeforeDue, t.Name, t.Label
            FROM dbo.Finance_SlaWarningThreshold t
            WHERE t.IsActive = 1 AND t.MinutesBeforeDue >= a.RemainingMin
            ORDER BY t.MinutesBeforeDue ASC
        ) th
    )
    SELECT
        b.WORKORDERID, b.ThresholdId, b.MinutesBeforeDue, b.RecipientEmail, b.DUEBYTIME,
        Subject = N'' + b.StageName + N' | Ticket #' + CAST(b.WORKORDERID AS NVARCHAR(20))
                  + N' is due in ' + b.StageLabel + N' | ' + LEFT(ISNULL(b.TITLE, N'(no subject)'), 120)
                  + N' [FIN-' + CAST(b.WORKORDERID AS NVARCHAR(20)) + N']',
        HtmlBody =
            @lhHead
            + N'<h2>' + b.StageName + N': ticket due soon</h2>'
            + N'<p>Ticket <strong>#' + CAST(b.WORKORDERID AS NVARCHAR(20)) + N'</strong> assigned to you is approaching its SLA due time. '
            + N'Please action it before the deadline to avoid a breach.</p>'
            + N'<div class="card">'
            + N'<p class="meta">Ticket: #' + CAST(b.WORKORDERID AS NVARCHAR(20))
                  + ISNULL(N' &middot; ' + dbo.fn_FinHtmlEncode(b.TITLE), N'') + N'</p>'
            + ISNULL(N'<p class="meta">Category: ' + dbo.fn_FinHtmlEncode(c.CATEGORYNAME) + N'</p>', N'')
            + ISNULL(N'<p class="meta">Priority: ' + dbo.fn_FinHtmlEncode(p.PRIORITYNAME) + N'</p>', N'')
            + ISNULL(N'<p class="meta">Assignee: ' + dbo.fn_FinHtmlEncode(b.RecipientName) + N'</p>', N'')
            + N'<p class="meta">Due: <span class="due">' + FORMAT(b.DUEBYTIME, N'dd MMM yyyy, HH:mm') + N'</span></p>'
            + N'<p class="meta">Time remaining: <span class="due">'
                  + CASE WHEN b.RemainingMin >= 60
                         THEN CAST(b.RemainingMin / 60 AS NVARCHAR(10)) + N'h ' + CAST(b.RemainingMin % 60 AS NVARCHAR(10)) + N'm'
                         ELSE CAST(b.RemainingMin AS NVARCHAR(10)) + N'm' END
                  + N'</span></p>'
            + N'</div>'
            + N'<p style="margin-top:18px;"><a href="' + @frontendBaseUrl + N'/tickets/' + CAST(b.WORKORDERID AS NVARCHAR(20))
                  + N'" class="btn">View ticket</a></p>'
            + @lhFootA
            + N'<br/>Reference:&nbsp;<span style="background:#F1F5F9;border-radius:4px;padding:2px 8px;font-family:Consolas,Menlo,monospace;font-size:12px;color:#0F2B5B;">FIN-'
                  + CAST(b.WORKORDERID AS NVARCHAR(20)) + N'</span>'
            + @lhFootB
    INTO #due
    FROM banded b
    LEFT JOIN dbo.CategoryDefinition c ON b.CATEGORYID = c.CATEGORYID
    LEFT JOIN dbo.PriorityDefinition p ON b.PRIORITYID = p.PRIORITYID
    WHERE NOT EXISTS (
        SELECT 1 FROM dbo.Finance_SlaWarningLog l
        WHERE l.WorkOrderId = b.WORKORDERID AND l.ThresholdId = b.ThresholdId
    );

    DECLARE @enqueued TABLE (
        OutboxId INT, WorkOrderId BIGINT, ThresholdId INT,
        MinutesBeforeDue INT, RecipientEmail NVARCHAR(320), DueByTime DATETIME
    );

    IF EXISTS (SELECT 1 FROM #due)
    BEGIN
        BEGIN TRAN;

        MERGE INTO dbo.Finance_EmailOutbox AS tgt
        USING #due AS src
        ON 1 = 0
        WHEN NOT MATCHED THEN
            INSERT (workOrderId, mode, toEmail, subject, htmlBody, status)
            VALUES (src.WORKORDERID, N'sla-warning', src.RecipientEmail, src.Subject, src.HtmlBody, N'queued')
        OUTPUT inserted.id, src.WORKORDERID, src.ThresholdId, src.MinutesBeforeDue, src.RecipientEmail, src.DUEBYTIME
            INTO @enqueued (OutboxId, WorkOrderId, ThresholdId, MinutesBeforeDue, RecipientEmail, DueByTime);

        INSERT INTO dbo.Finance_SlaWarningLog (WorkOrderId, ThresholdId, MinutesBeforeDue, RecipientEmail, DueByTime, OutboxId)
        SELECT WorkOrderId, ThresholdId, MinutesBeforeDue, RecipientEmail, DueByTime, OutboxId FROM @enqueued;

        COMMIT TRAN;
    END

    DROP TABLE #due;

    SELECT OutboxId, WorkOrderId, ThresholdId, MinutesBeforeDue, RecipientEmail, DueByTime
    FROM @enqueued
    ORDER BY WorkOrderId;
END
GO

-- (B) Lock down legacy ManageEngine SLA senders in V2 (no-op; V2 uses Finance_EmailOutbox) ----
CREATE OR ALTER PROCEDURE dbo.sp_send_email_on_sla_violation AS
BEGIN
    SET NOCOUNT ON;
    RETURN;   -- disabled in V2 2026-07-07: SLA email is owned by usp_FinanceSla_DispatchWarnings
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_send_SLA_warning_notification AS
BEGIN
    SET NOCOUNT ON;
    RETURN;   -- disabled in V2 2026-07-07: SLA email is owned by usp_FinanceSla_DispatchWarnings
END
GO
