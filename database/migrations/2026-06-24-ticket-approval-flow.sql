-- ============================================================================
-- Ticket-level "Send for Approval" lifecycle (WO_approvals):
--   * Approvers see pending ticket approvals in My Approvals (usp_Approval_ListPendingForUser).
--   * On send: ticket -> On Hold + its active task -> On Hold (SLA paused) + timeline.
--   * While the ticket is On Hold (awaiting approval) the held task does NOT auto-resume
--     (TR_FinTask_OneActive auto-promote is skipped when the parent ticket is On Hold).
--   * On approve/reject: timeline row. When ALL approved: ticket -> In Progress and the
--     held task resumes (SLA running again).
-- Idempotent.
-- ============================================================================

-- 1. Pending ticket approvals for a given approver (current stage only).
CREATE OR ALTER PROCEDURE dbo.usp_Approval_ListPendingForUser
    @UserId BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT a.SLNO AS ApprovalId, a.WOID AS WorkOrderId, w.TITLE AS TicketTitle,
           a.Approval_stage AS Sequence, a.ApproverName, a.Approver_email AS ApproverEmail,
           a.CreatedOn, req.FullName AS RequesterName, w.DUEBYTIME AS DueDate,
           c.CATEGORYNAME AS CategoryName
    FROM dbo.WO_approvals a
    JOIN dbo.WorkOrder w ON w.WORKORDERID = a.WOID
    LEFT JOIN dbo.Users req ON req.UserId = w.REQUESTERID
    LEFT JOIN dbo.CategoryDefinition c ON c.CATEGORYID = w.CATEGORYID
    WHERE a.ApproverID = @UserId AND a.Status = 'Pending' AND ISNULL(a.IsActive, 1) = 1
      AND NOT EXISTS (SELECT 1 FROM dbo.WO_approvals a2
                      WHERE a2.WOID = a.WOID AND a2.Status = 'Pending' AND a2.Approval_stage < a.Approval_stage)
    ORDER BY a.CreatedOn DESC;
END
GO

-- 2. On send for approval: ticket On Hold + active task On Hold + timeline.
CREATE OR ALTER PROCEDURE dbo.usp_Approval_OnSendForApproval
    @WorkOrderId BIGINT, @CreatedByUserId BIGINT = NULL, @ApproverName NVARCHAR(200) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Now DATETIME = GETDATE();
    DECLARE @OnHold INT = (SELECT TOP 1 STATUSID FROM dbo.StatusDefinition WHERE STATUSNAME LIKE '%Hold%' ORDER BY STATUSID);
    DECLARE @Prev INT = (SELECT STATUSID FROM dbo.WorkOrder WHERE WORKORDERID = @WorkOrderId);

    IF @OnHold IS NOT NULL AND @Prev <> @OnHold
    BEGIN
        UPDATE dbo.WorkOrder SET STATUSID = @OnHold WHERE WORKORDERID = @WorkOrderId;
        INSERT INTO dbo.WO_update_history (WOID, Field_name, Field_desc, Old_value, New_nValue, Updated_by, Updated_on)
        VALUES (@WorkOrderId, N'Status Changed', N'Ticket sent for approval (On Hold)', NULL,
                LEFT(N'Sent for approval | ticket On Hold (awaiting ' + ISNULL(@ApproverName, N'approver') + N')', 300),
                CONVERT(VARCHAR(50), ISNULL(@CreatedByUserId, 0)), @Now);
    END

    -- Active task(s) -> On Hold (the OneActive trigger stamps OnHoldSince + writes the SLA-paused row).
    UPDATE dbo.Finance_TicketTasks SET Status = N'On Hold', ModifiedDate = @Now
    WHERE ParentWorkOrderId = @WorkOrderId AND Status = N'In Progress';
END
GO

-- 3. On all-approved (or reject resolution): ticket -> In Progress + resume the held task.
CREATE OR ALTER PROCEDURE dbo.usp_Approval_ResumeAfterApproval
    @WorkOrderId BIGINT, @ModifiedBy BIGINT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @InProg INT = (SELECT TOP 1 STATUSID FROM dbo.StatusDefinition WHERE STATUSNAME LIKE '%Progress%' ORDER BY STATUSID);
    DECLARE @OnHold INT = (SELECT TOP 1 STATUSID FROM dbo.StatusDefinition WHERE STATUSNAME LIKE '%Hold%' ORDER BY STATUSID);

    IF @InProg IS NOT NULL
        UPDATE dbo.WorkOrder SET STATUSID = @InProg WHERE WORKORDERID = @WorkOrderId AND STATUSID = @OnHold;

    -- Resume the most-recently-held task (becomes active; trigger resumes its SLA). Only if
    -- there's no already-active task on the ticket.
    IF NOT EXISTS (SELECT 1 FROM dbo.Finance_TicketTasks WHERE ParentWorkOrderId = @WorkOrderId AND Status = N'In Progress')
    BEGIN
        DECLARE @TaskId BIGINT = (SELECT TOP 1 TaskId FROM dbo.Finance_TicketTasks
                                  WHERE ParentWorkOrderId = @WorkOrderId AND Status = N'On Hold' ORDER BY TaskId DESC);
        IF @TaskId IS NOT NULL
            UPDATE dbo.Finance_TicketTasks SET Status = N'In Progress', ModifiedDate = GETDATE() WHERE TaskId = @TaskId;
    END
END
GO

-- 4. Approval decision (adds timeline; keeps the original result contract).
CREATE OR ALTER PROCEDURE [dbo].[usp_Approval_UpdateStatus]
    @ApprovalId BIGINT,
    @Status NVARCHAR(50),
    @Comments NVARCHAR(MAX) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @WorkOrderId BIGINT, @CurrentSequence INT, @NextPendingCount INT, @ApproverName NVARCHAR(500);

    SELECT @WorkOrderId = WOID, @CurrentSequence = Approval_stage, @ApproverName = ApproverName
    FROM dbo.WO_approvals WHERE SLNO = @ApprovalId;

    UPDATE dbo.WO_approvals
    SET Status = @Status, Approver_remarks = @Comments, Approve_date = GETDATE()
    WHERE SLNO = @ApprovalId;

    INSERT INTO dbo.WO_update_history (WOID, Field_name, Field_desc, Old_value, New_nValue, Updated_by, Updated_on)
    VALUES (@WorkOrderId,
            CASE WHEN @Status = 'Rejected' THEN N'Approval Rejected' ELSE N'Approval Approved' END,
            N'Ticket approval decision', NULL,
            LEFT(N'Ticket ' + LOWER(@Status) + N' by ' + ISNULL(@ApproverName, N'?') + N' (stage ' + CAST(@CurrentSequence AS NVARCHAR(10)) + N')'
                 + ISNULL(N' | ' + NULLIF(LTRIM(RTRIM(@Comments)), N''), N''), 300),
            N'system', GETDATE());

    SELECT @NextPendingCount = COUNT(*) FROM dbo.WO_approvals
    WHERE WOID = @WorkOrderId AND Status = 'Pending' AND IsActive = 1;

    SELECT @ApprovalId AS ApprovalId, @WorkOrderId AS WorkOrderId, @Status AS Status,
           @NextPendingCount AS RemainingApprovals,
           CASE WHEN @Status = 'Rejected' THEN 'Rejected'
                WHEN @NextPendingCount = 0 AND @Status = 'Approved' THEN 'AllApproved'
                ELSE 'PendingMore' END AS ApprovalResult;
END
GO

-- 5. Re-create the task trigger with one extra guard: do NOT auto-promote a held task
--    while its parent ticket is On Hold (e.g. awaiting ticket approval).
CREATE OR ALTER TRIGGER dbo.TR_FinTask_OneActive
ON dbo.Finance_TicketTasks
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF TRIGGER_NESTLEVEL(OBJECT_ID('dbo.TR_FinTask_OneActive')) > 1 RETURN;
    DECLARE @Now DATETIME = GETDATE();
    DECLARE @OnHoldWo INT = (SELECT TOP 1 STATUSID FROM dbo.StatusDefinition WHERE STATUSNAME LIKE '%Hold%' ORDER BY STATUSID);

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
