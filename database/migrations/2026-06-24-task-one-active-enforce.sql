-- ============================================================================
-- ENFORCE: a ticket can have only ONE actively-running task at a time.
--
-- Bug: when a ticket auto-spawns multiple mandatory tasks (usp_FinanceTask_Spawn-
-- Predefined inserts each as 'In Progress'), nothing held the others, so several
-- tasks showed 'Active'. The one-active logic only lived in the manual-add / resume
-- SPs. This moves enforcement into a TRIGGER so it holds on EVERY path.
--
-- Rules (per the user):
--   * The task that just became active stays active; every OTHER In Progress task
--     on the ticket goes On Hold.
--   * A held task's SLA PAUSES (OnHoldSince stamped) and the ticket timeline shows it.
--   * When a held task becomes active again, its SLA RESUMES (DueDate pushed out by
--     the paused duration) and the timeline shows it. Only one task's SLA runs at a time.
-- Idempotent.
-- ============================================================================

-- 1. Task-level SLA-pause stamp (non-NULL ⇒ this task's SLA is paused since then).
IF COL_LENGTH('dbo.Finance_TicketTasks', 'OnHoldSince') IS NULL
    ALTER TABLE dbo.Finance_TicketTasks ADD OnHoldSince DATETIME NULL;
GO

-- 2. Data fix: existing tickets with >1 In Progress → keep the newest active, hold the rest.
;WITH ranked AS (
    SELECT TaskId, ParentWorkOrderId, Title,
           ROW_NUMBER() OVER (PARTITION BY ParentWorkOrderId ORDER BY TaskId DESC) AS rn
    FROM dbo.Finance_TicketTasks WHERE Status = N'In Progress'
)
INSERT INTO dbo.WO_update_history (WOID, Field_name, Field_desc, Old_value, New_nValue, Updated_by, Updated_on)
SELECT r.ParentWorkOrderId, N'Task On Hold', N'Task SLA paused (only one task runs at a time)', NULL,
       LEFT(N'Task "' + r.Title + N'" put on hold | SLA paused (another task is active)', 300), N'system', GETDATE()
FROM ranked r WHERE r.rn > 1;

;WITH ranked AS (
    SELECT TaskId, ROW_NUMBER() OVER (PARTITION BY ParentWorkOrderId ORDER BY TaskId DESC) AS rn
    FROM dbo.Finance_TicketTasks WHERE Status = N'In Progress'
)
UPDATE t SET t.Status = N'On Hold', t.OnHoldSince = ISNULL(t.OnHoldSince, GETDATE()), t.ModifiedDate = GETDATE()
FROM dbo.Finance_TicketTasks t JOIN ranked r ON r.TaskId = t.TaskId WHERE r.rn > 1;
GO

-- 3. The enforcement trigger.
CREATE OR ALTER TRIGGER dbo.TR_FinTask_OneActive
ON dbo.Finance_TicketTasks
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    -- Don't recurse on our own UPDATEs.
    IF TRIGGER_NESTLEVEL(OBJECT_ID('dbo.TR_FinTask_OneActive')) > 1 RETURN;
    -- Only act when something is (now) In Progress.
    IF NOT EXISTS (SELECT 1 FROM inserted WHERE Status = N'In Progress') RETURN;

    DECLARE @Now DATETIME = GETDATE();

    -- (a) Hold every In Progress task that is NOT the one(s) that just became active.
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

    -- (b) Catch-all: any On Hold task on an affected ticket missing OnHoldSince gets stamped.
    UPDATE t SET t.OnHoldSince = @Now
    FROM dbo.Finance_TicketTasks t
    WHERE t.Status = N'On Hold' AND t.OnHoldSince IS NULL
      AND t.ParentWorkOrderId IN (SELECT ParentWorkOrderId FROM inserted WHERE Status = N'In Progress');

    -- (c) Resume SLA for a task that just became active and was paused: push DueDate out
    --     by the paused minutes, clear OnHoldSince, timeline.
    DECLARE @Res TABLE (TaskId BIGINT, WO BIGINT, Title NVARCHAR(500), Mins INT);
    INSERT INTO @Res (TaskId, WO, Title, Mins)
    SELECT t.TaskId, t.ParentWorkOrderId, t.Title, DATEDIFF(MINUTE, t.OnHoldSince, @Now)
    FROM dbo.Finance_TicketTasks t
    JOIN inserted i ON i.TaskId = t.TaskId
    WHERE t.Status = N'In Progress' AND t.OnHoldSince IS NOT NULL;

    UPDATE t SET t.DueDate = CASE WHEN t.DueDate IS NOT NULL AND r.Mins > 0 THEN DATEADD(MINUTE, r.Mins, t.DueDate) ELSE t.DueDate END,
                 t.OnHoldSince = NULL, t.ModifiedDate = @Now
    FROM dbo.Finance_TicketTasks t JOIN @Res r ON r.TaskId = t.TaskId;

    INSERT INTO dbo.WO_update_history (WOID, Field_name, Field_desc, Old_value, New_nValue, Updated_by, Updated_on)
    SELECT r.WO, N'Task Resumed', N'Task SLA resumed (now the active task)', NULL,
           LEFT(N'Task "' + r.Title + N'" resumed | SLA running again'
                + CASE WHEN r.Mins > 0 THEN N' (due +' + CAST(r.Mins AS NVARCHAR(10)) + N'm)' ELSE N'' END, 300), N'system', @Now
    FROM @Res r;
END
GO

-- 4. usp_FinanceTask_Create — drop the in-SP @Held block (the trigger now holds
--    others + pauses SLA). New task is inserted In Progress; trigger makes it the
--    single active task. (Carries the BU resolver + on-hold model + SLA + history.)
CREATE OR ALTER PROCEDURE [dbo].[usp_FinanceTask_Create]
    @ParentWorkOrderId BIGINT, @Title NVARCHAR(500), @Description NVARCHAR(MAX)=NULL,
    @CategoryId BIGINT=NULL, @SubCategoryId BIGINT=NULL, @ItemId BIGINT=NULL,
    @FinanceTaxonomyId BIGINT=NULL, @AssignedToUserId INT=NULL, @CreatedByUserId INT,
    @DueDate DATETIME=NULL, @RequiresApproval BIT=0, @NewTaskId BIGINT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM dbo.WorkOrder WHERE WORKORDERID=@ParentWorkOrderId) THROW 50030,'Parent ticket not found.',1;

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
            DECLARE @BUx BIGINT = (SELECT BusinessUnitId FROM dbo.WorkOrder WHERE WORKORDERID=@ParentWorkOrderId);
            DECLARE @rUid BIGINT, @rNm NVARCHAR(200);
            EXEC dbo.usp_Finance_ResolveAssignee @TaxonomyId=@FinanceTaxonomyId, @BusinessUnitId=@BUx,
                 @UserId=@rUid OUTPUT, @Name=@rNm OUTPUT;
            IF @rUid IS NOT NULL SET @AssignedToUserId = @rUid;
            ELSE
            BEGIN
                DECLARE @AutoUser BIGINT=NULL, @nm NVARCHAR(200);
                EXEC dbo.usp_Finance_Taxonomy_NextUser @TaxonomyId=@FinanceTaxonomyId, @UserId=@AutoUser OUTPUT, @AssigneeName=@nm OUTPUT;
                SET @AssignedToUserId=@AutoUser;
            END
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
