-- ============================================================================
-- SLA pause/resume around email exchanges (auto "waiting on requester").
--
-- THE MODEL (mirrors the existing approval pause in 2026-06-10-task-sla-pause.sql)
--   * Technician uses "Send Email" on a ticket  → the SLA clock PAUSES. The team
--     is waiting on the requester, so that wait is not charged against the SLA.
--     We stamp WorkOrder.SlaPausedSince = now.
--   * A reply comes back (poller threads it onto the ticket) → the clock RESUMES:
--     we measure how long it was paused and push DUEBYTIME out by exactly that
--     duration, then clear SlaPausedSince. Net effect: the awaited time is
--     credited back to the team.
--   * Multiple sends before a reply keep the original pause start (one wait).
--     A reply when not paused is a no-op. Tickets with no DUEBYTIME (AR/BRS, no
--     numeric SLA) are skipped.
--   * Both events are written to the ticket timeline (WO_update_history, shown by
--     usp_WorkOrder_GetUpdateHistory as "SLA Paused" / "SLA Resumed" rows).
--
-- Pause is triggered from the backend conversation-reply path (manual sends
-- only — system notifications never pause). Resume is triggered from the poller
-- inbound ingest (usp_FinanceEmail_IngestReply EXECs usp_FinanceSla_ResumeFromReply).
--
-- Idempotent. Canonical copy of the two procs is mirrored into the poller's
-- sp_financepoller.sql so the poller self-installs them (the ingest SP calls
-- usp_FinanceSla_ResumeFromReply, so it must exist wherever the poller runs).
-- ============================================================================

-- The pause stamp: non-NULL ⇒ the SLA clock is currently paused (since that time).
IF COL_LENGTH('dbo.WorkOrder', 'SlaPausedSince') IS NULL
    ALTER TABLE dbo.WorkOrder ADD SlaPausedSince DATETIME NULL;
GO

-- ── Pause: called when the technician sends an email (needs more info) ────────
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

    -- Only pause an active, clock-running ticket that has a due date and isn't
    -- already paused. (Already paused / resolved / on-hold / no-SLA ⇒ no-op.)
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

-- ── Resume: called when a reply is threaded back onto the ticket ─────────────
CREATE OR ALTER PROCEDURE dbo.usp_FinanceSla_ResumeFromReply
    @WorkOrderId BIGINT,
    @ByEmail     NVARCHAR(320) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Now DATETIME = GETDATE();
    DECLARE @Since DATETIME;

    SELECT @Since = SlaPausedSince FROM dbo.WorkOrder WHERE WORKORDERID = @WorkOrderId;
    IF @Since IS NULL RETURN;   -- not paused → nothing to resume

    DECLARE @PausedMin INT = DATEDIFF(MINUTE, @Since, @Now);
    IF @PausedMin < 0 SET @PausedMin = 0;
    DECLARE @Dur NVARCHAR(40) =
          CASE WHEN @PausedMin >= 1440 THEN CAST(@PausedMin/1440 AS NVARCHAR(10)) + N'd ' ELSE N'' END
        + CASE WHEN (@PausedMin % 1440)/60 > 0 THEN CAST((@PausedMin % 1440)/60 AS NVARCHAR(10)) + N'h ' ELSE N'' END
        + CAST(@PausedMin % 60 AS NVARCHAR(10)) + N'm';

    -- Credit back the wait: push the due date out by the paused duration.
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
