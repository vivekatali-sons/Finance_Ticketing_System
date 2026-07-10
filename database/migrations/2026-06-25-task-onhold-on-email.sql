-- ============================================================================
-- Emailing from a TASK puts that task On Hold (awaiting reply), mirroring the
-- ticket behaviour. The requester's reply (poller -> usp_FinanceSla_ResumeFromReply)
-- resumes the task too. A dedicated marker column EmailHoldSince distinguishes an
-- email-wait hold from the ordinary "another task is active" hold so the one-active
-- trigger never auto-resumes a task that is still waiting on a reply.
-- Idempotent.
-- ============================================================================

IF COL_LENGTH('dbo.Finance_TicketTasks', 'EmailHoldSince') IS NULL
    ALTER TABLE dbo.Finance_TicketTasks ADD EmailHoldSince DATETIME NULL;
GO

-- Put a task On Hold because an email was sent and we're awaiting a reply.
-- Pauses the task SLA (OnHoldSince) and stamps EmailHoldSince. Timeline row carries
-- the quoted task title so it shows on the task-focused timeline. No-op for closed tasks.
CREATE OR ALTER PROCEDURE dbo.usp_FinanceTask_SetOnHoldForEmail
    @TaskId BIGINT, @UserId INT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Now DATETIME = GETDATE(), @Status NVARCHAR(30), @Parent BIGINT, @Title NVARCHAR(500);
    SELECT @Status = Status, @Parent = ParentWorkOrderId, @Title = Title
    FROM dbo.Finance_TicketTasks WHERE TaskId = @TaskId;
    IF @Status IS NULL OR @Status IN (N'Completed', N'Cancelled', N'Awaiting Approval') RETURN;
    IF EXISTS (SELECT 1 FROM dbo.Finance_TicketTasks WHERE TaskId = @TaskId AND EmailHoldSince IS NOT NULL) RETURN; -- already waiting

    UPDATE dbo.Finance_TicketTasks
        SET Status = N'On Hold',
            OnHoldSince = ISNULL(OnHoldSince, @Now),   -- pause the task SLA clock
            EmailHoldSince = @Now,
            ModifiedDate = @Now
        WHERE TaskId = @TaskId;

    INSERT INTO dbo.WO_update_history (WOID, Field_name, Field_desc, Old_value, New_nValue, Updated_by, Updated_on)
    VALUES (@Parent, N'Task On Hold', N'Task put On Hold (email sent, awaiting reply)',
            @Status, LEFT(N'Task "' + @Title + N'" on hold | awaiting reply (email sent)', 300),
            CONVERT(VARCHAR(50), ISNULL(@UserId, 0)), @Now);
END
GO

-- One-active trigger, re-created with EmailHoldSince guards: never auto-promote a
-- task while ANY task on the ticket is waiting on an email reply (keeps the ticket
-- paused until the reply lands), and never promote the email-held task itself.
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

    -- B) Auto-promote oldest On Hold task when no active task remains -- BUT NOT while a
    --    task on the ticket is waiting on an email reply, and never the email-held task.
    DECLARE @Promote TABLE (TaskId BIGINT);
    INSERT INTO @Promote (TaskId)
    SELECT TaskId FROM (
        SELECT t.TaskId, ROW_NUMBER() OVER (PARTITION BY t.ParentWorkOrderId ORDER BY t.TaskId) AS rn
        FROM dbo.Finance_TicketTasks t
        WHERE t.Status = N'On Hold'
          AND t.EmailHoldSince IS NULL
          AND t.ParentWorkOrderId IN (SELECT WO FROM @Tix)
          AND NOT EXISTS (SELECT 1 FROM dbo.Finance_TicketTasks a WHERE a.ParentWorkOrderId = t.ParentWorkOrderId AND a.Status = N'In Progress')
          AND NOT EXISTS (SELECT 1 FROM dbo.Finance_TicketTasks e WHERE e.ParentWorkOrderId = t.ParentWorkOrderId AND e.EmailHoldSince IS NOT NULL)
    ) x WHERE x.rn = 1;
    UPDATE t SET t.Status = N'In Progress', t.ModifiedDate = @Now
    FROM dbo.Finance_TicketTasks t JOIN @Promote p ON p.TaskId = t.TaskId;

    -- C) Resume SLA for every task now In Progress that was paused.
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

    -- D) Catch-all: stamp OnHoldSince for any On Hold task missing it.
    UPDATE t SET t.OnHoldSince = @Now
    FROM dbo.Finance_TicketTasks t
    WHERE t.Status = N'On Hold' AND t.OnHoldSince IS NULL
      AND t.ParentWorkOrderId IN (SELECT WO FROM @Tix);
END
GO

-- Extend resume-on-reply: when the requester replies (poller calls this), also resume
-- any task that was held for an email reply on that work order -- credit its paused SLA,
-- clear the markers, take it back to In Progress, and write a task-timeline row.
CREATE OR ALTER PROCEDURE dbo.usp_FinanceSla_ResumeFromReply
    @WorkOrderId BIGINT,
    @ByEmail     NVARCHAR(320) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Now DATETIME = GETDATE();
    DECLARE @Since DATETIME;

    SELECT @Since = SlaPausedSince FROM dbo.WorkOrder WHERE WORKORDERID = @WorkOrderId;

    -- Ticket status round-trip: On Hold (email-waiting) -> In Progress on a reply.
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

    -- Resume any task that was held for an email reply on this work order.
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

    IF @Since IS NULL RETURN;   -- ticket SLA not paused -> numeric part is a no-op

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
