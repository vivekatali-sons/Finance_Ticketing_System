-- Mark imported mandatory tasks (e.g. Vendor Reconciliation) so they cannot be
-- cancelled. Optional tasks remain cancellable. Adds Finance_TicketTasks.IsMandatory,
-- sets it on spawn, backfills existing rows, blocks cancel, and surfaces the flag.
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

IF COL_LENGTH('dbo.Finance_TicketTasks', 'IsMandatory') IS NULL
    ALTER TABLE dbo.Finance_TicketTasks ADD IsMandatory BIT NOT NULL CONSTRAINT DF_FinTask_IsMandatory DEFAULT 0;
GO

-- Backfill: any existing task matching a mandatory predefined task on its node.
UPDATE t SET t.IsMandatory = 1
FROM dbo.Finance_TicketTasks t
WHERE EXISTS (
    SELECT 1 FROM dbo.Finance_PredefinedTask p
    WHERE p.TaxonomyId = t.FinanceTaxonomyId AND p.IsMandatory = 1 AND p.TaskName = t.Title);
GO

-- Spawn now stamps IsMandatory from the template.
CREATE OR ALTER PROCEDURE dbo.usp_FinanceTask_SpawnPredefined
    @PredefinedTaskId  INT,
    @ParentWorkOrderId BIGINT,
    @CreatedByUserId   INT,
    @NewTaskId         BIGINT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET @NewTaskId = NULL;

    DECLARE @TaxonomyId BIGINT, @Name NVARCHAR(400), @SlaText NVARCHAR(50), @SlaDays INT, @IsMandatory BIT;
    SELECT @TaxonomyId=TaxonomyId, @Name=TaskName, @SlaText=SlaText, @SlaDays=ISNULL(SlaDays,0), @IsMandatory=IsMandatory
    FROM dbo.Finance_PredefinedTask WHERE PredefinedTaskId=@PredefinedTaskId AND IsActive=1;
    IF @Name IS NULL RETURN;

    DECLARE @Now DATETIME = GETDATE();
    DECLARE @uid INT, @anm NVARCHAR(200);
    EXEC dbo.usp_Finance_PredefinedTask_NextAssignee @PredefinedTaskId=@PredefinedTaskId, @UserId=@uid OUTPUT, @AssigneeName=@anm OUTPUT;

    DECLARE @Due DATETIME = NULL;
    IF @SlaDays > 0 EXEC dbo.usp_Finance_PreviewDueDate @SlaDays=@SlaDays, @StartDate=@Now, @DueDate=@Due OUTPUT;

    DECLARE @ReqAppr BIT = @IsMandatory;
    DECLARE @AssigneeFull NVARCHAR(200) = (SELECT FullName FROM dbo.Users WHERE UserId=@uid);

    INSERT INTO dbo.Finance_TicketTasks
        (ParentWorkOrderId, Title, Description, FinanceTaxonomyId, AssignedToUserId, CreatedByUserId,
         Status, DueDate, SlaText, RequiresApproval, ApprovalStatus, IsMandatory)
    VALUES
        (@ParentWorkOrderId, @Name, NULL, @TaxonomyId, @uid, @CreatedByUserId,
         N'In Progress', @Due, @SlaText, @ReqAppr, NULL, @IsMandatory);
    SET @NewTaskId = SCOPE_IDENTITY();

    IF @SlaDays > 0
    BEGIN
        DECLARE @ParentDue DATETIME = (SELECT DUEBYTIME FROM dbo.WorkOrder WHERE WORKORDERID=@ParentWorkOrderId);
        DECLARE @NewParentDue DATETIME, @StartFrom DATETIME = ISNULL(@ParentDue, @Now);
        EXEC dbo.usp_Finance_PreviewDueDate @SlaDays=@SlaDays, @StartDate=@StartFrom, @DueDate=@NewParentDue OUTPUT;
        UPDATE dbo.WorkOrder SET DUEBYTIME=@NewParentDue WHERE WORKORDERID=@ParentWorkOrderId;
    END

    INSERT INTO dbo.WO_update_history (WOID, Field_name, Field_desc, Old_value, New_nValue, Updated_by, Updated_on)
    VALUES (@ParentWorkOrderId, N'Task Added',
            CASE WHEN @IsMandatory=1 THEN N'Predefined mandatory task auto-started' ELSE N'Predefined optional task added' END,
            NULL,
            LEFT(CASE WHEN @IsMandatory=1 THEN N'Mandatory task "' ELSE N'Optional task "' END
                 + @Name + N'" assigned to ' + ISNULL(@AssigneeFull, N'?')
                 + CASE WHEN @ReqAppr=1 THEN N' (approval required)' ELSE N'' END, 300),
            CONVERT(VARCHAR(50), @CreatedByUserId), GETDATE());
END
GO

-- Cancel now refuses mandatory tasks.
CREATE OR ALTER PROCEDURE dbo.usp_FinanceTask_Cancel
    @TaskId BIGINT, @UserId INT, @Reason NVARCHAR(500) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Parent BIGINT, @Title NVARCHAR(500), @Status NVARCHAR(30), @IsMandatory BIT;
    SELECT @Parent=ParentWorkOrderId, @Title=Title, @Status=Status, @IsMandatory=IsMandatory
    FROM dbo.Finance_TicketTasks WHERE TaskId=@TaskId;
    IF @Parent IS NULL THROW 50030,'Task not found.',1;
    IF @Status IN (N'Completed', N'Cancelled') THROW 50034,'Task is already closed.',1;
    IF @IsMandatory = 1 THROW 50035,'A mandatory task cannot be cancelled.',1;

    DECLARE @who NVARCHAR(200)=(SELECT FullName FROM dbo.Users WHERE UserId=@UserId);
    UPDATE dbo.Finance_TicketTasks SET Status=N'Cancelled', AwaitingApprovalSince=NULL, ModifiedDate=GETDATE() WHERE TaskId=@TaskId;

    INSERT INTO dbo.WO_update_history (WOID, Field_name, Field_desc, Old_value, New_nValue, Updated_by, Updated_on)
    VALUES (@Parent, N'Task Cancelled', N'Task cancelled', NULL,
            LEFT(N'Task "'+@Title+N'" cancelled by '+ISNULL(@who,N'?')+ISNULL(N' | Reason: '+NULLIF(@Reason,N''), N''),300),
            CONVERT(VARCHAR(50),@UserId), GETDATE());
END
GO

-- Surface IsMandatory in the get/list SPs.
CREATE OR ALTER PROCEDURE [dbo].[usp_FinanceTask_GetById] @TaskId BIGINT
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
        t.IsMandatory,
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

CREATE OR ALTER PROCEDURE [dbo].[usp_FinanceTask_ListByTicket] @WorkOrderId BIGINT
AS BEGIN
    SET NOCOUNT ON;
    SELECT t.TaskId, t.ParentWorkOrderId, wo.TITLE AS ParentTicketTitle, t.Title, t.Description,
        t.AssignedToUserId, ua.FullName AS AssignedToName, t.CreatedByUserId, uc.FullName AS CreatedByName,
        t.Status, t.DueDate, t.SlaText, t.CreatedDate, t.CompletedDate,
        COALESCE(c.CATEGORYNAME, ft.MainCatName) AS CategoryName, COALESCE(sc.NAME, ft.SubCatName) AS SubCategoryName, COALESCE(i.NAME, ft.ItemName) AS ItemName,
        t.RequiresApproval, t.ApprovalStatus, t.ApproverUserId, uap.FullName AS ApproverName,
        t.IsMandatory,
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
