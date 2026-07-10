-- ============================================================================
-- Task On-Hold model (items 7 / 9 / 12 / 13)
--   * Allow 'On Hold' as a task status (widen CK_FinTask_Status).
--   * One active task at a time: creating a new task — or resuming/starting one —
--     puts every OTHER workable task on the same ticket On Hold (+ ticket timeline
--     rows, so history reflects it).
--   * Block resolving/closing a ticket while ANY task is still Pending / In
--     Progress / Awaiting Approval / On Hold.
-- Idempotent (CREATE OR ALTER / constraint re-add).
-- ============================================================================
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

-- 1. Widen the status CHECK to include 'On Hold'.
IF EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = 'CK_FinTask_Status')
    ALTER TABLE dbo.Finance_TicketTasks DROP CONSTRAINT CK_FinTask_Status;
GO
ALTER TABLE dbo.Finance_TicketTasks WITH CHECK
    ADD CONSTRAINT CK_FinTask_Status CHECK
    ([Status] IN (N'Pending', N'In Progress', N'On Hold', N'Awaiting Approval', N'Completed', N'Cancelled'));
GO

-- 2. Task status update — allow On Hold; resuming to In Progress holds the others.
CREATE OR ALTER PROCEDURE dbo.usp_FinanceTask_UpdateStatus
    @TaskId      BIGINT,
    @Status      NVARCHAR(20),
    @ModifiedBy  INT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF @Status NOT IN (N'Pending', N'In Progress', N'On Hold', N'Completed', N'Cancelled')
        THROW 50032, 'Invalid task status.', 1;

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
        ModifiedDate  = @Now,
        CompletedDate = CASE WHEN @Status = N'Completed' THEN @Now ELSE CompletedDate END
    WHERE TaskId = @TaskId;

    IF @Prev <> @Status
        INSERT INTO dbo.WO_update_history (WOID, Field_name, Field_desc, Old_value, New_nValue, Updated_by, Updated_on)
        VALUES (@Parent, N'Task Status', N'Task status changed', @Prev,
                LEFT(N'Task "' + @Title + N'" ' + @Status, 300),
                CONVERT(VARCHAR(50), ISNULL(@ModifiedBy, 0)), @Now);
END
GO

-- 3. Task create — new task becomes the active one; the rest go On Hold.
CREATE OR ALTER PROCEDURE [dbo].[usp_FinanceTask_Create]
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

    -- Capture the currently-workable tasks BEFORE inserting the new one — they get held.
    DECLARE @Held TABLE (TaskId BIGINT, Title NVARCHAR(500));
    INSERT INTO @Held (TaskId, Title)
    SELECT TaskId, Title FROM dbo.Finance_TicketTasks
    WHERE ParentWorkOrderId = @ParentWorkOrderId AND Status IN (N'Pending', N'In Progress');

    INSERT INTO dbo.Finance_TicketTasks
        (ParentWorkOrderId, Title, Description, CategoryId, SubCategoryId, ItemId, FinanceTaxonomyId,
         AssignedToUserId, CreatedByUserId, Status, DueDate, SlaText, RequiresApproval, ApprovalStatus)
    VALUES
        (@ParentWorkOrderId, @Title, @Description, @CategoryId, @SubCategoryId, @ItemId, @FinanceTaxonomyId,
         @AssignedToUserId, @CreatedByUserId, N'In Progress', @FinalDue, @SlaText, @RequiresApproval, NULL);
    SET @NewTaskId=SCOPE_IDENTITY();

    -- One active task at a time: hold the previously-workable tasks (the new one is active).
    IF EXISTS (SELECT 1 FROM @Held)
    BEGIN
        UPDATE dbo.Finance_TicketTasks SET Status = N'On Hold', ModifiedDate = @Now
        WHERE TaskId IN (SELECT TaskId FROM @Held);

        INSERT INTO dbo.WO_update_history (WOID, Field_name, Field_desc, Old_value, New_nValue, Updated_by, Updated_on)
        SELECT @ParentWorkOrderId, N'Task On Hold', N'Task auto-held (new task became active)', NULL,
               LEFT(N'Task "' + h.Title + N'" put on hold | new task "' + @Title + N'" became active', 300),
               CONVERT(VARCHAR(50), @CreatedByUserId), @Now
        FROM @Held h;
    END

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

-- 4. Block resolve while any task is open OR on hold.
CREATE OR ALTER PROCEDURE [dbo].[usp_WorkOrder_UpdateStatus]
    @WorkOrderId BIGINT,
    @StatusId BIGINT,
    @Resolution NVARCHAR(MAX) = NULL,
    @OnHoldReason NVARCHAR(MAX) = NULL,
    @CancelledReason NVARCHAR(MAX) = NULL,
    @ReopenReason NVARCHAR(MAX) = NULL,
    @ModifiedBy BIGINT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @PreviousStatusId BIGINT;
    DECLARE @NewStatusId BIGINT;
    DECLARE @InProgressStatusId BIGINT;
    DECLARE @OnHoldStatusId BIGINT;
    DECLARE @ClosedStatusId BIGINT;
    DECLARE @ResolvedStatusId BIGINT;
    DECLARE @CancelledStatusId BIGINT;

    SELECT @NewStatusId = STATUSID FROM dbo.StatusDefinition WHERE STATUSNAME LIKE '%Open%' OR STATUSNAME LIKE '%New%';
    SELECT @InProgressStatusId = STATUSID FROM dbo.StatusDefinition WHERE STATUSNAME LIKE '%Progress%';
    SELECT @OnHoldStatusId = STATUSID FROM dbo.StatusDefinition WHERE STATUSNAME LIKE '%Hold%';
    SELECT @ClosedStatusId = STATUSID FROM dbo.StatusDefinition WHERE STATUSNAME LIKE '%Closed%';
    SELECT @ResolvedStatusId = STATUSID FROM dbo.StatusDefinition WHERE STATUSNAME LIKE '%Resolved%';
    SELECT @CancelledStatusId = STATUSID FROM dbo.StatusDefinition WHERE STATUSNAME LIKE '%Cancel%';

    SELECT @PreviousStatusId = STATUSID FROM dbo.WorkOrder WHERE WORKORDERID = @WorkOrderId;

    -- Guard: cannot resolve/close/complete while tasks are still open OR on hold.
    DECLARE @TargetStatusName NVARCHAR(100) = (SELECT STATUSNAME FROM dbo.StatusDefinition WHERE STATUSID = @StatusId);
    IF (@TargetStatusName LIKE '%Resolv%' OR @TargetStatusName LIKE '%Clos%' OR @TargetStatusName LIKE '%Complet%')
       AND EXISTS (SELECT 1 FROM dbo.Finance_TicketTasks
                   WHERE ParentWorkOrderId = @WorkOrderId AND Status IN (N'Pending', N'In Progress', N'Awaiting Approval', N'On Hold'))
        THROW 50040, 'This ticket has open or on-hold tasks. Complete or cancel them before resolving the ticket.', 1;

    -- On-Hold: opening a hold record
    IF @StatusId = @OnHoldStatusId AND @PreviousStatusId <> @OnHoldStatusId
    BEGIN
        INSERT INTO dbo.WorkOrder_OnHoldHistory (WorkOrderId, HoldStartTime, Reason, HeldByUserId, CreatedDate)
        VALUES (@WorkOrderId, GETDATE(), @OnHoldReason, @ModifiedBy, GETDATE());
    END

    -- Resuming from On-Hold: close record + extend due date by hold business minutes
    IF @PreviousStatusId = @OnHoldStatusId AND @StatusId <> @OnHoldStatusId
    BEGIN
        DECLARE @HoldStartTime DATETIME;
        DECLARE @HoldEndNow DATETIME = GETDATE();
        SELECT TOP 1 @HoldStartTime = HoldStartTime FROM dbo.WorkOrder_OnHoldHistory WHERE WorkOrderId = @WorkOrderId AND HoldEndTime IS NULL;
        UPDATE dbo.WorkOrder_OnHoldHistory
        SET HoldEndTime = @HoldEndNow, HoldDurationMinutes = DATEDIFF(MINUTE, HoldStartTime, @HoldEndNow), ResumedByUserId = @ModifiedBy
        WHERE WorkOrderId = @WorkOrderId AND HoldEndTime IS NULL;

        DECLARE @CurrentDueDate DATETIME;
        SELECT @CurrentDueDate = DUEBYTIME FROM dbo.WorkOrder WHERE WORKORDERID = @WorkOrderId;
        IF @CurrentDueDate IS NOT NULL AND @HoldStartTime IS NOT NULL
        BEGIN
            DECLARE @HoldBusinessMinutes INT = 0;
            EXEC dbo.usp_CalculateBusinessHours @FromDate = @HoldStartTime, @ToDate = @HoldEndNow, @BusinessMinutes = @HoldBusinessMinutes OUTPUT;
            IF @HoldBusinessMinutes > 0
            BEGIN
                DECLARE @NewDueDate DATETIME;
                EXEC dbo.usp_CalculateDueDate @StartDate = @CurrentDueDate, @SLAMinutes = @HoldBusinessMinutes, @DueDate = @NewDueDate OUTPUT;
                INSERT INTO dbo.WO_update_history (WOID, Field_name, Old_value, New_nValue, Updated_by, Updated_on)
                VALUES (@WorkOrderId, 'DueDate', CONVERT(NVARCHAR(50), @CurrentDueDate, 120), CONVERT(NVARCHAR(50), @NewDueDate, 120), @ModifiedBy, GETDATE());
                UPDATE dbo.WorkOrder SET DUEBYTIME = @NewDueDate WHERE WORKORDERID = @WorkOrderId;
            END
        END
    END

    -- Reopen history
    IF @PreviousStatusId = @ResolvedStatusId AND @StatusId IN (@NewStatusId, @InProgressStatusId)
    BEGIN
        INSERT INTO dbo.WorkOrder_ReopenHistory (WorkOrderId, ReopenedDateTime, ReopenedByUserId, PreviousStatusId, NewStatusId, Reason, CreatedDate)
        VALUES (@WorkOrderId, GETDATE(), @ModifiedBy, @PreviousStatusId, @StatusId, @ReopenReason, GETDATE());
    END

    -- Status change history
    IF @PreviousStatusId <> @StatusId
    BEGIN
        DECLARE @OldStatusName NVARCHAR(100), @NewStatusName NVARCHAR(100);
        SELECT @OldStatusName = STATUSNAME FROM dbo.StatusDefinition WHERE STATUSID = @PreviousStatusId;
        SELECT @NewStatusName = STATUSNAME FROM dbo.StatusDefinition WHERE STATUSID = @StatusId;
        INSERT INTO dbo.WO_update_history (WOID, Field_name, Old_value, New_nValue, Updated_by, Updated_on)
        VALUES (@WorkOrderId, 'Status', @OldStatusName, @NewStatusName, @ModifiedBy, GETDATE());
    END

    UPDATE dbo.WorkOrder
    SET STATUSID = @StatusId,
        Resolution = CASE WHEN @Resolution IS NOT NULL THEN @Resolution ELSE Resolution END,
        On_Hold_Reason = CASE WHEN @StatusId = @OnHoldStatusId THEN COALESCE(@OnHoldReason, On_Hold_Reason) ELSE On_Hold_Reason END,
        CancelledReason = CASE WHEN @StatusId = @CancelledStatusId THEN COALESCE(@CancelledReason, CancelledReason) ELSE CancelledReason END,
        RESOLVEDTIME = CASE WHEN @StatusId = @ResolvedStatusId AND @PreviousStatusId <> @ResolvedStatusId THEN GETDATE() ELSE RESOLVEDTIME END,
        COMPLETEDTIME = CASE WHEN @StatusId = @ClosedStatusId AND @PreviousStatusId <> @ClosedStatusId THEN GETDATE() ELSE COMPLETEDTIME END,
        Modify_by = @ModifiedBy,
        MODIFIEDTIME = GETDATE()
    WHERE WORKORDERID = @WorkOrderId;

    SELECT @@ROWCOUNT AS RowsAffected;
END
GO
