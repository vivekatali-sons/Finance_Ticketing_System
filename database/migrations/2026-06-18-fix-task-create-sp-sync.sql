-- ============================================================================
-- The deployed usp_FinanceTask_Create on this DB was STALE: it lacked the
-- @RequiresApproval parameter the backend passes (-> "too many arguments" ->
-- 500 on every Create Task) and the round-robin auto-assign (it hard-required an
-- assignee). Restore the current/intended version (from 2026-06-10-task-approval)
-- which adds @RequiresApproval + taxonomy auto-assign while keeping the taxonomy/
-- working-hours SLA calc, parent due-date cascade and history note.
-- Depends on usp_Finance_Taxonomy_NextUser (taxonomy round-robin).
-- ============================================================================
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
