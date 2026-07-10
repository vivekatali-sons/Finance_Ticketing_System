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

CREATE OR ALTER PROCEDURE dbo.usp_FinanceOutbox_FetchPending
    @batchSize INT = 25
AS
BEGIN
    SET NOCOUNT ON;
    ;WITH claimed AS (
        SELECT TOP (@batchSize) *
        FROM dbo.Finance_EmailOutbox WITH (ROWLOCK, READPAST, UPDLOCK)
        WHERE status = 'queued'
        ORDER BY id ASC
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
    DECLARE @when  DATETIME      = ISNULL(CONVERT(DATETIME, @receivedAt), GETDATE());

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
