-- ============================================================================
-- Ticket SLA pauses while the ticket has any open task; resumes when all tasks
-- are Completed/Cancelled (DUEBYTIME extended by the paused duration).
--   * Dedicated WorkOrder.TaskSlaPausedSince (does NOT collide with the email-reply
--     pause that uses SlaPausedSince).
--   * Driven by TR_FinTask_OneActive (fires on every task insert/update).
--   * Breach/overdue/escalation queries treat TaskSlaPausedSince as "paused"
--     (patched separately for the 3 large SPs).
-- Idempotent. SectionId 2 = AR (unrelated). Ticket & task SLAs are independent.
-- ============================================================================

-- 0. Dedicated ticket-pause column.
IF COL_LENGTH('dbo.WorkOrder','TaskSlaPausedSince') IS NULL
    ALTER TABLE dbo.WorkOrder ADD TaskSlaPausedSince DATETIME NULL;
GO

-- 1. Backfill: any currently-open ticket that already has an open task is paused now.
UPDATE w SET w.TaskSlaPausedSince = GETDATE()
FROM dbo.WorkOrder w
JOIN dbo.StatusDefinition s ON s.STATUSID = w.STATUSID
WHERE s.ISPENDING = 1
  AND w.TaskSlaPausedSince IS NULL
  AND EXISTS (SELECT 1 FROM dbo.Finance_TicketTasks t
              WHERE t.ParentWorkOrderId = w.WORKORDERID AND t.Status NOT IN (N'Completed', N'Cancelled'));
GO

-- 2. Re-create the task trigger: original one-active logic + ticket-level SLA pause/resume.
CREATE OR ALTER TRIGGER dbo.TR_FinTask_OneActive
ON dbo.Finance_TicketTasks
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF TRIGGER_NESTLEVEL(OBJECT_ID('dbo.TR_FinTask_OneActive')) > 1 RETURN;
    DECLARE @Now DATETIME = GETDATE();
    DECLARE @OnHoldWo INT = (SELECT TOP 1 STATUSID FROM dbo.StatusDefinition WHERE STATUSNAME LIKE '%Hold%' ORDER BY STATUSID);

    -- Every ticket whose tasks changed (for ticket-level SLA pause/resume).
    DECLARE @AllTix TABLE (WO BIGINT PRIMARY KEY);
    INSERT INTO @AllTix (WO) SELECT DISTINCT ParentWorkOrderId FROM inserted WHERE ParentWorkOrderId IS NOT NULL;

    -- ===== Ticket-level SLA pause/resume (independent of the task SLA) =====
    -- Open task count per affected ticket.
    DECLARE @OpenC TABLE (WO BIGINT PRIMARY KEY, OpenCnt INT);
    INSERT INTO @OpenC (WO, OpenCnt)
    SELECT a.WO, (SELECT COUNT(*) FROM dbo.Finance_TicketTasks t
                  WHERE t.ParentWorkOrderId = a.WO AND t.Status NOT IN (N'Completed', N'Cancelled'))
    FROM @AllTix a;

    -- Pause: ticket has open task(s) and is not already task-paused.
    DECLARE @Paused TABLE (WO BIGINT);
    UPDATE w SET w.TaskSlaPausedSince = @Now
    OUTPUT inserted.WORKORDERID INTO @Paused
    FROM dbo.WorkOrder w JOIN @OpenC o ON o.WO = w.WORKORDERID
    WHERE o.OpenCnt > 0 AND w.TaskSlaPausedSince IS NULL;
    INSERT INTO dbo.WO_update_history (WOID, Field_name, Field_desc, Old_value, New_nValue, Updated_by, Updated_on)
    SELECT WO, N'SLA Paused', N'Ticket SLA paused while task(s) in progress', NULL,
           N'Ticket SLA paused | work delegated to task(s), clock stops until all tasks complete', N'system', @Now
    FROM @Paused;

    -- Resume: ticket has no open task left and is task-paused -> extend DUEBYTIME by paused minutes.
    DECLARE @Resumed TABLE (WO BIGINT, Mins INT);
    UPDATE w SET w.DUEBYTIME = CASE WHEN w.DUEBYTIME IS NOT NULL AND DATEDIFF(MINUTE, w.TaskSlaPausedSince, @Now) > 0
                                    THEN DATEADD(MINUTE, DATEDIFF(MINUTE, w.TaskSlaPausedSince, @Now), w.DUEBYTIME)
                                    ELSE w.DUEBYTIME END,
                w.TaskSlaPausedSince = NULL
    OUTPUT inserted.WORKORDERID, DATEDIFF(MINUTE, deleted.TaskSlaPausedSince, @Now) INTO @Resumed
    FROM dbo.WorkOrder w JOIN @OpenC o ON o.WO = w.WORKORDERID
    WHERE o.OpenCnt = 0 AND w.TaskSlaPausedSince IS NOT NULL;
    INSERT INTO dbo.WO_update_history (WOID, Field_name, Field_desc, Old_value, New_nValue, Updated_by, Updated_on)
    SELECT WO, N'SLA Resumed', N'Ticket SLA resumed (all tasks completed)', NULL,
           LEFT(N'Ticket SLA resumed | all tasks done'
                + CASE WHEN Mins > 0 THEN N' (due +' + CAST(Mins AS NVARCHAR(10)) + N'm)' ELSE N'' END, 300), N'system', @Now
    FROM @Resumed;

    -- ===== One-active-task enforcement (unchanged behaviour) =====
    DECLARE @Tix TABLE (WO BIGINT PRIMARY KEY);
    INSERT INTO @Tix (WO)
    SELECT DISTINCT ParentWorkOrderId FROM inserted WHERE Status = N'In Progress'
    UNION
    SELECT DISTINCT d.ParentWorkOrderId FROM deleted d JOIN inserted i ON d.TaskId = i.TaskId
    WHERE d.Status = N'In Progress' AND i.Status <> N'In Progress';
    IF NOT EXISTS (SELECT 1 FROM @Tix) RETURN;

    -- A) A task just became active -> hold every OTHER In Progress task.
    DECLARE @Held TABLE (TaskId BIGINT, WO BIGINT, Title NVARCHAR(500));
    INSERT INTO @Held (TaskId, WO, Title)
    SELECT t.TaskId, t.ParentWorkOrderId, t.Title
    FROM dbo.Finance_TicketTasks t
    WHERE t.Status = N'In Progress'
      AND t.ParentWorkOrderId IN (SELECT ParentWorkOrderId FROM inserted WHERE Status = N'In Progress')
      AND t.TaskId NOT IN (SELECT TaskId FROM inserted WHERE Status = N'In Progress');
    UPDATE t SET t.Status = N'On Hold', t.OnHoldSince = ISNULL(t.OnHoldSince, @Now), t.ModifiedDate = @Now
    FROM dbo.Finance_TicketTasks t JOIN @Held h ON h.TaskId = t.TaskId;
    INSERT INTO dbo.WO_update_history (WOID, Field_name, Field_desc, Old_value, New_nValue, Updated_by, Updated_on)
    SELECT h.WO, N'Task On Hold', N'Task SLA paused (another task became active)', NULL,
           LEFT(N'Task "' + h.Title + N'" put on hold | SLA paused (only one task runs at a time)', 300), N'system', @Now
    FROM @Held h;

    -- B) Auto-promote next On Hold task when none active -- BUT NOT while the ticket is On Hold.
    DECLARE @Promote TABLE (TaskId BIGINT);
    INSERT INTO @Promote (TaskId)
    SELECT TaskId FROM (
        SELECT t.TaskId, ROW_NUMBER() OVER (PARTITION BY t.ParentWorkOrderId ORDER BY t.TaskId) AS rn
        FROM dbo.Finance_TicketTasks t
        JOIN dbo.WorkOrder w ON w.WORKORDERID = t.ParentWorkOrderId
        WHERE t.Status = N'On Hold'
          AND t.ParentWorkOrderId IN (SELECT WO FROM @Tix)
          AND (@OnHoldWo IS NULL OR w.STATUSID <> @OnHoldWo)
          AND NOT EXISTS (SELECT 1 FROM dbo.Finance_TicketTasks a WHERE a.ParentWorkOrderId = t.ParentWorkOrderId AND a.Status = N'In Progress')
    ) x WHERE x.rn = 1;
    UPDATE t SET t.Status = N'In Progress', t.ModifiedDate = @Now
    FROM dbo.Finance_TicketTasks t JOIN @Promote p ON p.TaskId = t.TaskId;

    -- C) Resume SLA for tasks now In Progress that were paused.
    DECLARE @Res TABLE (TaskId BIGINT, WO BIGINT, Title NVARCHAR(500), Mins INT);
    INSERT INTO @Res (TaskId, WO, Title, Mins)
    SELECT t.TaskId, t.ParentWorkOrderId, t.Title, DATEDIFF(MINUTE, t.OnHoldSince, @Now)
    FROM dbo.Finance_TicketTasks t
    WHERE t.Status = N'In Progress' AND t.OnHoldSince IS NOT NULL
      AND t.ParentWorkOrderId IN (SELECT WO FROM @Tix);
    UPDATE t SET t.DueDate = CASE WHEN t.DueDate IS NOT NULL AND r.Mins > 0 THEN DATEADD(MINUTE, r.Mins, t.DueDate) ELSE t.DueDate END,
                 t.OnHoldSince = NULL, t.ModifiedDate = @Now
    FROM dbo.Finance_TicketTasks t JOIN @Res r ON r.TaskId = t.TaskId;
    INSERT INTO dbo.WO_update_history (WOID, Field_name, Field_desc, Old_value, New_nValue, Updated_by, Updated_on)
    SELECT r.WO, N'Task Resumed', N'Task SLA resumed (now the active task)', NULL,
           LEFT(N'Task "' + r.Title + N'" resumed | SLA running again'
                + CASE WHEN r.Mins > 0 THEN N' (due +' + CAST(r.Mins AS NVARCHAR(10)) + N'm)' ELSE N'' END, 300), N'system', @Now
    FROM @Res r;

    -- D) Catch-all OnHoldSince stamp.
    UPDATE t SET t.OnHoldSince = @Now
    FROM dbo.Finance_TicketTasks t
    WHERE t.Status = N'On Hold' AND t.OnHoldSince IS NULL
      AND t.ParentWorkOrderId IN (SELECT WO FROM @Tix);
END
GO
