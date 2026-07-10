-- Auto-spawn predefined tasks. On ticket creation, every MANDATORY predefined
-- task for the ticket's taxonomy node is created + started automatically:
-- assigned round-robin from the task's OWN pool, due date from the task's OWN
-- SLA (working days), approval-required. The task SLA also extends the ticket
-- due date. The same spawn SP is reused for one-click adding the OPTIONAL task.
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

-- Create one Finance_TicketTask from a predefined-task template.
CREATE OR ALTER PROCEDURE dbo.usp_FinanceTask_SpawnPredefined
    @PredefinedTaskId  INT,
    @ParentWorkOrderId BIGINT,
    @CreatedByUserId   INT,
    @NewTaskId         BIGINT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET @NewTaskId = NULL;

    DECLARE @TaxonomyId BIGINT, @Name NVARCHAR(400), @SlaText NVARCHAR(50),
            @SlaDays INT, @IsMandatory BIT;
    SELECT @TaxonomyId=TaxonomyId, @Name=TaskName, @SlaText=SlaText,
           @SlaDays=ISNULL(SlaDays,0), @IsMandatory=IsMandatory
    FROM dbo.Finance_PredefinedTask WHERE PredefinedTaskId=@PredefinedTaskId AND IsActive=1;
    IF @Name IS NULL RETURN;   -- unknown/inactive template, nothing to do

    DECLARE @Now DATETIME = GETDATE();

    -- Assignee from the task's OWN round-robin pool (falls back to Ahmad/Jeanar).
    DECLARE @uid INT, @anm NVARCHAR(200);
    EXEC dbo.usp_Finance_PredefinedTask_NextAssignee @PredefinedTaskId=@PredefinedTaskId,
         @UserId=@uid OUTPUT, @AssigneeName=@anm OUTPUT;

    -- Due date from the task's OWN SLA (working days, UAE weekend aware).
    DECLARE @Due DATETIME = NULL;
    IF @SlaDays > 0 EXEC dbo.usp_Finance_PreviewDueDate @SlaDays=@SlaDays, @StartDate=@Now, @DueDate=@Due OUTPUT;

    -- Mandatory predefined tasks always require approval; optional ones do not.
    DECLARE @ReqAppr BIT = @IsMandatory;
    DECLARE @AssigneeFull NVARCHAR(200) = (SELECT FullName FROM dbo.Users WHERE UserId=@uid);

    INSERT INTO dbo.Finance_TicketTasks
        (ParentWorkOrderId, Title, Description, FinanceTaxonomyId, AssignedToUserId, CreatedByUserId,
         Status, DueDate, SlaText, RequiresApproval, ApprovalStatus)
    VALUES
        (@ParentWorkOrderId, @Name, NULL, @TaxonomyId, @uid, @CreatedByUserId,
         N'In Progress', @Due, @SlaText, @ReqAppr, NULL);
    SET @NewTaskId = SCOPE_IDENTITY();

    -- The task SLA extends the parent ticket's due date.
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

-- Re-author usp_WorkOrder_Create to auto-spawn mandatory predefined tasks after
-- the ticket row is written (keeps the mandatory-Section guard from the prior migration).
CREATE OR ALTER PROCEDURE [dbo].[usp_WorkOrder_Create]
    @Title           NVARCHAR(500),
    @Description     NVARCHAR(MAX) = NULL,
    @RequesterId     BIGINT,
    @PriorityId      BIGINT        = NULL,
    @BusinessUnitId  BIGINT        = NULL,
    @CategoryId      BIGINT        = NULL,
    @SubCategoryId   BIGINT        = NULL,
    @ItemId          BIGINT        = NULL,
    @TechnicianId    BIGINT        = NULL,
    @SiteId          BIGINT        = NULL,
    @RequestTypeId   BIGINT        = NULL,
    @ModeId          BIGINT        = NULL,
    @CreatedBy       BIGINT        = NULL,
    @SectionId          INT        = NULL,
    @FinanceTaxonomyId  BIGINT     = NULL,
    @NewWorkOrderId  BIGINT        OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    -- Section is mandatory: reject before any row is written.
    IF @SectionId IS NULL OR @SectionId <= 0
    BEGIN
        RAISERROR('Section is required.', 16, 1);
        RETURN;
    END

    IF @PriorityId IS NULL SET @PriorityId = 3;

    DECLARE @SLAId BIGINT = NULL, @SLADays INT = 0, @SLAHours INT = 0;
    DECLARE @DueDate DATETIME = NULL, @Now DATETIME = GETDATE();

    -- Finance taxonomy path (new universal model)
    IF @FinanceTaxonomyId IS NOT NULL
    BEGIN
        DECLARE @TaxSlaDays INT = NULL;
        SELECT @TaxSlaDays = SlaDays FROM dbo.Finance_Taxonomy WHERE TaxonomyId = @FinanceTaxonomyId;

        IF @TechnicianId IS NULL
        BEGIN
            DECLARE @nm NVARCHAR(200);
            EXEC dbo.usp_Finance_Taxonomy_NextTechnician
                @TaxonomyId = @FinanceTaxonomyId,
                @TechnicianId = @TechnicianId OUTPUT,
                @AssigneeName = @nm OUTPUT;
        END

        IF @TaxSlaDays IS NOT NULL AND @TaxSlaDays > 0
            EXEC dbo.usp_Finance_PreviewDueDate @SlaDays = @TaxSlaDays, @StartDate = @Now, @DueDate = @DueDate OUTPUT;
    END
    ELSE
    BEGIN
        -- Legacy item-driven path (unchanged)
        IF @TechnicianId IS NULL AND @ItemId IS NOT NULL
            EXEC dbo.usp_FinanceAssignment_PickForItem @ItemId = @ItemId, @TechnicianId = @TechnicianId OUTPUT;

        IF @ItemId IS NOT NULL
            SELECT TOP 1 @SLAId = fs.FinanceSLAId, @SLADays = ISNULL(fs.ResolutionDays,0), @SLAHours = ISNULL(fs.ResolutionHours,0)
            FROM dbo.Finance_SLADefinition fs WHERE fs.ItemId = @ItemId AND fs.IsActive = 1;

        IF @SLAId IS NOT NULL AND (@SLADays > 0 OR @SLAHours > 0)
        BEGIN
            DECLARE @WH_Start TIME='09:00:00', @WH_End TIME='18:00:00';
            SELECT TOP 1 @WH_Start=ISNULL(StartTime,'09:00:00'), @WH_End=ISNULL(EndTime,'18:00:00') FROM dbo.WorkingHours;
            DECLARE @WorkMinsPerDay INT = DATEDIFF(MINUTE,@WH_Start,@WH_End);
            IF @WorkMinsPerDay <= 0 SET @WorkMinsPerDay = 540;
            DECLARE @TotalSLAMinutes INT = (@SLADays*@WorkMinsPerDay)+(@SLAHours*60);
            IF @TotalSLAMinutes > 0
                EXEC dbo.usp_CalculateDueDate @StartDate=@Now, @SLAMinutes=@TotalSLAMinutes, @DueDate=@DueDate OUTPUT;
        END
    END

    DECLARE @StatusId BIGINT = CASE WHEN @TechnicianId IS NULL THEN 301 ELSE 1 END;

    INSERT INTO dbo.WorkOrder (
        TITLE, DESCRIPTION, REQUESTERID, STATUSID, PRIORITYID,
        CATEGORYID, SUBCATEGORYID, BusinessUnitId, ItemId,
        TECHNICIANID, SITEID, REQUESTTYPEID, MODEID,
        SLAID, DUEBYTIME, CREATEDTIME, CREATEDBYID,
        SectionId, FinanceTaxonomyId
    )
    VALUES (
        @Title, @Description, @RequesterId, @StatusId, @PriorityId,
        @CategoryId, @SubCategoryId, @BusinessUnitId, @ItemId,
        @TechnicianId, @SiteId, @RequestTypeId, @ModeId,
        @SLAId, @DueDate, GETDATE(), @CreatedBy,
        @SectionId, @FinanceTaxonomyId
    );

    SET @NewWorkOrderId = SCOPE_IDENTITY();

    IF @TechnicianId IS NOT NULL AND @CategoryId IS NOT NULL
    BEGIN
        IF EXISTS (SELECT 1 FROM dbo.CategoryAssignmentTracker WHERE CategoryId=@CategoryId)
            UPDATE dbo.CategoryAssignmentTracker SET LastAssignedTechnicianId=@TechnicianId, LastAssignedDate=GETDATE() WHERE CategoryId=@CategoryId;
        ELSE
            INSERT INTO dbo.CategoryAssignmentTracker (CategoryId, LastAssignedTechnicianId, LastAssignedDate) VALUES (@CategoryId, @TechnicianId, GETDATE());
    END

    -- Auto-spawn MANDATORY predefined tasks for this taxonomy node (each starts
    -- active, assigned from its own pool, approval-required; extends ticket due date).
    IF @FinanceTaxonomyId IS NOT NULL
       AND EXISTS (SELECT 1 FROM dbo.Finance_PredefinedTask WHERE TaxonomyId=@FinanceTaxonomyId AND IsActive=1 AND IsMandatory=1)
    BEGIN
        DECLARE @TaskCreator INT = CAST(ISNULL(@CreatedBy, @RequesterId) AS INT);
        DECLARE @pid INT, @spawned BIGINT;
        DECLARE pc CURSOR LOCAL FAST_FORWARD FOR
            SELECT PredefinedTaskId FROM dbo.Finance_PredefinedTask
            WHERE TaxonomyId=@FinanceTaxonomyId AND IsActive=1 AND IsMandatory=1
            ORDER BY SeqNo, PredefinedTaskId;
        OPEN pc; FETCH NEXT FROM pc INTO @pid;
        WHILE @@FETCH_STATUS=0
        BEGIN
            EXEC dbo.usp_FinanceTask_SpawnPredefined
                 @PredefinedTaskId=@pid, @ParentWorkOrderId=@NewWorkOrderId,
                 @CreatedByUserId=@TaskCreator, @NewTaskId=@spawned OUTPUT;
            FETCH NEXT FROM pc INTO @pid;
        END
        CLOSE pc; DEALLOCATE pc;
    END
END
GO
