-- ============================================================================
-- SLA warning emails — staged "due soon" reminders to the ticket assignee.
--
-- WHAT IT DOES
--   A config table (Finance_SlaWarningThreshold) holds the warning stages. As a
--   ticket approaches its DUEBYTIME, the assignee gets one email per stage:
--       240 min  → "First reminder"   (4 hours before due)
--       120 min  → "Second reminder"  (2 hours before due)
--        60 min  → "Third reminder"   (1 hour  before due)
--        30 min  → "Final reminder"   (30 min  before due)
--   Stages are data — add/disable rows to change the cadence, no code change.
--
--   usp_FinanceSla_DispatchWarnings is the single atomic step the poller calls
--   on a timer: it finds tickets that just crossed a stage, ENQUEUES the email
--   into Finance_EmailOutbox (the same queue the OutboxWorker drains via Graph),
--   and records the send in Finance_SlaWarningLog — all in one transaction.
--
-- BAND LOGIC (each stage owns a time band, so exactly one email per band)
--   For a ticket with R minutes remaining (R>0), the stage chosen is the
--   SMALLEST MinutesBeforeDue that is still >= R. So the "4h" stage fires
--   anywhere in (2h, 4h], "2h" in (1h, 2h], etc. A ticket created with little
--   time left simply lands in the most-urgent applicable band — never a burst
--   of all four at once. The UNIQUE(WorkOrderId, ThresholdId) log guard makes
--   every stage send at most once, ever.
--
-- SCOPE / EXCLUSIONS (consistent with the rest of the system)
--   * Only OPEN, clock-RUNNING tickets  (StatusDefinition.ISPENDING = 1 AND
--     STATUSSTOPCLOCK = 0) — On Hold / Resolved / Cancelled are skipped, and an
--     on-hold ticket resumes its warnings when it comes back and re-enters a band.
--   * Only tickets with a DUEBYTIME and an assignee that has a real email.
--     AR/BRS items (no numeric SLA → no DUEBYTIME) are naturally skipped.
--   * Time basis is GETDATE() (local server time) to match how the rest of the
--     app computes "overdue" (DUEBYTIME < GETDATE()).
--
-- Idempotent: tables guarded by IF OBJECT_ID, seed via MERGE, proc CREATE OR
-- ALTER. Safe to re-run. Mirrored into poller/.../database/sp_financepoller.sql
-- so the poller auto-installs it on boot.
-- ============================================================================

-- The SLA-pause stamp (see 2026-06-22-sla-pause-resume-email.sql) — declared
-- here too (idempotent) so the dispatcher can reference it regardless of the
-- order the two migrations are applied in.
IF COL_LENGTH('dbo.WorkOrder', 'SlaPausedSince') IS NULL
    ALTER TABLE dbo.WorkOrder ADD SlaPausedSince DATETIME NULL;
GO

-- ── Config: the warning stages ──────────────────────────────────────────────
IF OBJECT_ID('dbo.Finance_SlaWarningThreshold') IS NULL
CREATE TABLE dbo.Finance_SlaWarningThreshold (
    ThresholdId      INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    Name             NVARCHAR(60)  NOT NULL,            -- "First reminder"
    MinutesBeforeDue INT           NOT NULL,            -- 240 / 120 / 60 / 30
    Label            NVARCHAR(60)  NOT NULL,            -- "4 hours" (human time phrase)
    IsActive         BIT           NOT NULL DEFAULT 1,
    SortOrder        INT           NOT NULL DEFAULT 0,
    CONSTRAINT UQ_SlaWarningThreshold_Minutes UNIQUE (MinutesBeforeDue)
);
GO

-- Seed / refresh the four stages (idempotent — keyed on MinutesBeforeDue).
MERGE dbo.Finance_SlaWarningThreshold AS t
USING (VALUES
        (N'First reminder',  240, N'4 hours',    1, 1),
        (N'Second reminder', 120, N'2 hours',    1, 2),
        (N'Third reminder',   60, N'1 hour',     1, 3),
        (N'Final reminder',   30, N'30 minutes', 1, 4)
      ) AS s (Name, MinutesBeforeDue, Label, IsActive, SortOrder)
   ON t.MinutesBeforeDue = s.MinutesBeforeDue
WHEN MATCHED THEN UPDATE SET t.Name = s.Name, t.Label = s.Label, t.SortOrder = s.SortOrder
WHEN NOT MATCHED THEN
    INSERT (Name, MinutesBeforeDue, Label, IsActive, SortOrder)
    VALUES (s.Name, s.MinutesBeforeDue, s.Label, s.IsActive, s.SortOrder);
GO

-- ── Audit / dedup: one row per (ticket, stage) actually sent ─────────────────
IF OBJECT_ID('dbo.Finance_SlaWarningLog') IS NULL
CREATE TABLE dbo.Finance_SlaWarningLog (
    id               INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    WorkOrderId      BIGINT        NOT NULL,
    ThresholdId      INT           NOT NULL,
    MinutesBeforeDue INT           NULL,
    RecipientEmail   NVARCHAR(320) NULL,
    DueByTime        DATETIME      NULL,
    OutboxId         INT           NULL,               -- FK-ish to Finance_EmailOutbox.id
    SentAt           DATETIME2     NOT NULL DEFAULT SYSUTCDATETIME(),
    CONSTRAINT UQ_SlaWarningLog UNIQUE (WorkOrderId, ThresholdId)  -- the "send once" guard
);
GO

-- ── Minimal HTML-encoder for free-text fields injected into the email body ───
CREATE OR ALTER FUNCTION dbo.fn_FinHtmlEncode (@s NVARCHAR(MAX))
RETURNS NVARCHAR(MAX)
AS
BEGIN
    IF @s IS NULL RETURN NULL;
    SET @s = REPLACE(@s, N'&', N'&amp;');
    SET @s = REPLACE(@s, N'<', N'&lt;');
    SET @s = REPLACE(@s, N'>', N'&gt;');
    SET @s = REPLACE(@s, N'"', N'&quot;');
    RETURN @s;
END
GO

-- ── The atomic dispatcher: find due warnings → enqueue → log ─────────────────
CREATE OR ALTER PROCEDURE dbo.usp_FinanceSla_DispatchWarnings
    @frontendBaseUrl NVARCHAR(200) = N'https://finance-ticketing-test.ali-sons.com',
    @now             DATETIME      = NULL   -- injectable for testing; defaults to GETDATE()
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    IF @now IS NULL SET @now = GETDATE();
    SET @frontendBaseUrl = RTRIM(LEFT(ISNULL(@frontendBaseUrl, N''), 200));
    IF RIGHT(@frontendBaseUrl, 1) = N'/' SET @frontendBaseUrl = LEFT(@frontendBaseUrl, LEN(@frontendBaseUrl) - 1);

    -- Standard Ali & Sons letterhead chrome (mirrors backend FinanceEmailLetterhead.cs).
    -- The cid:finance-logo reference makes the OutboxWorker attach the inline logo.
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

    -- 1. Candidates: open + clock running + assigned (real email) + before due +
    --    in a warning band + not already warned for that band.
    ;WITH active AS (
        SELECT  w.WORKORDERID, w.TITLE, w.DUEBYTIME, w.CATEGORYID, w.PRIORITYID,
                tech.Emp_EmailID  AS RecipientEmail,
                tech.TECHNICIAN_NAME AS RecipientName,
                DATEDIFF(MINUTE, @now, w.DUEBYTIME) AS RemainingMin
        FROM dbo.WorkOrder w
        INNER JOIN dbo.StatusDefinition s ON w.STATUSID = s.STATUSID
        INNER JOIN dbo.Technicians tech   ON w.TECHNICIANID = tech.TECHNICIANID AND ISNULL(tech.ISDELETED, 0) = 0
        WHERE s.ISPENDING = 1 AND s.STATUSSTOPCLOCK = 0
          AND w.DUEBYTIME IS NOT NULL
          AND w.DUEBYTIME > @now
          AND tech.Emp_EmailID IS NOT NULL
          AND LEN(LTRIM(RTRIM(tech.Emp_EmailID))) > 3
          AND CHARINDEX('@', tech.Emp_EmailID) > 1
          -- SLA paused (awaiting a requester reply) → no "due soon" warnings.
          AND w.SlaPausedSince IS NULL
          -- SLA paused while a task awaits approval → likewise skip.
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
            ORDER BY t.MinutesBeforeDue ASC          -- smallest band that still contains R = most urgent applicable
        ) th
    )
    SELECT
        b.WORKORDERID, b.ThresholdId, b.MinutesBeforeDue, b.RecipientEmail, b.DUEBYTIME,
        -- Subject: concise, with the [FIN-id] token so a reply threads back to the ticket.
        Subject = N'' + b.StageName + N' | Ticket #' + CAST(b.WORKORDERID AS NVARCHAR(20))
                  + N' is due in ' + b.StageLabel + N' | ' + LEFT(ISNULL(b.TITLE, N'(no subject)'), 120)
                  + N' [FIN-' + CAST(b.WORKORDERID AS NVARCHAR(20)) + N']',
        -- Full letterhead body.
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

        -- 2. Enqueue one outbox row per due warning; MERGE ON 1=0 so every #due
        --    row inserts, and OUTPUT can capture the source keys for the log.
        MERGE INTO dbo.Finance_EmailOutbox AS tgt
        USING #due AS src
        ON 1 = 0
        WHEN NOT MATCHED THEN
            INSERT (workOrderId, mode, toEmail, subject, htmlBody, status)
            VALUES (src.WORKORDERID, N'sla-warning', src.RecipientEmail, src.Subject, src.HtmlBody, N'queued')
        OUTPUT inserted.id, src.WORKORDERID, src.ThresholdId, src.MinutesBeforeDue, src.RecipientEmail, src.DUEBYTIME
            INTO @enqueued (OutboxId, WorkOrderId, ThresholdId, MinutesBeforeDue, RecipientEmail, DueByTime);

        -- 3. Record the sends (UNIQUE(WorkOrderId,ThresholdId) makes it send-once).
        INSERT INTO dbo.Finance_SlaWarningLog (WorkOrderId, ThresholdId, MinutesBeforeDue, RecipientEmail, DueByTime, OutboxId)
        SELECT WorkOrderId, ThresholdId, MinutesBeforeDue, RecipientEmail, DueByTime, OutboxId FROM @enqueued;

        COMMIT TRAN;
    END

    DROP TABLE #due;

    -- 4. Return what was dispatched (the worker logs this; 0 rows = nothing due).
    SELECT OutboxId, WorkOrderId, ThresholdId, MinutesBeforeDue, RecipientEmail, DueByTime
    FROM @enqueued
    ORDER BY WorkOrderId;
END
GO
