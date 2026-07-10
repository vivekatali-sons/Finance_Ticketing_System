-- ============================================================================
-- Auto-resume the next task when the active one leaves (completed / cancelled /
-- sent for approval). Previously the one-active trigger only held OTHER tasks when
-- a task BECAME active; it didn't promote the next On Hold task when the active one
-- finished — so a held task's SLA stayed paused forever. Now:
--   * active task leaves In Progress  → oldest On Hold task on the ticket resumes
--     (its SLA resumes, due date extended by the paused duration, timeline updated).
-- Replaces the trigger from 2026-06-24-task-one-active-enforce.sql + data-fixes
-- tickets that are already stuck (no active task but an On Hold one).
-- Idempotent.
-- ============================================================================
CREATE OR ALTER TRIGGER dbo.TR_FinTask_OneActive
ON dbo.Finance_TicketTasks
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF TRIGGER_NESTLEVEL(OBJECT_ID('dbo.TR_FinTask_OneActive')) > 1 RETURN;
    DECLARE @Now DATETIME = GETDATE();

    -- Affected tickets: a task just BECAME active, or just LEFT active.
    DECLARE @Tix TABLE (WO BIGINT PRIMARY KEY);
    INSERT INTO @Tix (WO)
    SELECT DISTINCT ParentWorkOrderId FROM inserted WHERE Status = N'In Progress'
    UNION
    SELECT DISTINCT d.ParentWorkOrderId FROM deleted d JOIN inserted i ON d.TaskId = i.TaskId
    WHERE d.Status = N'In Progress' AND i.Status <> N'In Progress';
    IF NOT EXISTS (SELECT 1 FROM @Tix) RETURN;

    -- A) A task just became active → hold every OTHER In Progress task (pause SLA + timeline).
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

    -- B) Auto-promote: tickets now with NO In Progress but WITH On Hold → promote the
    --    oldest On Hold task to In Progress (active task finished/sent for approval).
    DECLARE @Promote TABLE (TaskId BIGINT);
    INSERT INTO @Promote (TaskId)
    SELECT TaskId FROM (
        SELECT t.TaskId, ROW_NUMBER() OVER (PARTITION BY t.ParentWorkOrderId ORDER BY t.TaskId) AS rn
        FROM dbo.Finance_TicketTasks t
        WHERE t.Status = N'On Hold'
          AND t.ParentWorkOrderId IN (SELECT WO FROM @Tix)
          AND NOT EXISTS (SELECT 1 FROM dbo.Finance_TicketTasks a WHERE a.ParentWorkOrderId = t.ParentWorkOrderId AND a.Status = N'In Progress')
    ) x WHERE x.rn = 1;
    UPDATE t SET t.Status = N'In Progress', t.ModifiedDate = @Now
    FROM dbo.Finance_TicketTasks t JOIN @Promote p ON p.TaskId = t.TaskId;

    -- C) Resume SLA for every task now In Progress on affected tickets that was paused.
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

    -- D) Catch-all: stamp OnHoldSince for any On Hold task missing it on affected tickets.
    UPDATE t SET t.OnHoldSince = @Now
    FROM dbo.Finance_TicketTasks t
    WHERE t.Status = N'On Hold' AND t.OnHoldSince IS NULL
      AND t.ParentWorkOrderId IN (SELECT WO FROM @Tix);
END
GO

-- Data fix: existing tickets stuck with an On Hold task and NO active task → resume the
-- oldest On Hold (the trigger above then runs SLA-resume + timeline on the promotion).
;WITH stuck AS (
    SELECT t.TaskId, ROW_NUMBER() OVER (PARTITION BY t.ParentWorkOrderId ORDER BY t.TaskId) AS rn
    FROM dbo.Finance_TicketTasks t
    WHERE t.Status = N'On Hold'
      AND NOT EXISTS (SELECT 1 FROM dbo.Finance_TicketTasks a WHERE a.ParentWorkOrderId = t.ParentWorkOrderId AND a.Status = N'In Progress')
)
UPDATE t SET t.Status = N'In Progress', t.ModifiedDate = GETDATE()
FROM dbo.Finance_TicketTasks t JOIN stuck s ON s.TaskId = t.TaskId WHERE s.rn = 1;
GO
