-- ============================================================================
-- Poller health monitor + downtime log
-- A backend BackgroundService checks poller health every few minutes and records
-- each check here. It detects:
--   * Poller DOWN     — heartbeat (Finance_PollerState 'finance.lastTickAt') is stale.
--   * Mailbox FULL    — recent outbox rows failed with ErrorQuotaExceeded / cannot submit.
-- On a problem it emails vivek.k + talal.sharief (once/day until healthy) and, when
-- the mailbox is full, auto-purges Sent Items to free quota (self-heal). On recovery
-- it logs the restore + downtime and sends a "back online" note.
-- ============================================================================

IF OBJECT_ID('dbo.Finance_PollerHealthLog','U') IS NULL
CREATE TABLE dbo.Finance_PollerHealthLog (
    Id               BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_Finance_PollerHealthLog PRIMARY KEY,
    CheckedAt        DATETIME2      NOT NULL CONSTRAINT DF_FPHL_CheckedAt DEFAULT (SYSUTCDATETIME()),
    Status           NVARCHAR(30)   NOT NULL,   -- Healthy | PollerDown | MailboxFull | Degraded
    PollerUp         BIT            NOT NULL,
    MailboxSendable  BIT            NOT NULL,
    QueueDepth       INT            NULL,
    LastTickAt       DATETIME2      NULL,
    LastSendAt       DATETIME2      NULL,
    Detail           NVARCHAR(1000) NULL,
    AlertSent        BIT            NOT NULL CONSTRAINT DF_FPHL_AlertSent DEFAULT (0),
    IncidentStartAt  DATETIME2      NULL        -- when the current unhealthy run began (NULL when healthy)
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name='IX_FPHL_CheckedAt' AND object_id=OBJECT_ID('dbo.Finance_PollerHealthLog'))
    CREATE INDEX IX_FPHL_CheckedAt ON dbo.Finance_PollerHealthLog(CheckedAt DESC);
GO

-- Snapshot the monitor needs to decide alerting: the most recent check's status +
-- incident start, the last time an alert was actually sent, and the last healthy time.
CREATE OR ALTER PROCEDURE dbo.usp_FinancePollerHealth_Status
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        (SELECT TOP 1 Status          FROM dbo.Finance_PollerHealthLog ORDER BY Id DESC) AS PrevStatus,
        (SELECT TOP 1 IncidentStartAt  FROM dbo.Finance_PollerHealthLog ORDER BY Id DESC) AS PrevIncidentStartAt,
        (SELECT MAX(CheckedAt) FROM dbo.Finance_PollerHealthLog WHERE AlertSent = 1)       AS LastAlertAt,
        (SELECT MAX(CheckedAt) FROM dbo.Finance_PollerHealthLog WHERE Status = 'Healthy')   AS LastHealthyAt;
END
GO

CREATE OR ALTER PROCEDURE dbo.usp_FinancePollerHealth_Record
    @Status NVARCHAR(30), @PollerUp BIT, @MailboxSendable BIT, @QueueDepth INT = NULL,
    @LastTickAt DATETIME2 = NULL, @LastSendAt DATETIME2 = NULL, @Detail NVARCHAR(1000) = NULL,
    @AlertSent BIT = 0, @IncidentStartAt DATETIME2 = NULL
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO dbo.Finance_PollerHealthLog (Status, PollerUp, MailboxSendable, QueueDepth, LastTickAt, LastSendAt, Detail, AlertSent, IncidentStartAt)
    VALUES (@Status, @PollerUp, @MailboxSendable, @QueueDepth, @LastTickAt, @LastSendAt, @Detail, @AlertSent, @IncidentStartAt);
END
GO

-- Signals the monitor reads to judge health (heartbeat + outbox state) in one call.
CREATE OR ALTER PROCEDURE dbo.usp_FinancePollerHealth_Signals
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        (SELECT TRY_CONVERT(DATETIME2, value) FROM dbo.Finance_PollerState WHERE [key]='finance.lastTickAt') AS LastTickAt,
        (SELECT COUNT(*) FROM dbo.Finance_EmailOutbox WHERE status='queued')                                   AS QueueDepth,
        (SELECT MAX(sentAt) FROM dbo.Finance_EmailOutbox WHERE status='sent')                                  AS LastSendAt,
        -- outbound failing on quota recently => mailbox full
        (SELECT COUNT(*) FROM dbo.Finance_EmailOutbox
          WHERE status IN ('failed','queued') AND updatedAt >= DATEADD(MINUTE,-15,SYSUTCDATETIME())
            AND (errorMessage LIKE '%QuotaExceeded%' OR errorMessage LIKE '%Cannot submit%'))                   AS RecentQuotaFailures;
END
GO
