-- ============================================================================
-- 2026-06-10  ·  Task activates on create + extends parent ticket SLA
-- ============================================================================
-- A task is "activated" the moment it is created:
--   * Status starts as 'In Progress' (not 'Pending') — its SLA clock runs now.
--   * The task's own due date = now + the item's SLA (working days).
--   * The task's SLA is ADDED ON TOP of the parent ticket's SLA: the parent
--     WorkOrder.DUEBYTIME is pushed out by the task's item SLA (working days)
--     so the ticket deadline accounts for the delegated sub-work.
-- ============================================================================
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

IF OBJECT_ID('dbo.usp_FinanceTask_Create','P') IS NOT NULL DROP PROCEDURE dbo.usp_FinanceTask_Create;
GO
CREATE PROCEDURE [dbo].[usp_FinanceTask_Create]
    @ParentWorkOrderId BIGINT,
    @Title             NVARCHAR(500),
    @Description       NVARCHAR(MAX) = NULL,
    @CategoryId        BIGINT        = NULL,
    @SubCategoryId     BIGINT        = NULL,
    @ItemId            BIGINT        = NULL,
    @FinanceTaxonomyId BIGINT        = NULL,
    @AssignedToUserId  INT           = NULL,
    @CreatedByUserId   INT,
    @DueDate           DATETIME      = NULL,
    @NewTaskId         BIGINT        OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.WorkOrder WHERE WORKORDERID = @ParentWorkOrderId)
        THROW 50030, 'Parent ticket not found.', 1;

    DECLARE @SlaText NVARCHAR(50) = NULL, @SlaDays INT = 0, @SlaHours INT = 0;
    DECLARE @TaskSlaDays INT = 0;           -- working-days the task's SLA represents
    DECLARE @ComputedDue DATETIME = NULL, @Now DATETIME = GETDATE();

    IF @FinanceTaxonomyId IS NOT NULL
    BEGIN
        DECLARE @TaxDays INT = NULL;
        SELECT @TaxDays = SlaDays, @SlaText = SlaText FROM dbo.Finance_Taxonomy WHERE TaxonomyId = @FinanceTaxonomyId;
        SET @TaskSlaDays = ISNULL(@TaxDays, 0);
        IF @TaxDays IS NOT NULL AND @TaxDays > 0
            EXEC dbo.usp_Finance_PreviewDueDate @SlaDays=@TaxDays, @StartDate=@Now, @DueDate=@ComputedDue OUTPUT;

        IF @AssignedToUserId IS NULL
        BEGIN
            DECLARE @AutoUser BIGINT = NULL, @nm NVARCHAR(200);
            EXEC dbo.usp_Finance_Taxonomy_NextUser @TaxonomyId=@FinanceTaxonomyId, @UserId=@AutoUser OUTPUT, @AssigneeName=@nm OUTPUT;
            SET @AssignedToUserId = @AutoUser;
        END
    END
    ELSE IF @ItemId IS NOT NULL
    BEGIN
        SELECT TOP 1 @SlaDays = ISNULL(fs.ResolutionDays,0), @SlaHours = ISNULL(fs.ResolutionHours,0)
        FROM dbo.Finance_SLADefinition fs WHERE fs.ItemId = @ItemId AND fs.IsActive = 1;
        SET @TaskSlaDays = @SlaDays;
        IF @SlaDays > 0 OR @SlaHours > 0
        BEGIN
            SET @SlaText = CASE WHEN @SlaDays > 0 THEN CAST(@SlaDays AS NVARCHAR(10)) + N' Day' + CASE WHEN @SlaDays=1 THEN N'' ELSE N's' END
                                ELSE CAST(@SlaHours AS NVARCHAR(10)) + N' Hour' + CASE WHEN @SlaHours=1 THEN N'' ELSE N's' END END;
            DECLARE @WMpd INT = (SELECT TOP 1 DATEDIFF(MINUTE, ISNULL(StartTime,'09:00:00'), ISNULL(EndTime,'18:00:00')) FROM dbo.WorkingHours);
            IF @WMpd IS NULL OR @WMpd <= 0 SET @WMpd = 540;
            DECLARE @Mins INT = (@SlaDays*@WMpd)+(@SlaHours*60);
            IF @Mins > 0 EXEC dbo.usp_CalculateDueDate @StartDate=@Now, @SLAMinutes=@Mins, @DueDate=@ComputedDue OUTPUT;
        END
    END

    IF @AssignedToUserId IS NULL
        SET @AssignedToUserId = (SELECT TOP 1 UserId FROM dbo.Users WHERE FullName = N'Ahmad Basil Salah Babaa' AND IsActive = 1);
    IF @AssignedToUserId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.Users WHERE UserId = @AssignedToUserId AND IsActive = 1)
        THROW 50031, 'No active assignee available for this task.', 1;

    DECLARE @FinalDue DATETIME = ISNULL(@DueDate, @ComputedDue);
    DECLARE @AssigneeName NVARCHAR(200) = (SELECT FullName FROM dbo.Users WHERE UserId = @AssignedToUserId);

    -- Activated on create: status In Progress.
    INSERT INTO dbo.Finance_TicketTasks
        (ParentWorkOrderId, Title, Description, CategoryId, SubCategoryId, ItemId, FinanceTaxonomyId,
         AssignedToUserId, CreatedByUserId, Status, DueDate, SlaText)
    VALUES
        (@ParentWorkOrderId, @Title, @Description, @CategoryId, @SubCategoryId, @ItemId, @FinanceTaxonomyId,
         @AssignedToUserId, @CreatedByUserId, N'In Progress', @FinalDue, @SlaText);

    SET @NewTaskId = SCOPE_IDENTITY();

    -- Extend the parent ticket's due date by the task's SLA (added on top).
    IF @TaskSlaDays > 0
    BEGIN
        DECLARE @ParentDue DATETIME = (SELECT DUEBYTIME FROM dbo.WorkOrder WHERE WORKORDERID = @ParentWorkOrderId);
        DECLARE @StartFrom DATETIME = ISNULL(@ParentDue, @Now);
        DECLARE @NewParentDue DATETIME;
        EXEC dbo.usp_Finance_PreviewDueDate @SlaDays=@TaskSlaDays, @StartDate=@StartFrom, @DueDate=@NewParentDue OUTPUT;
        UPDATE dbo.WorkOrder SET DUEBYTIME = @NewParentDue WHERE WORKORDERID = @ParentWorkOrderId;
    END

    -- Audit: log the task on the parent ticket's history.
    INSERT INTO dbo.WO_update_history (WOID, Field_name, Field_desc, Old_value, New_nValue, Updated_by, Updated_on)
    VALUES (@ParentWorkOrderId, N'Task Added', N'Task delegated', NULL,
            LEFT(N'Task "' + @Title + N'" assigned to ' + ISNULL(@AssigneeName, N'?')
                 + ISNULL(N' (SLA ' + @SlaText + N')', N''), 300),
            CONVERT(VARCHAR(50), @CreatedByUserId), GETDATE());
END
GO
