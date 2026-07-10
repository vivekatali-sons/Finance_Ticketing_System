-- =============================================================================
-- 2026-06-27-task-hold-reason.sql
--
-- Proper manual "Put on hold" for tasks:
--   * OnHoldReason column (mandatory reason captured on hold).
--   * usp_FinanceTask_UpdateStatus takes @OnHoldReason; rejects an empty reason on hold.
--   * TR_FinTask_OneActive fixed: a MANUAL hold (one that carries a reason) is never
--     auto-promoted back to active, and it fully pauses the ticket (no other task is
--     auto-promoted that round). Auto-holds (no reason, system "one-active" behaviour)
--     are unchanged. This is the root-cause fix for "Put on hold does nothing": the
--     trigger used to re-activate the oldest held task — i.e. the one just held.
--   * tasks.hold permission (Admin / Manager / Supervisor only), so an Assignee can't
--     hold/resume a task.
-- =============================================================================
SET XACT_ABORT ON;
SET NOCOUNT ON;
GO

-- 1. Reason column
IF COL_LENGTH('dbo.Finance_TicketTasks', 'OnHoldReason') IS NULL
    ALTER TABLE dbo.Finance_TicketTasks ADD OnHoldReason NVARCHAR(500) NULL;
GO

-- 2. Status update SP: capture/clear the reason; reason mandatory on hold.
CREATE OR ALTER PROCEDURE dbo.usp_FinanceTask_UpdateStatus
    @TaskId       BIGINT,
    @Status       NVARCHAR(20),
    @ModifiedBy   INT = NULL,
    @OnHoldReason NVARCHAR(500) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF @Status NOT IN (N'Pending', N'In Progress', N'On Hold', N'Completed', N'Cancelled')
        THROW 50032, 'Invalid task status.', 1;
    IF @Status = N'On Hold' AND (@OnHoldReason IS NULL OR LEN(LTRIM(RTRIM(@OnHoldReason))) = 0)
        THROW 50034, 'A reason is required to put a task on hold.', 1;
    DECLARE @Parent BIGINT, @Title NVARCHAR(500), @Prev NVARCHAR(20), @Now DATETIME = GETDATE();
    SELECT @Parent = ParentWorkOrderId, @Title = Title, @Prev = Status
    FROM dbo.Finance_TicketTasks WHERE TaskId = @TaskId;
    IF @Parent IS NULL THROW 50033, 'Task not found.', 1;

    -- One active task at a time: starting/resuming this task holds the others.
    IF @Status = N'In Progress'
    BEGIN
        DECLARE @Held TABLE (TaskId BIGINT, Title NVARCHAR(500));
        INSERT INTO @Held (TaskId, Title)
        SELECT TaskId, Title FROM dbo.Finance_TicketTasks
        WHERE ParentWorkOrderId = @Parent AND TaskId <> @TaskId AND Status IN (N'Pending', N'In Progress');
        UPDATE dbo.Finance_TicketTasks SET Status = N'On Hold', ModifiedDate = @Now
        WHERE TaskId IN (SELECT TaskId FROM @Held);
        INSERT INTO dbo.WO_update_history (WOID, Field_name, Field_desc, Old_value, New_nValue, Updated_by, Updated_on)
        SELECT @Parent, N'Task On Hold', N'Task auto-held (another task became active)', NULL,
               LEFT(N'Task "' + h.Title + N'" put on hold | "' + @Title + N'" became active', 300),
               CONVERT(VARCHAR(50), ISNULL(@ModifiedBy, 0)), @Now
        FROM @Held h;
    END

    UPDATE dbo.Finance_TicketTasks
    SET Status        = @Status,
        OnHoldReason  = CASE WHEN @Status = N'On Hold' THEN @OnHoldReason ELSE NULL END,
        OnHoldSince   = CASE WHEN @Status = N'On Hold' THEN ISNULL(OnHoldSince, @Now) ELSE OnHoldSince END,
        ModifiedDate  = @Now,
        CompletedDate = CASE WHEN @Status = N'Completed' THEN @Now ELSE CompletedDate END
    WHERE TaskId = @TaskId;

    IF @Prev <> @Status
        INSERT INTO dbo.WO_update_history (WOID, Field_name, Field_desc, Old_value, New_nValue, Updated_by, Updated_on)
        VALUES (@Parent, N'Task Status', N'Task status changed', @Prev,
                LEFT(N'Task "' + @Title + N'" ' + @Status
                     + CASE WHEN @Status = N'On Hold' AND @OnHoldReason IS NOT NULL THEN N' | Reason: ' + @OnHoldReason ELSE N'' END, 300),
                CONVERT(VARCHAR(50), ISNULL(@ModifiedBy, 0)), @Now);
END
GO

-- 3. Fixed one-active trigger: manual holds (with a reason) stay held + fully pause.
CREATE OR ALTER TRIGGER dbo.TR_FinTask_OneActive
ON dbo.Finance_TicketTasks
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF TRIGGER_NESTLEVEL(OBJECT_ID('dbo.TR_FinTask_OneActive')) > 1 RETURN;
    DECLARE @Now DATETIME = GETDATE();

    DECLARE @Tix TABLE (WO BIGINT PRIMARY KEY);
    INSERT INTO @Tix (WO)
    SELECT DISTINCT ParentWorkOrderId FROM inserted WHERE Status = N'In Progress'
    UNION
    SELECT DISTINCT d.ParentWorkOrderId FROM deleted d JOIN inserted i ON d.TaskId = i.TaskId
    WHERE d.Status = N'In Progress' AND i.Status <> N'In Progress';
    IF NOT EXISTS (SELECT 1 FROM @Tix) RETURN;

    -- Tickets where a task was MANUALLY put on hold this round (it carries a reason).
    -- Such a ticket fully pauses: do not auto-promote any other task for it now.
    DECLARE @ManualHoldWO TABLE (WO BIGINT PRIMARY KEY);
    INSERT INTO @ManualHoldWO (WO)
    SELECT DISTINCT i.ParentWorkOrderId
    FROM inserted i JOIN deleted d ON d.TaskId = i.TaskId
    WHERE i.Status = N'On Hold' AND d.Status <> N'On Hold' AND i.OnHoldReason IS NOT NULL;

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

    -- B) Auto-promote oldest On Hold task when no active task remains -- but NEVER while a
    --    task waits on an email reply, never the email-held task, never a MANUALLY held
    --    task (has a reason -> stays held until resumed), and never for a ticket that was
    --    just manually held this round (fully paused).
    DECLARE @Promote TABLE (TaskId BIGINT);
    INSERT INTO @Promote (TaskId)
    SELECT TaskId FROM (
        SELECT t.TaskId, ROW_NUMBER() OVER (PARTITION BY t.ParentWorkOrderId ORDER BY t.TaskId) AS rn
        FROM dbo.Finance_TicketTasks t
        WHERE t.Status = N'On Hold'
          AND t.EmailHoldSince IS NULL
          AND t.OnHoldReason IS NULL
          AND t.ParentWorkOrderId IN (SELECT WO FROM @Tix)
          AND t.ParentWorkOrderId NOT IN (SELECT WO FROM @ManualHoldWO)
          AND NOT EXISTS (SELECT 1 FROM dbo.Finance_TicketTasks a WHERE a.ParentWorkOrderId = t.ParentWorkOrderId AND a.Status = N'In Progress')
          AND NOT EXISTS (SELECT 1 FROM dbo.Finance_TicketTasks e WHERE e.ParentWorkOrderId = t.ParentWorkOrderId AND e.EmailHoldSince IS NOT NULL)
    ) x WHERE x.rn = 1;
    UPDATE t SET t.Status = N'In Progress', t.ModifiedDate = @Now
    FROM dbo.Finance_TicketTasks t JOIN @Promote p ON p.TaskId = t.TaskId;

    -- C) Resume the SLA clock for every task now In Progress that was paused. This is
    --    internal bookkeeping (extend DueDate by the paused duration, clear OnHoldSince)
    --    and is intentionally NOT written to the timeline -- the user already sees the
    --    "In Progress" event; "SLA running again" is noise.
    UPDATE t SET t.DueDate = CASE WHEN t.DueDate IS NOT NULL AND DATEDIFF(MINUTE, t.OnHoldSince, @Now) > 0
                                  THEN DATEADD(MINUTE, DATEDIFF(MINUTE, t.OnHoldSince, @Now), t.DueDate) ELSE t.DueDate END,
                 t.OnHoldSince = NULL, t.ModifiedDate = @Now
    FROM dbo.Finance_TicketTasks t
    WHERE t.Status = N'In Progress' AND t.OnHoldSince IS NOT NULL
      AND t.ParentWorkOrderId IN (SELECT WO FROM @Tix);

    -- D) Catch-all: stamp OnHoldSince for any On Hold task missing it.
    UPDATE t SET t.OnHoldSince = @Now
    FROM dbo.Finance_TicketTasks t
    WHERE t.Status = N'On Hold' AND t.OnHoldSince IS NULL
      AND t.ParentWorkOrderId IN (SELECT WO FROM @Tix);
END
GO

-- 4. tasks.hold permission (PermissionId IDENTITY -> no explicit id). Granted to the
--    same roles that already hold tasks.cancel (Admin / Manager / Supervisor).
IF NOT EXISTS (SELECT 1 FROM dbo.Permission WHERE PermissionKey = 'tasks.hold')
    INSERT INTO dbo.Permission (PermissionKey, Module, DisplayName, DisplayOrder)
    VALUES ('tasks.hold', 'Tasks', 'Put tasks on hold / resume', 31);
GO

INSERT INTO dbo.RolePermission (RoleId, PermissionId)
SELECT rp.RoleId, ph.PermissionId
FROM dbo.RolePermission rp
JOIN dbo.Permission pc ON pc.PermissionId = rp.PermissionId AND pc.PermissionKey = 'tasks.cancel'
CROSS JOIN dbo.Permission ph
WHERE ph.PermissionKey = 'tasks.hold'
  AND NOT EXISTS (SELECT 1 FROM dbo.RolePermission x WHERE x.RoleId = rp.RoleId AND x.PermissionId = ph.PermissionId);
GO

-- 5. History/Timeline: render Task lifecycle rows (hold w/ reason, resume, auto-hold)
--    cleanly instead of the generic "Field: -> value" fallback.
CREATE OR ALTER PROCEDURE [dbo].[usp_WorkOrder_GetUpdateHistory]
    @WorkOrderId BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        h.SLNO  AS Id,
        h.WOID  AS WorkOrderId,
        h.Field_name AS FieldName,
        h.Old_value  AS OldValue,
        h.New_nValue AS NewValue,
        h.Updated_by AS ChangedByUserId,
        COALESCE(u.FullName, u.Username, h.Updated_by) AS ChangedByUserName,
        COALESCE(u.Email, N'') AS ChangedByEmail,
        COALESCE(u.Role, N'') AS ChangedByRole,
        h.Updated_on AS ChangedDateTime,
        CASE
            WHEN h.Field_name = 'Created'    THEN N'Ticket created'
            WHEN h.Field_name = 'Task Added' THEN ISNULL(h.New_nValue, N'Task added')
            WHEN h.Field_name IN ('Task Status', 'Task On Hold', 'Task Resumed')
                                             THEN ISNULL(h.New_nValue, h.Field_name)
            WHEN h.Field_name = 'Status'     THEN N'Status changed: '   + ISNULL(NULLIF(h.Old_value, N''), N'(new)') + N' → ' + ISNULL(h.New_nValue, N'')
            WHEN h.Field_name = 'Category'   THEN N'Category changed: ' + ISNULL(NULLIF(h.Old_value, N''), N'-')     + N' → ' + ISNULL(h.New_nValue, N'')
            WHEN h.Field_name = 'DueDate'    THEN N'Due date updated'    + ISNULL(N' to ' + h.New_nValue, N'')
            ELSE h.Field_name + ISNULL(N': ' + NULLIF(h.Old_value, N''), N'') + ISNULL(N' → ' + h.New_nValue, N'')
        END AS Action
    FROM dbo.WO_update_history h
    LEFT JOIN dbo.Users u ON TRY_CAST(h.Updated_by AS INT) = u.UserId
    WHERE h.WOID = @WorkOrderId
    ORDER BY h.Updated_on ASC;
END
GO

PRINT 'task-hold-reason migration applied.';
GO
