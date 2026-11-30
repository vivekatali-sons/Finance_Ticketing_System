/*  2026-07-16 | Scheduled backlog release for the outbound-email catch-up
    ------------------------------------------------------------------------
    CONTEXT
    On 2026-07-10 an `Auto-Submitted: auto-generated` header was added to every
    outbound notification during the HR email-loop cure. Microsoft Graph sendMail
    REJECTS any non-`x-` custom header ("header name 'Auto-Submitted' should start
    with 'x'"), so every message failed. The code fix (remove the bare header, keep
    the x- subset, harden the rejection guard) lives in the poller binary:
        poller/Finance.GraphPoller/Workers/OutboxWorker.cs
    That fix is CODE, not SQL | it only takes effect once the poller is redeployed.

    ~3,405 notifications failed and sit at retryCount = MaxRetryCount (the cap).
    A naive requeue re-fails instantly and would blast all 3,405 at once. Instead we
    park them as status='scheduled' and meter them back into 'queued' a few per tick
    AFTER a release time, so the catch-up trickles out over the morning.

    This file is the RECORD of what was applied live on PROD (FSS_ServiceDesk_V2 @
    10.171.1.2) on 2026-07-16. The SP body itself is maintained in
        poller/Finance.GraphPoller/database/sp_financepoller.sql
    which the poller RE-APPLIES to the DB on every boot | that is why the metering
    block MUST live in that file, not only here. Applying this file by hand on a
    fresh env reproduces the same state.

    NOTE: usp_FinanceOutbox_FetchPending is long; only the NEW metering block and the
    two settings rows are shown. Take the full, current SP body from
    poller/Finance.GraphPoller/database/sp_financepoller.sql.
*/

------------------------------------------------------------------------------
-- 1. Settings that drive the metering (idempotent upsert)
--    Release time is stored in UTC. 08:30 GST (Asia/Dubai, UTC+4) == 04:30 UTC.
------------------------------------------------------------------------------
MERGE dbo.Finance_PollerSetting AS t
USING (VALUES
    ('OutboxScheduledReleaseUtc', '2026-07-17T04:30:00'),  -- 08:30 GST, 2026-07-17
    ('OutboxScheduledBatchSize',  '2')                     -- rows promoted per tick
) AS s(SettingKey, SettingValue)
   ON t.SettingKey = s.SettingKey
WHEN MATCHED THEN UPDATE SET SettingValue = s.SettingValue
WHEN NOT MATCHED THEN INSERT (SettingKey, SettingValue) VALUES (s.SettingKey, s.SettingValue);

------------------------------------------------------------------------------
-- 2. Metering block added to usp_FinanceOutbox_FetchPending, placed BEFORE the
--    "claimed" CTE that hands rows to the worker. (Excerpt | see sp_financepoller.sql
--    for the surrounding SP.)
------------------------------------------------------------------------------
/*
    -- SCHEDULED BACKLOG release. Notifications that failed during the Auto-Submitted
    -- header incident (2026-07-16) are parked as status='scheduled'. After the release
    -- time they are metered back into 'queued' a few per tick, so the catch-up trickles
    -- out over the morning instead of blasting at once. retryCount is reset (they sit
    -- at the cap).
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
*/

------------------------------------------------------------------------------
-- 3. Backlog reclassification that was applied once (RECORD | already run on PROD).
--    Header-incident failures → 'scheduled' + retryCount reset; genuinely
--    undeliverable failures are LEFT as 'failed'.
------------------------------------------------------------------------------
/*
UPDATE dbo.Finance_EmailOutbox
   SET status = 'scheduled', retryCount = 0, updatedAt = SYSUTCDATETIME()
 WHERE status = 'failed'
   AND (errorMessage LIKE '%Auto-Submitted%' OR errorMessage LIKE '%should start with%');
-- ~3,405 rows moved; ~80 genuinely-undeliverable rows deliberately left as 'failed'.
*/
