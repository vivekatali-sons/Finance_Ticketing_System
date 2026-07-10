-- ============================================================================
-- Item 14 — "Send Email" puts the ticket On Hold (waiting on the requester), and
-- the requester's reply takes it back to In Progress.
--
--   * usp_WorkOrder_SetOnHoldForEmail: called from the conversation-reply path
--     AFTER the SLA pause. Moves an active ticket to On Hold + timeline row.
--     No-op when already On Hold / Resolved / Completed / Cancelled.
--   * usp_FinanceSla_ResumeFromReply (extended): on a threaded reply, flip the
--     status back On Hold -> In Progress (independent of the numeric-SLA credit,
--     so AR/BRS tickets round-trip too). Canonical copy mirrored into the poller's
--     sp_financepoller.sql.
-- Idempotent.
-- ============================================================================

CREATE OR ALTER PROCEDURE dbo.usp_WorkOrder_SetOnHoldForEmail
    @WorkOrderId BIGINT,
    @UserId      BIGINT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Now DATETIME = GETDATE();
    DECLARE @OnHold INT;
    SELECT TOP 1 @OnHold = STATUSID FROM dbo.StatusDefinition WHERE STATUSNAME LIKE '%Hold%' ORDER BY STATUSID;
    IF @OnHold IS NULL RETURN;

    DECLARE @Cur INT, @CurName NVARCHAR(100), @Stop BIT, @Pending BIT;
    SELECT @Cur = w.STATUSID, @CurName = s.STATUSNAME, @Stop = s.STATUSSTOPCLOCK, @Pending = s.ISPENDING
    FROM dbo.WorkOrder w
    JOIN dbo.StatusDefinition s ON w.STATUSID = s.STATUSID
    WHERE w.WORKORDERID = @WorkOrderId;

    -- Only move active, in-progress/assigned tickets. Already On Hold (stop-clock)
    -- or Resolved/Completed/Cancelled (stop-clock / not pending) ⇒ leave as-is.
    IF @Cur IS NULL OR @Cur = @OnHold OR ISNULL(@Pending, 0) = 0 OR ISNULL(@Stop, 0) = 1
        RETURN;

    UPDATE dbo.WorkOrder SET STATUSID = @OnHold WHERE WORKORDERID = @WorkOrderId;

    INSERT INTO dbo.WO_update_history (WOID, Field_name, Field_desc, Old_value, New_nValue, Updated_by, Updated_on)
    VALUES (@WorkOrderId, N'Status Changed', N'Ticket put On Hold (email sent, awaiting reply)',
            @CurName, N'On Hold | awaiting requester reply (email sent)',
            CONVERT(VARCHAR(50), ISNULL(@UserId, 0)), @Now);
END
GO

-- ── Resume on reply: credit SLA wait AND flip status On Hold -> In Progress ──────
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
