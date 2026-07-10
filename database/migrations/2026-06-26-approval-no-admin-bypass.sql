-- 2026-06-26  Approval routing fix: remove the Admin bypass so task-level 'My Approvals'
-- (usp_FinanceTask_ListPendingApproval) and the Approve/Reject action (usp_FinanceTask_Approve)
-- are scoped to the CONFIGURED approver only (Finance_SectionApprover -> Finance_TaskApprover
-- snapshot / ApproverUserId), not every Admin. @IsAdmin param retained for call-signature
-- compatibility but intentionally no longer grants a bypass. Idempotent (CREATE OR ALTER).

GO
-- ─── 7. Pending approval: show a task to ANYONE in its allowed set (approver-only; admin no longer bypasses)
CREATE OR ALTER PROCEDURE [dbo].[usp_FinanceTask_ListPendingApproval]
    @ApproverUserId INT, @IsAdmin BIT = 0
AS BEGIN
    SET NOCOUNT ON;
    SELECT t.TaskId, t.ParentWorkOrderId, wo.TITLE AS ParentTicketTitle, t.Title, t.Description,
        t.AssignedToUserId, ua.FullName AS AssignedToName, t.CreatedByUserId, uc.FullName AS CreatedByName,
        t.Status, t.DueDate, t.SlaText, t.CreatedDate, t.CompletedDate,
        COALESCE(c.CATEGORYNAME, ft.MainCatName) AS CategoryName, COALESCE(sc.NAME, ft.SubCatName) AS SubCategoryName, COALESCE(i.NAME, ft.ItemName) AS ItemName,
        t.RequiresApproval, t.ApprovalStatus, t.ApproverUserId, uap.FullName AS ApproverName, t.CompletionRemarks, t.IsMandatory,
        CASE WHEN t.DueDate IS NOT NULL AND t.DueDate < GETDATE() THEN 1 ELSE 0 END AS IsOverdue
    FROM dbo.Finance_TicketTasks t
    INNER JOIN dbo.Users ua ON t.AssignedToUserId=ua.UserId
    INNER JOIN dbo.Users uc ON t.CreatedByUserId=uc.UserId
    LEFT JOIN dbo.Users uap ON t.ApproverUserId=uap.UserId
    LEFT JOIN dbo.WorkOrder wo ON t.ParentWorkOrderId=wo.WORKORDERID
    LEFT JOIN dbo.CategoryDefinition c ON t.CategoryId=c.CATEGORYID
    LEFT JOIN dbo.SubCategoryDefinition sc ON t.SubCategoryId=sc.SUBCATEGORYID
    LEFT JOIN dbo.ItemDefinition i ON t.ItemId=i.ITEMID
    LEFT JOIN dbo.Finance_Taxonomy ft ON t.FinanceTaxonomyId=ft.TaxonomyId
    WHERE t.Status=N'Awaiting Approval'
      AND (EXISTS (SELECT 1 FROM dbo.Finance_TaskApprover ta WHERE ta.TaskId=t.TaskId AND ta.ApproverUserId=@ApproverUserId)
           OR (NOT EXISTS (SELECT 1 FROM dbo.Finance_TaskApprover ta2 WHERE ta2.TaskId=t.TaskId) AND t.ApproverUserId=@ApproverUserId))
    ORDER BY t.CreatedDate DESC;
END
GO
-- ─── 8. Approve/Reject: only someone in the allowed set (approver-only) may act
CREATE OR ALTER PROCEDURE dbo.usp_FinanceTask_Approve
    @TaskId BIGINT, @ApproverUserId INT, @Approved BIT, @Remarks NVARCHAR(500)=NULL, @IsAdmin BIT = 0
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Parent BIGINT, @Title NVARCHAR(500), @Status NVARCHAR(30), @Since DATETIME, @Primary INT;
    SELECT @Parent=ParentWorkOrderId, @Title=Title, @Status=Status, @Since=AwaitingApprovalSince, @Primary=ApproverUserId
    FROM dbo.Finance_TicketTasks WHERE TaskId=@TaskId;
    IF @Parent IS NULL THROW 50030,'Task not found.',1;
    IF @Status <> N'Awaiting Approval' THROW 50034,'Task is not awaiting approval.',1;

    -- Any configured approver (snapshot set) OR the primary may act.
    IF NOT EXISTS (SELECT 1 FROM dbo.Finance_TaskApprover ta WHERE ta.TaskId=@TaskId AND ta.ApproverUserId=@ApproverUserId)
       AND ISNULL(@Primary, -1) <> @ApproverUserId
        THROW 50036,'You are not an approver for this task.',1;

    DECLARE @who NVARCHAR(200)=(SELECT FullName FROM dbo.Users WHERE UserId=@ApproverUserId);
    DECLARE @Now DATETIME = GETDATE();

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
        -- Record the ACTUAL approver (whoever acted), not just the primary.
        UPDATE dbo.Finance_TicketTasks
        SET Status=N'Completed', ApprovalStatus=N'Approved', ApproverUserId=@ApproverUserId, ApprovedByUserId=@ApproverUserId,
            ApprovalDate=@Now, ApprovalRemarks=@Remarks, CompletedDate=@Now,
            AwaitingApprovalSince=NULL, ModifiedDate=@Now
        WHERE TaskId=@TaskId;
        INSERT INTO dbo.WO_update_history (WOID, Field_name, Field_desc, Old_value, New_nValue, Updated_by, Updated_on)
        VALUES (@Parent, N'Task Approved', N'Task approved', NULL,
                LEFT(N'Task "'+@Title+N'" approved by '+ISNULL(@who,N'?')+ISNULL(N': '+@Remarks,N''),300),
                CONVERT(VARCHAR(50),@ApproverUserId), @Now);
    END
    ELSE
    BEGIN
        UPDATE dbo.Finance_TicketTasks
        SET Status=N'In Progress', ApprovalStatus=N'Rejected', ApprovedByUserId=@ApproverUserId,
            ApprovalDate=@Now, ApprovalRemarks=@Remarks, AwaitingApprovalSince=NULL, ModifiedDate=@Now,
            DueDate = CASE WHEN @PausedMin>0 AND DueDate IS NOT NULL THEN DATEADD(MINUTE, @PausedMin, DueDate) ELSE DueDate END
        WHERE TaskId=@TaskId;
        INSERT INTO dbo.WO_update_history (WOID, Field_name, Field_desc, Old_value, New_nValue, Updated_by, Updated_on)
        VALUES (@Parent, N'Task Rejected', N'Task rejected', NULL, LEFT(N'Task "'+@Title+N'" rejected by '+ISNULL(@who,N'?')+ISNULL(N': '+@Remarks,N''),300), CONVERT(VARCHAR(50),@ApproverUserId), @Now);
    END

    IF @PausedMin > 0
        INSERT INTO dbo.WO_update_history (WOID, Field_name, Field_desc, Old_value, New_nValue, Updated_by, Updated_on)
        VALUES (@Parent, N'SLA Resumed', N'SLA resumed after approval', NULL,
                LEFT(N'SLA resumed; due date extended by '+@Dur+N' (approval wait)',300),
                CONVERT(VARCHAR(50),@ApproverUserId), @Now);
END
GO
