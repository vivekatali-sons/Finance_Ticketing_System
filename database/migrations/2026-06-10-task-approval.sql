-- ============================================================================
-- 2026-06-10  ·  Task completion approval workflow
-- ============================================================================
-- * First task on a ticket always requires approval; sub-tasks optional (flag).
-- * Only the assigned user can complete a task.
-- * Completing an approval-required task -> status 'Awaiting Approval' and an
--   approver (round-robin Ahmad / Jeanar for now).
-- * Approver approves -> 'Completed'; rejects -> back to 'In Progress'.
-- Idempotent.
-- ============================================================================
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

-- ─── 1. Columns ────────────────────────────────────────────────────────────
IF COL_LENGTH('dbo.Finance_TicketTasks','RequiresApproval') IS NULL ALTER TABLE dbo.Finance_TicketTasks ADD RequiresApproval BIT NOT NULL CONSTRAINT DF_FTT_ReqAppr DEFAULT(0);
GO
IF COL_LENGTH('dbo.Finance_TicketTasks','ApproverUserId')   IS NULL ALTER TABLE dbo.Finance_TicketTasks ADD ApproverUserId INT NULL;
GO
IF COL_LENGTH('dbo.Finance_TicketTasks','ApprovalStatus')   IS NULL ALTER TABLE dbo.Finance_TicketTasks ADD ApprovalStatus NVARCHAR(20) NULL;
GO
IF COL_LENGTH('dbo.Finance_TicketTasks','ApprovedByUserId') IS NULL ALTER TABLE dbo.Finance_TicketTasks ADD ApprovedByUserId INT NULL;
GO
IF COL_LENGTH('dbo.Finance_TicketTasks','ApprovalDate')     IS NULL ALTER TABLE dbo.Finance_TicketTasks ADD ApprovalDate DATETIME NULL;
GO
IF COL_LENGTH('dbo.Finance_TicketTasks','ApprovalRemarks')  IS NULL ALTER TABLE dbo.Finance_TicketTasks ADD ApprovalRemarks NVARCHAR(500) NULL;
GO

-- ─── 2. Create (first task forces approval) ────────────────────────────────
IF OBJECT_ID('dbo.usp_FinanceTask_Create','P') IS NOT NULL DROP PROCEDURE dbo.usp_FinanceTask_Create;
GO
CREATE PROCEDURE [dbo].[usp_FinanceTask_Create]
    @ParentWorkOrderId BIGINT, @Title NVARCHAR(500), @Description NVARCHAR(MAX)=NULL,
    @CategoryId BIGINT=NULL, @SubCategoryId BIGINT=NULL, @ItemId BIGINT=NULL,
    @FinanceTaxonomyId BIGINT=NULL, @AssignedToUserId INT=NULL, @CreatedByUserId INT,
    @DueDate DATETIME=NULL, @RequiresApproval BIT=0, @NewTaskId BIGINT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM dbo.WorkOrder WHERE WORKORDERID=@ParentWorkOrderId) THROW 50030,'Parent ticket not found.',1;

    -- First task on a ticket always requires approval.
    IF NOT EXISTS (SELECT 1 FROM dbo.Finance_TicketTasks WHERE ParentWorkOrderId=@ParentWorkOrderId)
        SET @RequiresApproval = 1;

    DECLARE @SlaText NVARCHAR(50)=NULL, @SlaDays INT=0, @SlaHours INT=0, @TaskSlaDays INT=0;
    DECLARE @ComputedDue DATETIME=NULL, @Now DATETIME=GETDATE();

    IF @FinanceTaxonomyId IS NOT NULL
    BEGIN
        DECLARE @TaxDays INT=NULL;
        SELECT @TaxDays=SlaDays, @SlaText=SlaText FROM dbo.Finance_Taxonomy WHERE TaxonomyId=@FinanceTaxonomyId;
        SET @TaskSlaDays=ISNULL(@TaxDays,0);
        IF @TaxDays>0 EXEC dbo.usp_Finance_PreviewDueDate @SlaDays=@TaxDays, @StartDate=@Now, @DueDate=@ComputedDue OUTPUT;
        IF @AssignedToUserId IS NULL
        BEGIN
            DECLARE @AutoUser BIGINT=NULL, @nm NVARCHAR(200);
            EXEC dbo.usp_Finance_Taxonomy_NextUser @TaxonomyId=@FinanceTaxonomyId, @UserId=@AutoUser OUTPUT, @AssigneeName=@nm OUTPUT;
            SET @AssignedToUserId=@AutoUser;
        END
    END
    ELSE IF @ItemId IS NOT NULL
    BEGIN
        SELECT TOP 1 @SlaDays=ISNULL(fs.ResolutionDays,0), @SlaHours=ISNULL(fs.ResolutionHours,0) FROM dbo.Finance_SLADefinition fs WHERE fs.ItemId=@ItemId AND fs.IsActive=1;
        SET @TaskSlaDays=@SlaDays;
        IF @SlaDays>0 OR @SlaHours>0
        BEGIN
            SET @SlaText=CASE WHEN @SlaDays>0 THEN CAST(@SlaDays AS NVARCHAR(10))+N' Day'+CASE WHEN @SlaDays=1 THEN N'' ELSE N's' END ELSE CAST(@SlaHours AS NVARCHAR(10))+N' Hour' END;
            DECLARE @WMpd INT=(SELECT TOP 1 DATEDIFF(MINUTE,ISNULL(StartTime,'09:00:00'),ISNULL(EndTime,'18:00:00')) FROM dbo.WorkingHours);
            IF @WMpd IS NULL OR @WMpd<=0 SET @WMpd=540;
            DECLARE @Mins INT=(@SlaDays*@WMpd)+(@SlaHours*60);
            IF @Mins>0 EXEC dbo.usp_CalculateDueDate @StartDate=@Now, @SLAMinutes=@Mins, @DueDate=@ComputedDue OUTPUT;
        END
    END

    IF @AssignedToUserId IS NULL SET @AssignedToUserId=(SELECT TOP 1 UserId FROM dbo.Users WHERE FullName=N'Ahmad Basil Salah Babaa' AND IsActive=1);
    IF @AssignedToUserId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.Users WHERE UserId=@AssignedToUserId AND IsActive=1) THROW 50031,'No active assignee available for this task.',1;

    DECLARE @FinalDue DATETIME=ISNULL(@DueDate,@ComputedDue);
    DECLARE @AssigneeName NVARCHAR(200)=(SELECT FullName FROM dbo.Users WHERE UserId=@AssignedToUserId);

    INSERT INTO dbo.Finance_TicketTasks
        (ParentWorkOrderId, Title, Description, CategoryId, SubCategoryId, ItemId, FinanceTaxonomyId,
         AssignedToUserId, CreatedByUserId, Status, DueDate, SlaText, RequiresApproval, ApprovalStatus)
    VALUES
        (@ParentWorkOrderId, @Title, @Description, @CategoryId, @SubCategoryId, @ItemId, @FinanceTaxonomyId,
         @AssignedToUserId, @CreatedByUserId, N'In Progress', @FinalDue, @SlaText, @RequiresApproval, NULL);
    SET @NewTaskId=SCOPE_IDENTITY();

    IF @TaskSlaDays>0
    BEGIN
        DECLARE @ParentDue DATETIME=(SELECT DUEBYTIME FROM dbo.WorkOrder WHERE WORKORDERID=@ParentWorkOrderId);
        DECLARE @NewParentDue DATETIME, @StartFrom DATETIME = ISNULL(@ParentDue, @Now);
        EXEC dbo.usp_Finance_PreviewDueDate @SlaDays=@TaskSlaDays, @StartDate=@StartFrom, @DueDate=@NewParentDue OUTPUT;
        UPDATE dbo.WorkOrder SET DUEBYTIME=@NewParentDue WHERE WORKORDERID=@ParentWorkOrderId;
    END

    INSERT INTO dbo.WO_update_history (WOID, Field_name, Field_desc, Old_value, New_nValue, Updated_by, Updated_on)
    VALUES (@ParentWorkOrderId, N'Task Added', N'Task delegated', NULL,
            LEFT(N'Task "'+@Title+N'" assigned to '+ISNULL(@AssigneeName,N'?')+CASE WHEN @RequiresApproval=1 THEN N' (approval required)' ELSE N'' END,300),
            CONVERT(VARCHAR(50),@CreatedByUserId), GETDATE());
END
GO

-- ─── 3. Complete (assignee only) ───────────────────────────────────────────
IF OBJECT_ID('dbo.usp_FinanceTask_Complete','P') IS NOT NULL DROP PROCEDURE dbo.usp_FinanceTask_Complete;
GO
CREATE PROCEDURE dbo.usp_FinanceTask_Complete
    @TaskId BIGINT, @UserId INT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Assigned INT, @ReqAppr BIT, @Parent BIGINT, @Title NVARCHAR(500), @Status NVARCHAR(30);
    SELECT @Assigned=AssignedToUserId, @ReqAppr=RequiresApproval, @Parent=ParentWorkOrderId, @Title=Title, @Status=Status
    FROM dbo.Finance_TicketTasks WHERE TaskId=@TaskId;
    IF @Assigned IS NULL THROW 50030,'Task not found.',1;
    IF @UserId <> @Assigned THROW 50032,'Only the assigned user can complete this task.',1;
    IF @Status IN (N'Completed', N'Cancelled') THROW 50034,'Task is already closed.',1;

    DECLARE @who NVARCHAR(200)=(SELECT FullName FROM dbo.Users WHERE UserId=@UserId);

    IF @ReqAppr=1
    BEGIN
        DECLARE @ahmad INT=(SELECT TOP 1 UserId FROM dbo.Users WHERE FullName=N'Ahmad Basil Salah Babaa' AND IsActive=1);
        DECLARE @jeanar INT=(SELECT TOP 1 UserId FROM dbo.Users WHERE FullName=N'Jeanar Malabanan Galicia' AND IsActive=1);
        DECLARE @approver INT = ISNULL(CASE WHEN @TaskId % 2 = 0 THEN @ahmad ELSE @jeanar END, ISNULL(@ahmad,@jeanar));
        UPDATE dbo.Finance_TicketTasks
        SET Status=N'Awaiting Approval', ApprovalStatus=N'Pending', ApproverUserId=@approver, ModifiedDate=GETDATE()
        WHERE TaskId=@TaskId;
        DECLARE @apprName NVARCHAR(200)=(SELECT FullName FROM dbo.Users WHERE UserId=@approver);
        INSERT INTO dbo.WO_update_history (WOID, Field_name, Field_desc, Old_value, New_nValue, Updated_by, Updated_on)
        VALUES (@Parent, N'Task Completed', N'Task awaiting approval', NULL,
                LEFT(N'Task "'+@Title+N'" completed by '+ISNULL(@who,N'?')+N' — awaiting approval ('+ISNULL(@apprName,N'?')+N')',300),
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

-- ─── 4. Approve / Reject ───────────────────────────────────────────────────
IF OBJECT_ID('dbo.usp_FinanceTask_Approve','P') IS NOT NULL DROP PROCEDURE dbo.usp_FinanceTask_Approve;
GO
CREATE PROCEDURE dbo.usp_FinanceTask_Approve
    @TaskId BIGINT, @ApproverUserId INT, @Approved BIT, @Remarks NVARCHAR(500)=NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Parent BIGINT, @Title NVARCHAR(500), @Status NVARCHAR(30);
    SELECT @Parent=ParentWorkOrderId, @Title=Title, @Status=Status FROM dbo.Finance_TicketTasks WHERE TaskId=@TaskId;
    IF @Parent IS NULL THROW 50030,'Task not found.',1;
    IF @Status <> N'Awaiting Approval' THROW 50034,'Task is not awaiting approval.',1;

    DECLARE @who NVARCHAR(200)=(SELECT FullName FROM dbo.Users WHERE UserId=@ApproverUserId);

    IF @Approved=1
    BEGIN
        UPDATE dbo.Finance_TicketTasks
        SET Status=N'Completed', ApprovalStatus=N'Approved', ApprovedByUserId=@ApproverUserId,
            ApprovalDate=GETDATE(), ApprovalRemarks=@Remarks, CompletedDate=GETDATE(), ModifiedDate=GETDATE()
        WHERE TaskId=@TaskId;
        INSERT INTO dbo.WO_update_history (WOID, Field_name, Field_desc, Old_value, New_nValue, Updated_by, Updated_on)
        VALUES (@Parent, N'Task Approved', N'Task approved', NULL, LEFT(N'Task "'+@Title+N'" approved by '+ISNULL(@who,N'?'),300), CONVERT(VARCHAR(50),@ApproverUserId), GETDATE());
    END
    ELSE
    BEGIN
        UPDATE dbo.Finance_TicketTasks
        SET Status=N'In Progress', ApprovalStatus=N'Rejected', ApprovedByUserId=@ApproverUserId,
            ApprovalDate=GETDATE(), ApprovalRemarks=@Remarks, ModifiedDate=GETDATE()
        WHERE TaskId=@TaskId;
        INSERT INTO dbo.WO_update_history (WOID, Field_name, Field_desc, Old_value, New_nValue, Updated_by, Updated_on)
        VALUES (@Parent, N'Task Rejected', N'Task rejected', NULL, LEFT(N'Task "'+@Title+N'" rejected by '+ISNULL(@who,N'?')+ISNULL(N': '+@Remarks,N''),300), CONVERT(VARCHAR(50),@ApproverUserId), GETDATE());
    END
END
GO

-- ─── 5. List SPs: add approval fields + taxonomy names ─────────────────────
IF OBJECT_ID('dbo.usp_FinanceTask_ListByTicket','P') IS NOT NULL DROP PROCEDURE dbo.usp_FinanceTask_ListByTicket;
GO
CREATE PROCEDURE [dbo].[usp_FinanceTask_ListByTicket] @WorkOrderId BIGINT
AS BEGIN
    SET NOCOUNT ON;
    SELECT t.TaskId, t.ParentWorkOrderId, wo.TITLE AS ParentTicketTitle, t.Title, t.Description,
        t.AssignedToUserId, ua.FullName AS AssignedToName, t.CreatedByUserId, uc.FullName AS CreatedByName,
        t.Status, t.DueDate, t.SlaText, t.CreatedDate, t.CompletedDate,
        COALESCE(c.CATEGORYNAME, ft.MainCatName) AS CategoryName, COALESCE(sc.NAME, ft.SubCatName) AS SubCategoryName, COALESCE(i.NAME, ft.ItemName) AS ItemName,
        t.RequiresApproval, t.ApprovalStatus, t.ApproverUserId, uap.FullName AS ApproverName,
        CASE WHEN t.Status IN (N'Pending',N'In Progress') AND t.DueDate IS NOT NULL AND t.DueDate < GETDATE() THEN 1 ELSE 0 END AS IsOverdue
    FROM dbo.Finance_TicketTasks t
    INNER JOIN dbo.Users ua ON t.AssignedToUserId=ua.UserId
    INNER JOIN dbo.Users uc ON t.CreatedByUserId=uc.UserId
    LEFT JOIN dbo.Users uap ON t.ApproverUserId=uap.UserId
    LEFT JOIN dbo.WorkOrder wo ON t.ParentWorkOrderId=wo.WORKORDERID
    LEFT JOIN dbo.CategoryDefinition c ON t.CategoryId=c.CATEGORYID
    LEFT JOIN dbo.SubCategoryDefinition sc ON t.SubCategoryId=sc.SUBCATEGORYID
    LEFT JOIN dbo.ItemDefinition i ON t.ItemId=i.ITEMID
    LEFT JOIN dbo.Finance_Taxonomy ft ON t.FinanceTaxonomyId=ft.TaxonomyId
    WHERE t.ParentWorkOrderId=@WorkOrderId
    ORDER BY t.CreatedDate DESC;
END
GO

IF OBJECT_ID('dbo.usp_FinanceTask_GetById','P') IS NOT NULL DROP PROCEDURE dbo.usp_FinanceTask_GetById;
GO
CREATE PROCEDURE [dbo].[usp_FinanceTask_GetById] @TaskId BIGINT
AS BEGIN
    SET NOCOUNT ON;
    SELECT TOP 1 t.TaskId, t.ParentWorkOrderId, wo.TITLE AS ParentTicketTitle, t.Title, t.Description,
        t.CategoryId, COALESCE(c.CATEGORYNAME, ft.MainCatName) AS CategoryName,
        t.SubCategoryId, COALESCE(sc.NAME, ft.SubCatName) AS SubCategoryName,
        t.ItemId, COALESCE(i.NAME, ft.ItemName) AS ItemName, t.FinanceTaxonomyId,
        t.AssignedToUserId, ua.FullName AS AssignedToName, ua.Email AS AssignedToEmail,
        t.CreatedByUserId, uc.FullName AS CreatedByName,
        t.Status, t.DueDate, t.SlaText, t.CreatedDate, t.ModifiedDate, t.CompletedDate,
        t.RequiresApproval, t.ApprovalStatus, t.ApproverUserId, uap.FullName AS ApproverName, t.ApprovalRemarks,
        CASE WHEN t.Status IN (N'Pending',N'In Progress') AND t.DueDate IS NOT NULL AND t.DueDate < GETDATE() THEN 1 ELSE 0 END AS IsOverdue
    FROM dbo.Finance_TicketTasks t
    LEFT JOIN dbo.CategoryDefinition c ON t.CategoryId=c.CATEGORYID
    LEFT JOIN dbo.SubCategoryDefinition sc ON t.SubCategoryId=sc.SUBCATEGORYID
    LEFT JOIN dbo.ItemDefinition i ON t.ItemId=i.ITEMID
    LEFT JOIN dbo.Finance_Taxonomy ft ON t.FinanceTaxonomyId=ft.TaxonomyId
    INNER JOIN dbo.Users ua ON t.AssignedToUserId=ua.UserId
    INNER JOIN dbo.Users uc ON t.CreatedByUserId=uc.UserId
    LEFT JOIN dbo.Users uap ON t.ApproverUserId=uap.UserId
    LEFT JOIN dbo.WorkOrder wo ON t.ParentWorkOrderId=wo.WORKORDERID
    WHERE t.TaskId=@TaskId;
END
GO

IF OBJECT_ID('dbo.usp_FinanceTask_ListByAssignee','P') IS NOT NULL DROP PROCEDURE dbo.usp_FinanceTask_ListByAssignee;
GO
CREATE PROCEDURE [dbo].[usp_FinanceTask_ListByAssignee] @UserId INT, @StatusFilter NVARCHAR(20)=NULL
AS BEGIN
    SET NOCOUNT ON;
    SELECT t.TaskId, t.ParentWorkOrderId, wo.TITLE AS ParentTicketTitle, t.Title, t.Description,
        t.AssignedToUserId, ua.FullName AS AssignedToName, t.CreatedByUserId, uc.FullName AS CreatedByName,
        t.Status, t.DueDate, t.SlaText, t.CreatedDate, t.CompletedDate,
        COALESCE(c.CATEGORYNAME, ft.MainCatName) AS CategoryName, COALESCE(sc.NAME, ft.SubCatName) AS SubCategoryName, COALESCE(i.NAME, ft.ItemName) AS ItemName,
        t.RequiresApproval, t.ApprovalStatus, t.ApproverUserId, uap.FullName AS ApproverName,
        CASE WHEN t.Status IN (N'Pending',N'In Progress') AND t.DueDate IS NOT NULL AND t.DueDate < GETDATE() THEN 1 ELSE 0 END AS IsOverdue
    FROM dbo.Finance_TicketTasks t
    INNER JOIN dbo.Users ua ON t.AssignedToUserId=ua.UserId
    INNER JOIN dbo.Users uc ON t.CreatedByUserId=uc.UserId
    LEFT JOIN dbo.Users uap ON t.ApproverUserId=uap.UserId
    LEFT JOIN dbo.WorkOrder wo ON t.ParentWorkOrderId=wo.WORKORDERID
    LEFT JOIN dbo.CategoryDefinition c ON t.CategoryId=c.CATEGORYID
    LEFT JOIN dbo.SubCategoryDefinition sc ON t.SubCategoryId=sc.SUBCATEGORYID
    LEFT JOIN dbo.ItemDefinition i ON t.ItemId=i.ITEMID
    LEFT JOIN dbo.Finance_Taxonomy ft ON t.FinanceTaxonomyId=ft.TaxonomyId
    WHERE t.AssignedToUserId=@UserId AND (@StatusFilter IS NULL OR t.Status=@StatusFilter)
    ORDER BY CASE WHEN t.Status IN (N'Pending',N'In Progress',N'Awaiting Approval') THEN 0 ELSE 1 END, t.DueDate ASC, t.CreatedDate DESC;
END
GO

IF OBJECT_ID('dbo.usp_FinanceTask_ListByCreator','P') IS NOT NULL DROP PROCEDURE dbo.usp_FinanceTask_ListByCreator;
GO
CREATE PROCEDURE [dbo].[usp_FinanceTask_ListByCreator] @UserId INT, @StatusFilter NVARCHAR(20)=NULL
AS BEGIN
    SET NOCOUNT ON;
    SELECT t.TaskId, t.ParentWorkOrderId, wo.TITLE AS ParentTicketTitle, t.Title, t.Description,
        t.AssignedToUserId, ua.FullName AS AssignedToName, t.CreatedByUserId, uc.FullName AS CreatedByName,
        t.Status, t.DueDate, t.SlaText, t.CreatedDate, t.CompletedDate,
        COALESCE(c.CATEGORYNAME, ft.MainCatName) AS CategoryName, COALESCE(sc.NAME, ft.SubCatName) AS SubCategoryName, COALESCE(i.NAME, ft.ItemName) AS ItemName,
        t.RequiresApproval, t.ApprovalStatus, t.ApproverUserId, uap.FullName AS ApproverName,
        CASE WHEN t.Status IN (N'Pending',N'In Progress') AND t.DueDate IS NOT NULL AND t.DueDate < GETDATE() THEN 1 ELSE 0 END AS IsOverdue
    FROM dbo.Finance_TicketTasks t
    INNER JOIN dbo.Users ua ON t.AssignedToUserId=ua.UserId
    INNER JOIN dbo.Users uc ON t.CreatedByUserId=uc.UserId
    LEFT JOIN dbo.Users uap ON t.ApproverUserId=uap.UserId
    LEFT JOIN dbo.WorkOrder wo ON t.ParentWorkOrderId=wo.WORKORDERID
    LEFT JOIN dbo.CategoryDefinition c ON t.CategoryId=c.CATEGORYID
    LEFT JOIN dbo.SubCategoryDefinition sc ON t.SubCategoryId=sc.SUBCATEGORYID
    LEFT JOIN dbo.ItemDefinition i ON t.ItemId=i.ITEMID
    LEFT JOIN dbo.Finance_Taxonomy ft ON t.FinanceTaxonomyId=ft.TaxonomyId
    WHERE t.CreatedByUserId=@UserId AND (@StatusFilter IS NULL OR t.Status=@StatusFilter)
    ORDER BY CASE WHEN t.Status IN (N'Pending',N'In Progress',N'Awaiting Approval') THEN 0 ELSE 1 END, t.DueDate ASC, t.CreatedDate DESC;
END
GO

-- ─── 6. Pending approval for an approver ───────────────────────────────────
IF OBJECT_ID('dbo.usp_FinanceTask_ListPendingApproval','P') IS NOT NULL DROP PROCEDURE dbo.usp_FinanceTask_ListPendingApproval;
GO
CREATE PROCEDURE [dbo].[usp_FinanceTask_ListPendingApproval] @ApproverUserId INT
AS BEGIN
    SET NOCOUNT ON;
    SELECT t.TaskId, t.ParentWorkOrderId, wo.TITLE AS ParentTicketTitle, t.Title, t.Description,
        t.AssignedToUserId, ua.FullName AS AssignedToName, t.CreatedByUserId, uc.FullName AS CreatedByName,
        t.Status, t.DueDate, t.SlaText, t.CreatedDate, t.CompletedDate,
        COALESCE(c.CATEGORYNAME, ft.MainCatName) AS CategoryName, COALESCE(sc.NAME, ft.SubCatName) AS SubCategoryName, COALESCE(i.NAME, ft.ItemName) AS ItemName,
        t.RequiresApproval, t.ApprovalStatus, t.ApproverUserId, uap.FullName AS ApproverName,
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
    WHERE t.Status=N'Awaiting Approval' AND t.ApproverUserId=@ApproverUserId
    ORDER BY t.CreatedDate DESC;
END
GO

-- ─── 7. History: show task lifecycle entries by their sentence ─────────────
CREATE OR ALTER PROCEDURE [dbo].[usp_WorkOrder_GetUpdateHistory] @WorkOrderId BIGINT
AS BEGIN
    SET NOCOUNT ON;
    SELECT h.SLNO AS Id, h.WOID AS WorkOrderId, h.Field_name AS FieldName, h.Old_value AS OldValue, h.New_nValue AS NewValue,
        h.Updated_by AS ChangedByUserId, COALESCE(u.FullName,u.Username,h.Updated_by) AS ChangedByUserName,
        COALESCE(u.Email,N'') AS ChangedByEmail, COALESCE(u.Role,N'') AS ChangedByRole, h.Updated_on AS ChangedDateTime,
        CASE
            WHEN h.Field_name='Created' THEN N'Ticket created'
            WHEN h.Field_name LIKE 'Task%' THEN ISNULL(h.New_nValue, h.Field_name)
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
