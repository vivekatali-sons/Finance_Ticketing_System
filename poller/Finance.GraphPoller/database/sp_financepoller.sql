-- ============================================================================
-- Finance.GraphPoller — schema + stored procedures (SP-only data access).
-- Idempotent: tables guarded by IF OBJECT_ID, columns by COL_LENGTH, procs are
-- CREATE OR ALTER. Auto-installed at poller boot (split on GO). Safe to re-run.
--
-- Inbound (thread-only): usp_FinanceEmail_IngestReply correlates a reply to an
-- existing ticket by the [FIN-{id}] subject token, then by Graph conversationId,
-- and appends it to WO_Conversation. Unmatched mail returns NoMatch (dropped).
-- Outbound: Finance_EmailOutbox is drained by the poller via Graph sendMail.
-- ============================================================================

-- ── Tables ──────────────────────────────────────────────────────────────────
IF OBJECT_ID('dbo.Finance_PollerState') IS NULL
CREATE TABLE dbo.Finance_PollerState (
    [key]     NVARCHAR(100) NOT NULL PRIMARY KEY,
    [value]   NVARCHAR(MAX) NOT NULL,
    updatedAt DATETIME2     NOT NULL DEFAULT SYSUTCDATETIME()
);
GO

IF OBJECT_ID('dbo.Finance_EmailOutbox') IS NULL
CREATE TABLE dbo.Finance_EmailOutbox (
    id            INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    workOrderId   BIGINT         NULL,
    mode          NVARCHAR(30)   NULL,            -- notification | reply | status
    toEmail       NVARCHAR(1000) NOT NULL,
    ccEmail       NVARCHAR(1000) NULL,
    bccEmail      NVARCHAR(1000) NULL,
    subject       NVARCHAR(1000) NULL,
    htmlBody      NVARCHAR(MAX)  NULL,
    inReplyTo     NVARCHAR(998)  NULL,            -- RFC 5322 message-id for threading
    attachmentIds NVARCHAR(MAX)  NULL,            -- JSON array of Finance_EmailOutboxAttachment ids
    status        NVARCHAR(20)   NOT NULL DEFAULT 'queued', -- queued|sending|sent|failed|cancelled
    messageId     NVARCHAR(255)  NULL,
    provider      NVARCHAR(20)   NULL,
    errorMessage  NVARCHAR(1000) NULL,
    retryCount    INT            NOT NULL DEFAULT 0,
    sentAt        DATETIME2      NULL,
    createdAt     DATETIME2      NOT NULL DEFAULT SYSUTCDATETIME(),
    updatedAt     DATETIME2      NOT NULL DEFAULT SYSUTCDATETIME()
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_FinanceEmailOutbox_Status' AND object_id = OBJECT_ID('dbo.Finance_EmailOutbox'))
    CREATE INDEX IX_FinanceEmailOutbox_Status ON dbo.Finance_EmailOutbox(status, id);
GO
-- Audit timestamp (idempotent add for tables created before this column existed).
IF COL_LENGTH('dbo.Finance_EmailOutbox', 'sentAt') IS NULL
    ALTER TABLE dbo.Finance_EmailOutbox ADD sentAt DATETIME2 NULL;
GO

IF OBJECT_ID('dbo.Finance_EmailOutboxAttachment') IS NULL
CREATE TABLE dbo.Finance_EmailOutboxAttachment (
    id            INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    originalName  NVARCHAR(400)  NULL,
    mimetype      NVARCHAR(200)  NULL,
    contentBase64 NVARCHAR(MAX)  NULL,
    createdAt     DATETIME2      NOT NULL DEFAULT SYSUTCDATETIME()
);
GO

IF OBJECT_ID('dbo.Finance_EmailIngestionLog') IS NULL
CREATE TABLE dbo.Finance_EmailIngestionLog (
    id                INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    graphMessageId    NVARCHAR(255)  NOT NULL,
    internetMessageId NVARCHAR(255)  NULL,
    fromEmail         NVARCHAR(320)  NULL,
    subject           NVARCHAR(1000) NULL,
    receivedAt        DATETIMEOFFSET NULL,
    decision          NVARCHAR(50)   NULL,   -- threaded|already_logged|skipped_*|error
    reason            NVARCHAR(500)  NULL,
    workOrderId       BIGINT         NULL,
    isRead            BIT            NULL,
    source            NVARCHAR(20)   NULL,
    createdAt         DATETIMEOFFSET NOT NULL DEFAULT SYSDATETIMEOFFSET()
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'UX_FinanceEmailIngestionLog_MsgId' AND object_id = OBJECT_ID('dbo.Finance_EmailIngestionLog'))
    CREATE UNIQUE INDEX UX_FinanceEmailIngestionLog_MsgId ON dbo.Finance_EmailIngestionLog(graphMessageId);
GO

IF OBJECT_ID('dbo.Finance_EmailInboundAttachment') IS NULL
CREATE TABLE dbo.Finance_EmailInboundAttachment (
    id            INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    conversationId BIGINT        NOT NULL,
    workOrderId   BIGINT         NULL,
    originalName  NVARCHAR(400)  NULL,
    mimeType      NVARCHAR(200)  NULL,
    sizeBytes     INT            NULL,
    contentBase64 NVARCHAR(MAX)  NULL,
    createdAt     DATETIME2      NOT NULL DEFAULT SYSUTCDATETIME()
);
GO

IF OBJECT_ID('dbo.Finance_EmailThread') IS NULL
CREATE TABLE dbo.Finance_EmailThread (
    graphConversationId NVARCHAR(255) NOT NULL PRIMARY KEY,
    workOrderId         BIGINT        NOT NULL,
    updatedAt           DATETIME2     NOT NULL DEFAULT SYSUTCDATETIME()
);
GO

-- Correlation/dedup column on the existing conversation table.
IF COL_LENGTH('dbo.WO_Conversation', 'ExternalMessageId') IS NULL
    ALTER TABLE dbo.WO_Conversation ADD ExternalMessageId NVARCHAR(255) NULL;
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_WOConversation_ExternalMessageId' AND object_id = OBJECT_ID('dbo.WO_Conversation'))
    CREATE INDEX IX_WOConversation_ExternalMessageId ON dbo.WO_Conversation(ExternalMessageId) WHERE ExternalMessageId IS NOT NULL;
GO

-- ── Poller state ──────────────────────────────────────────────────────────────
CREATE OR ALTER PROCEDURE dbo.usp_FinancePoller_GetState
    @key NVARCHAR(100)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT [value] FROM dbo.Finance_PollerState WHERE [key] = @key;
END
GO

CREATE OR ALTER PROCEDURE dbo.usp_FinancePoller_SetState
    @key   NVARCHAR(100),
    @value NVARCHAR(MAX)
AS
BEGIN
    SET NOCOUNT ON;
    MERGE dbo.Finance_PollerState AS t
    USING (SELECT @key AS k, @value AS v) AS s ON t.[key] = s.k
    WHEN MATCHED THEN UPDATE SET [value] = s.v, updatedAt = SYSUTCDATETIME()
    WHEN NOT MATCHED THEN INSERT ([key], [value]) VALUES (s.k, s.v);
END
GO

-- ── Outbox ────────────────────────────────────────────────────────────────────
CREATE OR ALTER PROCEDURE dbo.usp_FinanceOutbox_Enqueue
    @workOrderId   BIGINT        = NULL,
    @mode          NVARCHAR(30)  = NULL,
    @toEmail       NVARCHAR(1000),
    @ccEmail       NVARCHAR(1000) = NULL,
    @bccEmail      NVARCHAR(1000) = NULL,
    @subject       NVARCHAR(1000) = NULL,
    @htmlBody      NVARCHAR(MAX)  = NULL,
    @inReplyTo     NVARCHAR(998)  = NULL,
    @attachmentIds NVARCHAR(MAX)  = NULL
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO dbo.Finance_EmailOutbox (workOrderId, mode, toEmail, ccEmail, bccEmail, subject, htmlBody, inReplyTo, attachmentIds, status)
    VALUES (@workOrderId, @mode, @toEmail, @ccEmail, @bccEmail, @subject, @htmlBody, @inReplyTo, @attachmentIds, 'queued');
    SELECT CAST(SCOPE_IDENTITY() AS INT) AS id;
END
GO

-- GO-LIVE FLOOR (critical). This SP is re-applied on EVERY poller boot, so this guard
-- MUST live here — if it only exists in the prod DB it is silently reverted on restart
-- and the whole historical backlog is emailed to real staff/vendors.
--   * @goLive: only send mail for tickets CREATED at/after go-live. Migrated/legacy
--     tickets keep their queued rows forever (harmless, never sent).
--   * terminal suppression: don't send ack/created/assigned mail for a ticket that is
--     already Closed(3) / Completed(4) / Cancelled(602).
--   * recipient denylist: never email a system mailbox. HR's ServiceDesk opened a ticket for
--     every notification we sent it and emailed us back, which opened a Finance ticket, forever
--     (2026-07-10). Table-driven so a new address needs no redeploy.
IF OBJECT_ID('dbo.Finance_EmailSuppressedRecipient','U') IS NULL
    CREATE TABLE dbo.Finance_EmailSuppressedRecipient (
        Id          INT IDENTITY(1,1) PRIMARY KEY,
        Pattern     NVARCHAR(200) NOT NULL UNIQUE,   -- LIKE pattern, matched against toEmail
        Reason      NVARCHAR(400) NULL,
        IsActive    BIT NOT NULL CONSTRAINT DF_FESR_IsActive DEFAULT(1),
        CreatedDate DATETIME NOT NULL CONSTRAINT DF_FESR_Created DEFAULT(GETDATE())
    );
GO

CREATE OR ALTER PROCEDURE dbo.usp_FinanceOutbox_FetchPending
    @batchSize INT = 25
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @goLive DATETIME = '2026-07-07T13:00:00';
    -- Hard legacy cutoff: nothing about a pre-2026 ticket (FY2023/24/25 migrated records)
    -- may EVER be emailed, even if that ticket is still technically open. Those are dead
    -- history; notifying on them reads as old-system spam to the recipient.
    DECLARE @legacyCutoff DATETIME = '2026-01-01T00:00:00';

    -- LOOP BREAKER. Retire anything addressed to a system mailbox BEFORE it can be claimed.
    -- Cancel rather than skip, so suppressed rows cannot accumulate as permanently 'queued'.
    UPDATE ob
        SET status = 'cancelled', updatedAt = SYSUTCDATETIME()
    FROM dbo.Finance_EmailOutbox ob
    WHERE ob.status = 'queued'
      AND EXISTS (SELECT 1 FROM dbo.Finance_EmailSuppressedRecipient d
                  WHERE d.IsActive = 1 AND LOWER(ob.toEmail) LIKE d.Pattern);

    -- SCHEDULED BACKLOG release. Notifications that failed during the Auto-Submitted header
    -- incident (2026-07-16) are parked as status='scheduled'. After the release time they are
    -- metered back into 'queued' a few per tick, so the catch-up trickles out over the morning
    -- instead of blasting at once. retryCount is reset (they sit at the cap).
    DECLARE @release DATETIME = TRY_CONVERT(DATETIME,
        (SELECT TOP 1 SettingValue FROM dbo.Finance_PollerSetting WHERE SettingKey='OutboxScheduledReleaseUtc'));
    IF @release IS NOT NULL AND SYSUTCDATETIME() >= @release
    BEGIN
        DECLARE @schedBatch INT = TRY_CONVERT(INT, (SELECT TOP 1 SettingValue FROM dbo.Finance_PollerSetting WHERE SettingKey='OutboxScheduledBatchSize'));
        IF @schedBatch IS NULL OR @schedBatch < 1 SET @schedBatch = 2;
        ;WITH nextBatch AS (
            SELECT TOP (@schedBatch) * FROM dbo.Finance_EmailOutbox WITH (ROWLOCK, READPAST, UPDLOCK)
            WHERE status='scheduled' ORDER BY id ASC)
        UPDATE nextBatch SET status='queued', retryCount=0, updatedAt=SYSUTCDATETIME();
    END

    ;WITH claimed AS (
        SELECT TOP (@batchSize) ob.*
        FROM dbo.Finance_EmailOutbox ob WITH (ROWLOCK, READPAST, UPDLOCK)
        WHERE ob.status = 'queued'
          -- second line of defence: a row enqueued after the cancel above must still not be sent
          AND NOT EXISTS (SELECT 1 FROM dbo.Finance_EmailSuppressedRecipient d
                          WHERE d.IsActive = 1 AND LOWER(ob.toEmail) LIKE d.Pattern)
          AND EXISTS (SELECT 1 FROM dbo.WorkOrder w
                      WHERE w.WORKORDERID = ob.workOrderId
                        AND (
                              -- (a) Post-go-live tickets: unchanged. Everything sends except a
                              --     terminal ticket's create/assign acknowledgements.
                              ( w.CREATEDTIME >= @goLive
                                AND NOT (w.STATUSID IN (3,4,602) AND ob.mode IN ('ack','TicketCreated','TicketAssigned')) )
                              OR
                              -- (b) Pre-go-live tickets that are STILL OPEN: the go-live floor was
                              --     meant to mute the OLD backlog, not real work happening now. So a
                              --     fresh workflow notification (approval / reply / task + assignment
                              --     event) on a still-open old ticket must still send. Old closure
                              --     notices (TicketClosed/Cancelled/Resolved) are NOT listed here, so
                              --     they stay suppressed and never spam.
                              ( w.STATUSID NOT IN (3,4,602)
                                AND w.CREATEDTIME >= @legacyCutoff   -- never FY2023/24/25 legacy records
                                AND ob.mode IN ('ApprovalRequired','Request_approval','ConversationReply',
                                                'TaskAssigned','TaskRejected','TaskOnHold','TaskApproved',
                                                'AllTasksCompleted','TicketAssigned','TicketReassigned') )
                            ))
        ORDER BY ob.id ASC
    )
    UPDATE claimed
        SET status = 'sending', updatedAt = SYSUTCDATETIME()
    OUTPUT inserted.id, inserted.workOrderId, inserted.mode, inserted.toEmail,
           inserted.ccEmail, inserted.bccEmail, inserted.subject, inserted.htmlBody,
           inserted.inReplyTo, inserted.retryCount, inserted.attachmentIds;
END
GO

CREATE OR ALTER PROCEDURE dbo.usp_FinanceOutbox_MarkSent
    @id        INT,
    @messageId NVARCHAR(255) = NULL,
    @provider  NVARCHAR(20)  = 'graph'
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE dbo.Finance_EmailOutbox
        SET status = 'sent', messageId = @messageId, provider = @provider,
            errorMessage = NULL, sentAt = SYSUTCDATETIME(), updatedAt = SYSUTCDATETIME()
    WHERE id = @id;
END
GO

CREATE OR ALTER PROCEDURE dbo.usp_FinanceOutbox_MarkFailed
    @id           INT,
    @errorMessage NVARCHAR(1000)
AS
BEGIN
    SET NOCOUNT ON;
    -- Auto-retry transient failures up to 3 attempts; then park as 'failed'.
    UPDATE dbo.Finance_EmailOutbox
        SET status       = CASE WHEN ISNULL(retryCount, 0) + 1 >= 3 THEN 'failed' ELSE 'queued' END,
            errorMessage = LEFT(@errorMessage, 1000),
            retryCount   = ISNULL(retryCount, 0) + 1,
            updatedAt    = SYSUTCDATETIME()
    WHERE id = @id;
END
GO

CREATE OR ALTER PROCEDURE dbo.usp_FinanceOutbox_RequeueStuck
    @stuckSeconds INT = 60
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE dbo.Finance_EmailOutbox
        SET status = 'queued', updatedAt = SYSUTCDATETIME()
    WHERE status = 'sending'
      AND DATEDIFF(SECOND, updatedAt, SYSUTCDATETIME()) > @stuckSeconds;
    SELECT @@ROWCOUNT AS requeued;
END
GO

CREATE OR ALTER PROCEDURE dbo.usp_FinanceOutbox_GetAttachments
    @ids NVARCHAR(MAX)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT a.id, a.originalName, a.mimetype, a.contentBase64
    FROM dbo.Finance_EmailOutboxAttachment a
    INNER JOIN STRING_SPLIT(@ids, ',') s ON TRY_CONVERT(INT, LTRIM(RTRIM(s.value))) = a.id;
END
GO

-- Staged by the backend (one row per "Send Email" attachment); returns the new id.
CREATE OR ALTER PROCEDURE dbo.usp_FinanceOutbox_AddAttachment
    @originalName  NVARCHAR(400),
    @mimetype      NVARCHAR(200) = NULL,
    @contentBase64 NVARCHAR(MAX)
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO dbo.Finance_EmailOutboxAttachment (originalName, mimetype, contentBase64)
    VALUES (@originalName, @mimetype, @contentBase64);
    SELECT CAST(SCOPE_IDENTITY() AS INT) AS id;
END
GO

-- ── Ingestion audit log ─────────────────────────────────────────────────────
CREATE OR ALTER PROCEDURE dbo.usp_FinanceEmailIngestionLog_Insert
    @graphMessageId    NVARCHAR(255),
    @internetMessageId NVARCHAR(255) = NULL,
    @fromEmail         NVARCHAR(320) = NULL,
    @subject           NVARCHAR(1000) = NULL,
    @receivedAt        DATETIMEOFFSET = NULL,
    @decision          NVARCHAR(50)  = NULL,
    @reason            NVARCHAR(500) = NULL,
    @workOrderId       BIGINT        = NULL,
    @isRead            BIT           = NULL,
    @source            NVARCHAR(20)  = 'poller'
AS
BEGIN
    SET NOCOUNT ON;
    MERGE dbo.Finance_EmailIngestionLog AS t
    USING (SELECT @graphMessageId AS gid) AS s ON t.graphMessageId = s.gid
    WHEN MATCHED THEN UPDATE SET
        internetMessageId = @internetMessageId, fromEmail = @fromEmail, subject = @subject,
        receivedAt = @receivedAt, decision = @decision, reason = @reason,
        workOrderId = @workOrderId, isRead = @isRead, source = @source
    WHEN NOT MATCHED THEN INSERT
        (graphMessageId, internetMessageId, fromEmail, subject, receivedAt, decision, reason, workOrderId, isRead, source)
        VALUES (@graphMessageId, @internetMessageId, @fromEmail, @subject, @receivedAt, @decision, @reason, @workOrderId, @isRead, @source);
END
GO

CREATE OR ALTER PROCEDURE dbo.usp_FinanceEmail_SaveInboundAttachment
    @conversationId BIGINT,
    @workOrderId    BIGINT = NULL,
    @originalName   NVARCHAR(400),
    @mimeType       NVARCHAR(200),
    @sizeBytes      INT,
    @contentBase64  NVARCHAR(MAX)
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO dbo.Finance_EmailInboundAttachment (conversationId, workOrderId, originalName, mimeType, sizeBytes, contentBase64)
    VALUES (@conversationId, @workOrderId, @originalName, @mimeType, @sizeBytes, @contentBase64);
END
GO

-- ── The ingest heart: thread an inbound reply onto its ticket ────────────────
CREATE OR ALTER PROCEDURE dbo.usp_FinanceEmail_IngestReply
    @messageId      NVARCHAR(255),
    @conversationId NVARCHAR(255) = NULL,
    @subject        NVARCHAR(1000) = NULL,
    @fromEmail      NVARCHAR(320) = NULL,
    @fromName       NVARCHAR(320) = NULL,
    @bodyText       NVARCHAR(MAX) = NULL,
    @bodyHtml       NVARCHAR(MAX) = NULL,
    @ccRecipients   NVARCHAR(MAX) = NULL,
    @toRecipients   NVARCHAR(MAX) = NULL,
    @receivedAt     DATETIMEOFFSET = NULL,
    @createOnly     BIT = 0          -- accepted for signature parity; dedup makes re-runs idempotent
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    -- 1. Dedup on Graph message id (idempotent across live + reconcile runs).
    IF EXISTS (SELECT 1 FROM dbo.WO_Conversation WHERE ExternalMessageId = @messageId)
    BEGIN
        SELECT 'Duplicate' AS result, CAST(NULL AS BIGINT) AS workOrderId, CAST(NULL AS BIGINT) AS conversationId;
        RETURN;
    END

    DECLARE @WOID BIGINT = NULL;

    -- 2a. Correlate via the [FIN-{id}] subject token (most reliable — we stamp it on every outbound).
    DECLARE @pos INT = CHARINDEX('[FIN-', @subject);
    IF @pos > 0
    BEGIN
        DECLARE @rest NVARCHAR(100) = SUBSTRING(@subject, @pos + 5, 60);
        DECLARE @close INT = CHARINDEX(']', @rest);
        IF @close > 1
        BEGIN
            DECLARE @num NVARCHAR(50) = LEFT(@rest, @close - 1);
            IF LEN(@num) > 0 AND @num NOT LIKE '%[^0-9]%'
                SET @WOID = TRY_CONVERT(BIGINT, @num);
        END
    END

    -- Validate the ticket actually exists.
    IF @WOID IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.WorkOrder WHERE WORKORDERID = @WOID)
        SET @WOID = NULL;

    -- 2b. Fallback: Graph conversationId → ticket (populated on prior threading).
    IF @WOID IS NULL AND @conversationId IS NOT NULL AND LEN(@conversationId) > 0
        SELECT @WOID = workOrderId FROM dbo.Finance_EmailThread WHERE graphConversationId = @conversationId;

    -- 3. No correlation — thread-only means we drop it (logged by the poller).
    IF @WOID IS NULL
    BEGIN
        SELECT 'NoMatch' AS result, CAST(NULL AS BIGINT) AS workOrderId, CAST(NULL AS BIGINT) AS conversationId;
        RETURN;
    END

    -- 4. Append the reply to the ticket's conversation thread.
    DECLARE @body  NVARCHAR(MAX) = COALESCE(NULLIF(@bodyHtml, N''), @bodyText, N'');
    DECLARE @title VARCHAR(1000) = LEFT(ISNULL(@subject, '(no subject)'), 1000);
    DECLARE @by    VARCHAR(50)   = LEFT(ISNULL(@fromEmail, 'email'), 50);
    DECLARE @when  DATETIME      = ISNULL(CONVERT(DATETIME, SWITCHOFFSET(@receivedAt, DATEPART(TZOFFSET, SYSDATETIMEOFFSET()))), GETDATE());

    BEGIN TRAN;

    INSERT INTO dbo.WO_Conversation (WOID, Conv_To, Conv_CC, Conv_Title, [Description], Created_By, Created_On, ExternalMessageId)
    VALUES (@WOID, LEFT(ISNULL(@toRecipients, ''), 1000), LEFT(ISNULL(@ccRecipients, ''), 1000), @title, @body, @by, @when, @messageId);

    DECLARE @newId BIGINT = SCOPE_IDENTITY();

    -- recieved_emailid drives the IsIncoming flag in usp_Conversation_ListByWorkOrderId
    -- (non-null & non-zero => incoming). Stamp it with the row's own id.
    UPDATE dbo.WO_Conversation SET recieved_emailid = @newId WHERE Id = @newId;

    -- Remember the Graph conversation → ticket mapping for replies that later lose the token.
    IF @conversationId IS NOT NULL AND LEN(@conversationId) > 0
        MERGE dbo.Finance_EmailThread AS t
        USING (SELECT @conversationId AS cid, @WOID AS wo) AS s ON t.graphConversationId = s.cid
        WHEN MATCHED THEN UPDATE SET workOrderId = s.wo, updatedAt = SYSUTCDATETIME()
        WHEN NOT MATCHED THEN INSERT (graphConversationId, workOrderId) VALUES (s.cid, s.wo);

    -- A reply just came back → resume the SLA clock if this ticket was paused
    -- awaiting one, crediting the awaited time back to the due date. No-op when
    -- the ticket wasn't paused.
    EXEC dbo.usp_FinanceSla_ResumeFromReply @WorkOrderId = @WOID, @ByEmail = @fromEmail;

    COMMIT TRAN;

    SELECT 'Threaded' AS result, @WOID AS workOrderId, @newId AS conversationId;
END
GO

-- ── Diagnostics counters ─────────────────────────────────────────────────────
CREATE OR ALTER PROCEDURE dbo.usp_FinancePoller_Diagnostics
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        (SELECT COUNT(*) FROM dbo.Finance_EmailOutbox WHERE status = 'queued')  AS outboxQueued,
        (SELECT COUNT(*) FROM dbo.Finance_EmailOutbox WHERE status = 'sending') AS outboxSending,
        (SELECT COUNT(*) FROM dbo.Finance_EmailOutbox WHERE status = 'sent'  AND sentAt > DATEADD(HOUR, -24, SYSUTCDATETIME())) AS outboxSent24h,
        (SELECT COUNT(*) FROM dbo.Finance_EmailOutbox WHERE status = 'failed') AS outboxFailed,
        (SELECT COUNT(*) FROM dbo.Finance_EmailIngestionLog WHERE decision = 'threaded'         AND createdAt > DATEADD(HOUR, -24, SYSDATETIMEOFFSET())) AS threaded24h,
        (SELECT COUNT(*) FROM dbo.Finance_EmailIngestionLog WHERE decision = 'skipped_no_match' AND createdAt > DATEADD(HOUR, -24, SYSDATETIMEOFFSET())) AS noMatch24h,
        (SELECT COUNT(*) FROM dbo.Finance_EmailIngestionLog WHERE decision = 'error'            AND createdAt > DATEADD(HOUR, -24, SYSDATETIMEOFFSET())) AS errors24h;
END
GO

-- ============================================================================
-- SLA warning emails — staged "due soon" reminders to the ticket assignee.
-- Canonical copy in database/migrations/2026-06-22-sla-warning-emails.sql.
-- The SlaWarningWorker calls usp_FinanceSla_DispatchWarnings on a timer; it
-- finds tickets that just crossed a warning stage, enqueues the email into
-- Finance_EmailOutbox (the OutboxWorker sends it), and logs the send — all in
-- one transaction. Stages are data (Finance_SlaWarningThreshold); the
-- UNIQUE(WorkOrderId,ThresholdId) log makes each stage send at most once.
-- ============================================================================
IF COL_LENGTH('dbo.WorkOrder', 'SlaPausedSince') IS NULL
    ALTER TABLE dbo.WorkOrder ADD SlaPausedSince DATETIME NULL;
GO

IF OBJECT_ID('dbo.Finance_SlaWarningThreshold') IS NULL
CREATE TABLE dbo.Finance_SlaWarningThreshold (
    ThresholdId      INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    Name             NVARCHAR(60)  NOT NULL,
    MinutesBeforeDue INT           NOT NULL,
    Label            NVARCHAR(60)  NOT NULL,
    IsActive         BIT           NOT NULL DEFAULT 1,
    SortOrder        INT           NOT NULL DEFAULT 0,
    CONSTRAINT UQ_SlaWarningThreshold_Minutes UNIQUE (MinutesBeforeDue)
);
GO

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

IF OBJECT_ID('dbo.Finance_SlaWarningLog') IS NULL
CREATE TABLE dbo.Finance_SlaWarningLog (
    id               INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    WorkOrderId      BIGINT        NOT NULL,
    ThresholdId      INT           NOT NULL,
    MinutesBeforeDue INT           NULL,
    RecipientEmail   NVARCHAR(320) NULL,
    DueByTime        DATETIME      NULL,
    OutboxId         INT           NULL,
    SentAt           DATETIME2     NOT NULL DEFAULT SYSUTCDATETIME(),
    CONSTRAINT UQ_SlaWarningLog UNIQUE (WorkOrderId, ThresholdId)
);
GO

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
        WHERE s.ISPENDING = 1 AND s.STATUSSTOPCLOCK = 0
          AND w.DUEBYTIME IS NOT NULL
          AND w.DUEBYTIME > @now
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

-- ============================================================================
-- SLA pause/resume around email exchanges (auto "waiting on requester").
-- Canonical copy in database/migrations/2026-06-22-sla-pause-resume-email.sql.
-- Pause is called by the backend conversation-reply path when the technician
-- sends an email; resume is called by usp_FinanceEmail_IngestReply below when a
-- reply threads back. On resume DUEBYTIME is pushed out by the paused duration.
-- ============================================================================
CREATE OR ALTER PROCEDURE dbo.usp_FinanceSla_PauseForEmail
    @WorkOrderId BIGINT,
    @UserId      BIGINT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Now DATETIME = GETDATE();
    DECLARE @Due DATETIME, @Paused DATETIME, @Pending BIT, @StopClock BIT;

    SELECT @Due = w.DUEBYTIME, @Paused = w.SlaPausedSince,
           @Pending = s.ISPENDING, @StopClock = s.STATUSSTOPCLOCK
    FROM dbo.WorkOrder w
    JOIN dbo.StatusDefinition s ON w.STATUSID = s.STATUSID
    WHERE w.WORKORDERID = @WorkOrderId;

    IF @Due IS NULL OR @Paused IS NOT NULL OR ISNULL(@Pending, 0) = 0 OR ISNULL(@StopClock, 0) = 1
        RETURN;

    UPDATE dbo.WorkOrder SET SlaPausedSince = @Now
    WHERE WORKORDERID = @WorkOrderId AND SlaPausedSince IS NULL;

    INSERT INTO dbo.WO_update_history (WOID, Field_name, Field_desc, Old_value, New_nValue, Updated_by, Updated_on)
    VALUES (@WorkOrderId, N'SLA Paused', N'SLA paused awaiting requester reply', NULL,
            N'SLA paused | awaiting requester reply (email sent)',
            CONVERT(VARCHAR(50), ISNULL(@UserId, 0)), @Now);
END
GO

CREATE OR ALTER PROCEDURE dbo.usp_FinanceSla_ResumeFromReply
    @WorkOrderId BIGINT,
    @ByEmail     NVARCHAR(320) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Now DATETIME = GETDATE();
    DECLARE @Since DATETIME;

    SELECT @Since = SlaPausedSince FROM dbo.WorkOrder WHERE WORKORDERID = @WorkOrderId;

    -- Status round-trip: a reply takes an On-Hold (email-waiting) ticket back to
    -- In Progress, whether or not a numeric SLA was paused.
    DECLARE @OnHold INT, @InProg INT;
    SELECT TOP 1 @OnHold = STATUSID FROM dbo.StatusDefinition WHERE STATUSNAME LIKE '%Hold%' ORDER BY STATUSID;
    SELECT TOP 1 @InProg = STATUSID FROM dbo.StatusDefinition WHERE STATUSNAME LIKE '%Progress%' ORDER BY STATUSID;
    IF @OnHold IS NOT NULL AND @InProg IS NOT NULL
       AND EXISTS (SELECT 1 FROM dbo.WorkOrder WHERE WORKORDERID = @WorkOrderId AND STATUSID = @OnHold)
    BEGIN
        UPDATE dbo.WorkOrder SET STATUSID = @InProg WHERE WORKORDERID = @WorkOrderId AND STATUSID = @OnHold;
        INSERT INTO dbo.WO_update_history (WOID, Field_name, Field_desc, Old_value, New_nValue, Updated_by, Updated_on)
        VALUES (@WorkOrderId, N'Status Changed', N'Ticket resumed from On Hold on requester reply',
                N'On Hold', N'In Progress | requester replied', N'system', @Now);
    END

    -- Resume any task held for an email reply on this work order (mirrors the backend
    -- migration 2026-06-25-task-onhold-on-email.sql). Credits the paused task SLA,
    -- clears the markers, takes it back to In Progress, writes a task-timeline row.
    DECLARE @TaskRes TABLE (TaskId BIGINT, Title NVARCHAR(500), Mins INT);
    INSERT INTO @TaskRes (TaskId, Title, Mins)
    SELECT TaskId, Title, CASE WHEN OnHoldSince IS NOT NULL THEN DATEDIFF(MINUTE, OnHoldSince, @Now) ELSE 0 END
    FROM dbo.Finance_TicketTasks
    WHERE ParentWorkOrderId = @WorkOrderId AND EmailHoldSince IS NOT NULL;

    IF EXISTS (SELECT 1 FROM @TaskRes)
    BEGIN
        UPDATE t SET t.DueDate = CASE WHEN t.DueDate IS NOT NULL AND tr.Mins > 0 THEN DATEADD(MINUTE, tr.Mins, t.DueDate) ELSE t.DueDate END,
                     t.Status = N'In Progress', t.OnHoldSince = NULL, t.EmailHoldSince = NULL, t.ModifiedDate = @Now
        FROM dbo.Finance_TicketTasks t JOIN @TaskRes tr ON tr.TaskId = t.TaskId;
        INSERT INTO dbo.WO_update_history (WOID, Field_name, Field_desc, Old_value, New_nValue, Updated_by, Updated_on)
        SELECT @WorkOrderId, N'Task Resumed', N'Task resumed on reply (email answered)', NULL,
               LEFT(N'Task "' + tr.Title + N'" resumed from On Hold | reply received'
                    + CASE WHEN tr.Mins > 0 THEN N' (due +' + CAST(tr.Mins AS NVARCHAR(10)) + N'm)' ELSE N'' END, 300), N'system', @Now
        FROM @TaskRes tr;
    END

    IF @Since IS NULL RETURN;   -- not paused → SLA part is a no-op

    DECLARE @PausedMin INT = DATEDIFF(MINUTE, @Since, @Now);
    IF @PausedMin < 0 SET @PausedMin = 0;
    DECLARE @Dur NVARCHAR(40) =
          CASE WHEN @PausedMin >= 1440 THEN CAST(@PausedMin/1440 AS NVARCHAR(10)) + N'd ' ELSE N'' END
        + CASE WHEN (@PausedMin % 1440)/60 > 0 THEN CAST((@PausedMin % 1440)/60 AS NVARCHAR(10)) + N'h ' ELSE N'' END
        + CAST(@PausedMin % 60 AS NVARCHAR(10)) + N'm';

    UPDATE dbo.WorkOrder
        SET DUEBYTIME = CASE WHEN DUEBYTIME IS NOT NULL THEN DATEADD(MINUTE, @PausedMin, DUEBYTIME) ELSE DUEBYTIME END,
            SlaPausedSince = NULL
        WHERE WORKORDERID = @WorkOrderId;

    INSERT INTO dbo.WO_update_history (WOID, Field_name, Field_desc, Old_value, New_nValue, Updated_by, Updated_on)
    VALUES (@WorkOrderId, N'SLA Resumed', N'SLA resumed on requester reply', NULL,
            LEFT(N'SLA resumed | due date extended by ' + @Dur
                 + N' (awaited reply' + ISNULL(N' from ' + @ByEmail, N'') + N')', 300),
            N'system', @Now);
END
GO

-- ============================================================================
-- Unassigned inbound-email triage. When an inbound email matches NO existing
-- ticket, the poller creates an Unassigned ticket (status 600, no taxonomy) for
-- finance to triage. WHICH senders may open a ticket is DB-driven
-- (Finance_PollerSetting) so it changes on the fly with no redeploy. Same sender
-- + same subject on a still-open ticket threads instead of duplicating, and the
-- sender gets an acknowledgement email (queued to the outbox). Columns + status +
-- settings are guarded idempotently so the poller is self-sufficient on a fresh
-- DB. Idempotent on @messageId.
-- ============================================================================
IF COL_LENGTH('dbo.WorkOrder','ExternalRequesterEmail') IS NULL
    ALTER TABLE dbo.WorkOrder ADD ExternalRequesterEmail NVARCHAR(320) NULL;
GO
IF COL_LENGTH('dbo.WorkOrder','ExternalRequesterName') IS NULL
    ALTER TABLE dbo.WorkOrder ADD ExternalRequesterName NVARCHAR(320) NULL;
GO
IF NOT EXISTS (SELECT 1 FROM dbo.StatusDefinition WHERE STATUSID = 600)
    INSERT INTO dbo.StatusDefinition (STATUSID, STATUSNAME, ISPENDING, STATUSSTOPCLOCK, STATUSDESCRIPTION, ISDELETED, STATUSCOLOR)
    VALUES (600, N'Unassigned', 1, 1, N'Vendor email awaiting triage / assignment', 0, N'#F59E0B');
GO
-- Inbound sender policy config (key/value), changeable on the fly.
--   InboundCreatePolicy : 'all' (default) | 'external' | 'internal'
--   InternalDomains     : comma-separated domains treated as internal
IF OBJECT_ID('dbo.Finance_PollerSetting', 'U') IS NULL
    CREATE TABLE dbo.Finance_PollerSetting (
        SettingKey   NVARCHAR(100)  NOT NULL PRIMARY KEY,
        SettingValue NVARCHAR(MAX)  NULL,
        UpdatedAt    DATETIME2      NOT NULL CONSTRAINT DF_Finance_PollerSetting_UpdatedAt DEFAULT SYSUTCDATETIME()
    );
GO
IF NOT EXISTS (SELECT 1 FROM dbo.Finance_PollerSetting WHERE SettingKey = 'InboundCreatePolicy')
    INSERT INTO dbo.Finance_PollerSetting (SettingKey, SettingValue) VALUES ('InboundCreatePolicy', 'all');
IF NOT EXISTS (SELECT 1 FROM dbo.Finance_PollerSetting WHERE SettingKey = 'InternalDomains')
    INSERT INTO dbo.Finance_PollerSetting (SettingKey, SettingValue) VALUES ('InternalDomains', 'ali-sons.com');
GO
-- Strip leading Re:/Fw:/Fwd: (repeatedly) + lowercase, for subject equality match.
CREATE OR ALTER FUNCTION dbo.fn_NormalizeSubject(@s NVARCHAR(1000))
RETURNS NVARCHAR(1000)
AS
BEGIN
    DECLARE @r NVARCHAR(1000) = LTRIM(RTRIM(ISNULL(@s, N'')));
    DECLARE @changed BIT = 1;
    WHILE @changed = 1
    BEGIN
        SET @changed = 0;
        IF    @r LIKE 'RE:%'  BEGIN SET @r = LTRIM(STUFF(@r, 1, 3, N'')); SET @changed = 1; END
        ELSE IF @r LIKE 'FWD:%' BEGIN SET @r = LTRIM(STUFF(@r, 1, 4, N'')); SET @changed = 1; END
        ELSE IF @r LIKE 'FW:%'  BEGIN SET @r = LTRIM(STUFF(@r, 1, 3, N'')); SET @changed = 1; END
    END
    RETURN LOWER(@r);
END
GO
CREATE OR ALTER PROCEDURE dbo.usp_FinanceEmail_CreateUnassignedTicket
    @messageId      NVARCHAR(255),
    @conversationId NVARCHAR(255) = NULL,
    @subject        NVARCHAR(1000) = NULL,
    @fromEmail      NVARCHAR(320) = NULL,
    @fromName       NVARCHAR(320) = NULL,
    @bodyText       NVARCHAR(MAX) = NULL,
    @bodyHtml       NVARCHAR(MAX) = NULL,
    @ccRecipients   NVARCHAR(MAX) = NULL,
    @toRecipients   NVARCHAR(MAX) = NULL,
    @receivedAt     DATETIMEOFFSET = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    -- 1. Dedup on the Graph message id (idempotent across live + reconcile runs).
    IF EXISTS (SELECT 1 FROM dbo.WO_Conversation WHERE ExternalMessageId = @messageId)
    BEGIN
        SELECT 'Duplicate' AS result,
               (SELECT TOP 1 WOID FROM dbo.WO_Conversation WHERE ExternalMessageId = @messageId) AS workOrderId,
               (SELECT TOP 1 Id   FROM dbo.WO_Conversation WHERE ExternalMessageId = @messageId) AS conversationId;
        RETURN;
    END

    DECLARE @body      NVARCHAR(MAX) = COALESCE(NULLIF(@bodyHtml, N''), @bodyText, N'');
    DECLARE @title     VARCHAR(1000) = LEFT(ISNULL(NULLIF(@subject, N''), N'(no subject)'), 1000);
    DECLARE @by        VARCHAR(50)   = LEFT(ISNULL(@fromEmail, 'email'), 50);
    DECLARE @when      DATETIME      = ISNULL(CONVERT(DATETIME, SWITCHOFFSET(@receivedAt, DATEPART(TZOFFSET, SYSDATETIMEOFFSET()))), GETDATE());
    DECLARE @normInput NVARCHAR(1000) = dbo.fn_NormalizeSubject(@subject);

    -- 1b. DB-driven sender policy. Default 'all' => every sender opens a ticket.
    DECLARE @policy NVARCHAR(50) =
        LOWER(ISNULL((SELECT TOP 1 SettingValue FROM dbo.Finance_PollerSetting WHERE SettingKey = 'InboundCreatePolicy'), 'all'));
    DECLARE @internalDomains NVARCHAR(MAX) =
        LOWER(ISNULL((SELECT TOP 1 SettingValue FROM dbo.Finance_PollerSetting WHERE SettingKey = 'InternalDomains'), 'ali-sons.com'));
    DECLARE @domain NVARCHAR(320) =
        CASE WHEN CHARINDEX('@', ISNULL(@fromEmail, '')) > 0
             THEN LOWER(SUBSTRING(@fromEmail, CHARINDEX('@', @fromEmail) + 1, 320)) END;
    DECLARE @isInternal BIT =
        CASE WHEN @domain IS NOT NULL
              AND ',' + REPLACE(@internalDomains, ' ', '') + ',' LIKE '%,' + @domain + ',%'
             THEN 1 ELSE 0 END;

    IF (@policy = 'external' AND @isInternal = 1) OR (@policy = 'internal' AND @isInternal = 0)
    BEGIN
        SELECT 'Skipped' AS result, CAST(NULL AS BIGINT) AS workOrderId, CAST(NULL AS BIGINT) AS conversationId;
        RETURN;
    END

    -- 1c. Same sender + same subject + still-open ticket => thread onto it instead
    --     of opening a duplicate. Open = not Completed(3)/Resolved(4)/Cancelled(602).
    DECLARE @matchReqId BIGINT =
        (SELECT TOP 1 RequesterId FROM dbo.Requester WHERE Email_Address = @fromEmail ORDER BY RequesterId);
    DECLARE @existingWOID BIGINT = NULL;
    -- Automated senders (e.g. Oracle Fusion invoice notifications) reuse ONE subject for every
    -- distinct invoice; the same-subject merge below would otherwise collapse them all onto one
    -- ticket. Senders matched by Finance_PollerSetting 'NoSubjectMergeSenders' bypass the merge so
    -- each email opens its own ticket. graphMessageId dedup (top of SP) still blocks true re-fetches.
    DECLARE @noMerge NVARCHAR(MAX) = LOWER(ISNULL((SELECT TOP 1 SettingValue FROM dbo.Finance_PollerSetting WHERE SettingKey = 'NoSubjectMergeSenders'), ''));
    DECLARE @skipMerge BIT = CASE WHEN @noMerge <> '' AND EXISTS (
        SELECT 1 FROM STRING_SPLIT(@noMerge, ',') s
        WHERE LTRIM(RTRIM(s.value)) <> '' AND LOWER(ISNULL(@fromEmail, '')) LIKE '%' + LTRIM(RTRIM(s.value)) + '%'
    ) THEN 1 ELSE 0 END;
    IF @skipMerge = 0 AND @fromEmail IS NOT NULL AND LEN(@fromEmail) > 0
        SELECT TOP 1 @existingWOID = w.WORKORDERID
        FROM dbo.WorkOrder w
        WHERE w.STATUSID NOT IN (3, 4, 602)
          AND (w.ExternalRequesterEmail = @fromEmail OR (@matchReqId IS NOT NULL AND w.REQUESTERID = @matchReqId))
          AND dbo.fn_NormalizeSubject(w.TITLE) = @normInput
        ORDER BY w.WORKORDERID DESC;

    BEGIN TRY
        BEGIN TRAN;

        IF @existingWOID IS NOT NULL
        BEGIN
            INSERT INTO dbo.WO_Conversation (WOID, Conv_To, Conv_CC, Conv_Title, [Description], Created_By, Created_On, ExternalMessageId)
            VALUES (@existingWOID, LEFT(ISNULL(@toRecipients, ''), 1000), LEFT(ISNULL(@ccRecipients, ''), 1000),
                    @title, @body, @by, @when, @messageId);
            DECLARE @threadConv BIGINT = SCOPE_IDENTITY();
            UPDATE dbo.WO_Conversation SET recieved_emailid = @threadConv WHERE Id = @threadConv;

            INSERT INTO dbo.WO_update_history (WOID, Field_name, Old_value, New_nValue, Updated_by, Updated_on)
            VALUES (@existingWOID, N'Email', N'', N'Reply threaded from ' + ISNULL(@fromEmail, N'') + N' (same subject, open ticket)', @by, @when);

            COMMIT TRAN;
            SELECT 'Threaded' AS result, @existingWOID AS workOrderId, @threadConv AS conversationId;
            RETURN;
        END

        DECLARE @reqId BIGINT = NULL;
        IF @fromEmail IS NOT NULL AND LEN(@fromEmail) > 0
        BEGIN
            SELECT TOP 1 @reqId = RequesterId FROM dbo.Ext_Requester WHERE Email_Address = @fromEmail ORDER BY RequesterId;
            IF @reqId IS NULL
            BEGIN
                INSERT INTO dbo.Ext_Requester (First_Name, Last_Name, Ad_user, Logon_Name, Email_Address, Account_Status)
                VALUES (LEFT(ISNULL(NULLIF(@fromName, N''), @fromEmail), 100), N'', NULL, NULL, @fromEmail, N'Enabled');
                SET @reqId = SCOPE_IDENTITY();
            END
        END

        INSERT INTO dbo.WorkOrder (TITLE, DESCRIPTION, REQUESTERID, STATUSID, CREATEDTIME, ISPARENT,
                                   ExternalRequesterEmail, ExternalRequesterName)
        VALUES (@title, @body, @reqId, 600, @when, 0, @fromEmail, @fromName);
        DECLARE @WOID BIGINT = CAST(SCOPE_IDENTITY() AS BIGINT);

        INSERT INTO dbo.WO_Conversation (WOID, Conv_To, Conv_CC, Conv_Title, [Description], Created_By, Created_On, ExternalMessageId)
        VALUES (@WOID, LEFT(ISNULL(@toRecipients, ''), 1000), LEFT(ISNULL(@ccRecipients, ''), 1000), @title, @body, @by, @when, @messageId);
        DECLARE @newConv BIGINT = SCOPE_IDENTITY();
        UPDATE dbo.WO_Conversation SET recieved_emailid = @newConv WHERE Id = @newConv;

        IF @conversationId IS NOT NULL AND LEN(@conversationId) > 0
            MERGE dbo.Finance_EmailThread AS t
            USING (SELECT @conversationId AS cid, @WOID AS wo) AS s ON t.graphConversationId = s.cid
            WHEN MATCHED THEN UPDATE SET workOrderId = s.wo, updatedAt = SYSUTCDATETIME()
            WHEN NOT MATCHED THEN INSERT (graphConversationId, workOrderId) VALUES (s.cid, s.wo);

        INSERT INTO dbo.WO_update_history (WOID, Field_name, Old_value, New_nValue, Updated_by, Updated_on)
        VALUES (@WOID, N'Created', N'', N'Unassigned ticket created from inbound email ' + ISNULL(@fromEmail, N''), @by, @when);

        -- Acknowledge the sender (async via the outbox worker). [FIN-{id}] threads replies.
        IF @fromEmail IS NOT NULL AND LEN(@fromEmail) > 0
        BEGIN
            DECLARE @ackSubject NVARCHAR(1000) =
                LEFT(N'Re: ' + CONVERT(NVARCHAR(MAX), @title) + N' [FIN-' + CAST(@WOID AS NVARCHAR(20)) + N']', 1000);
            -- Inner fragment only; OutboxWorker wraps it in the Ali & Sons letterhead
            -- (header/footer + logo) at send time, so no chrome/sign-off here.
            DECLARE @ackBody NVARCHAR(MAX) =
                  N'<h2>We have received your email</h2>'
                + N'<p>Dear ' + ISNULL(NULLIF(@fromName, N''), N'there') + N',</p>'
                + N'<p>Thank you for contacting Ali &amp; Sons Finance. We have received your email and created ticket '
                + N'<strong>#' + CAST(@WOID AS NVARCHAR(20)) + N'</strong>. Our team will review it and respond shortly.</p>'
                + N'<p><strong>Subject:</strong> ' + CONVERT(NVARCHAR(MAX), @title) + N'</p>';

            INSERT INTO dbo.Finance_EmailOutbox (workOrderId, mode, toEmail, ccEmail, bccEmail, subject, htmlBody, inReplyTo, attachmentIds, status)
            VALUES (@WOID, N'ack', @fromEmail, NULL, NULL, @ackSubject, @ackBody, NULL, NULL, N'queued');
        END

        COMMIT TRAN;
        SELECT 'Created' AS result, @WOID AS workOrderId, @newConv AS conversationId;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRAN;
        THROW;
    END CATCH
END
GO
