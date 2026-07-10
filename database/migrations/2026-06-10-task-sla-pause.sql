-- SLA pause/resume around approval. While a task is Awaiting Approval the SLA
-- clock pauses (approval wait is not charged to the team). On approve or reject
-- the clock resumes and the ticket due date is pushed out by the time spent
-- waiting; on reject the reopened task's own due date is pushed out too. Both
-- events are logged to the ticket timeline.
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

IF COL_LENGTH('dbo.Finance_TicketTasks', 'AwaitingApprovalSince') IS NULL
    ALTER TABLE dbo.Finance_TicketTasks ADD AwaitingApprovalSince DATETIME NULL;
GO

CREATE OR ALTER PROCEDURE dbo.usp_FinanceTask_Complete
    @TaskId BIGINT, @UserId INT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Assigned INT, @ReqAppr BIT, @Parent BIGINT, @Title NVARCHAR(500), @Status NVARCHAR(30), @FinTax BIGINT;
    SELECT @Assigned=AssignedToUserId, @ReqAppr=RequiresApproval, @Parent=ParentWorkOrderId, @Title=Title, @Status=Status, @FinTax=FinanceTaxonomyId
    FROM dbo.Finance_TicketTasks WHERE TaskId=@TaskId;
    IF @Assigned IS NULL THROW 50030,'Task not found.',1;
    IF @UserId <> @Assigned THROW 50032,'Only the assigned user can complete this task.',1;
    IF @Status IN (N'Completed', N'Cancelled') THROW 50034,'Task is already closed.',1;

    DECLARE @who NVARCHAR(200)=(SELECT FullName FROM dbo.Users WHERE UserId=@UserId);

    IF @ReqAppr=1
    BEGIN
        DECLARE @approver INT = (
            SELECT TOP 1 sa.ApproverUserId
            FROM dbo.Finance_SectionApprover sa
            JOIN dbo.Finance_Taxonomy ft ON ft.SectionId = sa.SectionId
            WHERE ft.TaxonomyId = @FinTax AND sa.IsActive = 1);
        IF @approver IS NULL
        BEGIN
            DECLARE @ahmad INT=(SELECT TOP 1 UserId FROM dbo.Users WHERE FullName=N'Ahmad Basil Salah Babaa' AND IsActive=1);
            DECLARE @jeanar INT=(SELECT TOP 1 UserId FROM dbo.Users WHERE FullName=N'Jeanar Malabanan Galicia' AND IsActive=1);
            SET @approver = ISNULL(CASE WHEN @TaskId % 2 = 0 THEN @ahmad ELSE @jeanar END, ISNULL(@ahmad,@jeanar));
        END
        -- Enter approval: stamp the pause start so the SLA clock can be credited on resume.
        UPDATE dbo.Finance_TicketTasks
        SET Status=N'Awaiting Approval', ApprovalStatus=N'Pending', ApproverUserId=@approver,
            AwaitingApprovalSince=GETDATE(), ModifiedDate=GETDATE()
        WHERE TaskId=@TaskId;
        DECLARE @apprName NVARCHAR(200)=(SELECT FullName FROM dbo.Users WHERE UserId=@approver);
        INSERT INTO dbo.WO_update_history (WOID, Field_name, Field_desc, Old_value, New_nValue, Updated_by, Updated_on)
        VALUES (@Parent, N'Task Completed', N'Task awaiting approval', NULL,
                LEFT(N'Task "'+@Title+N'" completed by '+ISNULL(@who,N'?')+N' | awaiting approval ('+ISNULL(@apprName,N'?')+N')',300),
                CONVERT(VARCHAR(50),@UserId), GETDATE());
        -- Timeline: SLA paused.
        INSERT INTO dbo.WO_update_history (WOID, Field_name, Field_desc, Old_value, New_nValue, Updated_by, Updated_on)
        VALUES (@Parent, N'SLA Paused', N'SLA paused pending approval', NULL,
                LEFT(N'SLA paused while "'+@Title+N'" awaits approval',300),
                CONVERT(VARCHAR(50),@UserId), GETDATE());
    END
    ELSE
    BEGIN
        UPDATE dbo.Finance_TicketTasks SET Status=N'Completed', CompletedDate=GETDATE(), ModifiedDate=GETDATE() WHERE TaskId=@TaskId;
        INSERT INTO dbo.WO_update_history (WOID, Field_name, Field_desc, Old_value, New_nValue, Updated_by, Updated_on)
        VALUES (@Parent, N'Task Completed', N'Task completed', NULL,
                LEFT(N'Task "'+@Title+N'" completed by '+ISNULL(@who,N'?'),300),
                CONVERT(VARCHAR(50),@UserId), GETDATE());
    END
END
GO

CREATE OR ALTER PROCEDURE dbo.usp_FinanceTask_Approve
    @TaskId BIGINT, @ApproverUserId INT, @Approved BIT, @Remarks NVARCHAR(500)=NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Parent BIGINT, @Title NVARCHAR(500), @Status NVARCHAR(30), @Since DATETIME;
    SELECT @Parent=ParentWorkOrderId, @Title=Title, @Status=Status, @Since=AwaitingApprovalSince
    FROM dbo.Finance_TicketTasks WHERE TaskId=@TaskId;
    IF @Parent IS NULL THROW 50030,'Task not found.',1;
    IF @Status <> N'Awaiting Approval' THROW 50034,'Task is not awaiting approval.',1;

    DECLARE @who NVARCHAR(200)=(SELECT FullName FROM dbo.Users WHERE UserId=@ApproverUserId);
    DECLARE @Now DATETIME = GETDATE();

    -- Resume SLA: credit back the wall-clock time spent awaiting approval.
    DECLARE @PausedMin INT = CASE WHEN @Since IS NULL THEN 0 ELSE DATEDIFF(MINUTE, @Since, @Now) END;
    IF @PausedMin < 0 SET @PausedMin = 0;
    DECLARE @Dur NVARCHAR(40) =
          CASE WHEN @PausedMin>=1440 THEN CAST(@PausedMin/1440 AS NVARCHAR(10))+N'd ' ELSE N'' END
        + CASE WHEN (@PausedMin%1440)/60>0 THEN CAST((@PausedMin%1440)/60 AS NVARCHAR(10))+N'h ' ELSE N'' END
        + CAST(@PausedMin%60 AS NVARCHAR(10))+N'm';

    IF @PausedMin > 0
        UPDATE dbo.WorkOrder SET DUEBYTIME = DATEADD(MINUTE, @PausedMin, DUEBYTIME) WHERE WORKORDERID=@Parent AND DUEBYTIME IS NOT NULL;

    IF @Approved=1
    BEGIN
        UPDATE dbo.Finance_TicketTasks
        SET Status=N'Completed', ApprovalStatus=N'Approved', ApprovedByUserId=@ApproverUserId,
            ApprovalDate=@Now, ApprovalRemarks=@Remarks, CompletedDate=@Now,
            AwaitingApprovalSince=NULL, ModifiedDate=@Now
        WHERE TaskId=@TaskId;
        INSERT INTO dbo.WO_update_history (WOID, Field_name, Field_desc, Old_value, New_nValue, Updated_by, Updated_on)
        VALUES (@Parent, N'Task Approved', N'Task approved', NULL, LEFT(N'Task "'+@Title+N'" approved by '+ISNULL(@who,N'?'),300), CONVERT(VARCHAR(50),@ApproverUserId), @Now);
    END
    ELSE
    BEGIN
        -- Rejected: reopen and resume the task's OWN SLA too.
        UPDATE dbo.Finance_TicketTasks
        SET Status=N'In Progress', ApprovalStatus=N'Rejected', ApprovedByUserId=@ApproverUserId,
            ApprovalDate=@Now, ApprovalRemarks=@Remarks, AwaitingApprovalSince=NULL, ModifiedDate=@Now,
            DueDate = CASE WHEN @PausedMin>0 AND DueDate IS NOT NULL THEN DATEADD(MINUTE, @PausedMin, DueDate) ELSE DueDate END
        WHERE TaskId=@TaskId;
        INSERT INTO dbo.WO_update_history (WOID, Field_name, Field_desc, Old_value, New_nValue, Updated_by, Updated_on)
        VALUES (@Parent, N'Task Rejected', N'Task rejected', NULL, LEFT(N'Task "'+@Title+N'" rejected by '+ISNULL(@who,N'?')+ISNULL(N': '+@Remarks,N''),300), CONVERT(VARCHAR(50),@ApproverUserId), @Now);
    END

    -- Timeline: SLA resumed (+ due date pushed out by the wait).
    IF @PausedMin > 0
        INSERT INTO dbo.WO_update_history (WOID, Field_name, Field_desc, Old_value, New_nValue, Updated_by, Updated_on)
        VALUES (@Parent, N'SLA Resumed', N'SLA resumed after approval', NULL,
                LEFT(N'SLA resumed; due date extended by '+@Dur+N' (approval wait)',300),
                CONVERT(VARCHAR(50),@ApproverUserId), @Now);
END
GO

-- Show SLA Paused/Resumed timeline rows by their sentence (like Task rows).
CREATE OR ALTER PROCEDURE [dbo].[usp_WorkOrder_GetUpdateHistory] @WorkOrderId BIGINT
AS BEGIN
    SET NOCOUNT ON;
    SELECT h.SLNO AS Id, h.WOID AS WorkOrderId, h.Field_name AS FieldName, h.Old_value AS OldValue, h.New_nValue AS NewValue,
        h.Updated_by AS ChangedByUserId, COALESCE(u.FullName,u.Username,h.Updated_by) AS ChangedByUserName,
        COALESCE(u.Email,N'') AS ChangedByEmail, COALESCE(u.Role,N'') AS ChangedByRole, h.Updated_on AS ChangedDateTime,
        CASE
            WHEN h.Field_name='Created' THEN N'Ticket created'
            WHEN h.Field_name LIKE 'Task%' THEN ISNULL(h.New_nValue, h.Field_name)
            WHEN h.Field_name LIKE 'SLA%' THEN ISNULL(h.New_nValue, h.Field_name)
            WHEN h.Field_name='Status' THEN N'Status changed: '+ISNULL(NULLIF(h.Old_value,N''),N'(new)')+N' → '+ISNULL(h.New_nValue,N'')
            WHEN h.Field_name='Category' THEN N'Category changed: '+ISNULL(NULLIF(h.Old_value,N''),N'-')+N' → '+ISNULL(h.New_nValue,N'')
            WHEN h.Field_name='DueDate' THEN N'Due date updated'+ISNULL(N' to '+h.New_nValue,N'')
            ELSE h.Field_name+ISNULL(N': '+NULLIF(h.Old_value,N''),N'')+ISNULL(N' → '+h.New_nValue,N'')
        END AS Action
    FROM dbo.WO_update_history h
    LEFT JOIN dbo.Users u ON TRY_CAST(h.Updated_by AS INT)=u.UserId
    WHERE h.WOID=@WorkOrderId
    ORDER BY h.Updated_on ASC;
END
GO
