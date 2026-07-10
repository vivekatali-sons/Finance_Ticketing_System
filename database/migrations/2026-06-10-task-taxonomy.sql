-- ============================================================================
-- 2026-06-10  ·  Tasks on the Finance universal taxonomy
-- ============================================================================
-- A ticket task inherits its parent's BU/Section/Category/Sub-Category and the
-- creator only picks an Item. The Item is a Finance_Taxonomy leaf, and the
-- task's SLA + due date derive from that leaf (not the parent ticket).
--
--   * Finance_TicketTasks gains FinanceTaxonomyId (the chosen item leaf).
--   * usp_FinanceTask_Create: when @FinanceTaxonomyId is set, pulls SlaDays /
--     SlaText from Finance_Taxonomy and computes the working-days due date via
--     usp_Finance_PreviewDueDate (same engine the ticket form uses). Legacy
--     @ItemId path kept as a fallback.
--   * usp_FinanceTask_GetById: resolves Category/Sub-Category/Item names from
--     Finance_Taxonomy when the task is taxonomy-based.
-- Idempotent: guarded column add, DROP/CREATE procs.
-- ============================================================================
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

IF NOT EXISTS (SELECT 1 FROM sys.columns WHERE object_id=OBJECT_ID('dbo.Finance_TicketTasks') AND name='FinanceTaxonomyId')
    ALTER TABLE dbo.Finance_TicketTasks ADD FinanceTaxonomyId BIGINT NULL;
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
    @AssignedToUserId  INT,
    @CreatedByUserId   INT,
    @DueDate           DATETIME      = NULL,
    @NewTaskId         BIGINT        OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.WorkOrder WHERE WORKORDERID = @ParentWorkOrderId)
        THROW 50030, 'Parent ticket not found.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.Users WHERE UserId = @AssignedToUserId AND IsActive = 1)
        THROW 50031, 'Assignee not found or inactive.', 1;

    DECLARE @SlaText     NVARCHAR(50) = NULL;
    DECLARE @SlaDays     INT          = 0;
    DECLARE @SlaHours    INT          = 0;
    DECLARE @ComputedDue DATETIME     = NULL;
    DECLARE @Now         DATETIME     = GETDATE();

    IF @FinanceTaxonomyId IS NOT NULL
    BEGIN
        -- Finance universal taxonomy leaf: SLA derives from the chosen item.
        DECLARE @TaxDays INT = NULL;
        SELECT @TaxDays = SlaDays, @SlaText = SlaText
        FROM dbo.Finance_Taxonomy WHERE TaxonomyId = @FinanceTaxonomyId;

        IF @TaxDays IS NOT NULL AND @TaxDays > 0
            EXEC dbo.usp_Finance_PreviewDueDate @SlaDays = @TaxDays, @StartDate = @Now, @DueDate = @ComputedDue OUTPUT;
    END
    ELSE IF @ItemId IS NOT NULL
    BEGIN
        -- Legacy item path (Finance_SLADefinition).
        SELECT TOP 1 @SlaDays = ISNULL(fs.ResolutionDays,0), @SlaHours = ISNULL(fs.ResolutionHours,0)
        FROM dbo.Finance_SLADefinition fs WHERE fs.ItemId = @ItemId AND fs.IsActive = 1;

        IF @SlaDays > 0 OR @SlaHours > 0
        BEGIN
            SET @SlaText = CASE
                WHEN @SlaDays > 0 AND @SlaHours > 0
                    THEN CAST(@SlaDays AS NVARCHAR(10)) + N' Day' + CASE WHEN @SlaDays=1 THEN N'' ELSE N's' END
                         + N' ' + CAST(@SlaHours AS NVARCHAR(10)) + N' Hour' + CASE WHEN @SlaHours=1 THEN N'' ELSE N's' END
                WHEN @SlaDays > 0 THEN CAST(@SlaDays AS NVARCHAR(10)) + N' Day' + CASE WHEN @SlaDays=1 THEN N'' ELSE N's' END
                ELSE CAST(@SlaHours AS NVARCHAR(10)) + N' Hour' + CASE WHEN @SlaHours=1 THEN N'' ELSE N's' END
            END;
            DECLARE @WH_Start TIME='09:00:00', @WH_End TIME='18:00:00';
            SELECT TOP 1 @WH_Start=ISNULL(StartTime,'09:00:00'), @WH_End=ISNULL(EndTime,'18:00:00') FROM dbo.WorkingHours;
            DECLARE @WorkMinsPerDay INT = DATEDIFF(MINUTE,@WH_Start,@WH_End);
            IF @WorkMinsPerDay <= 0 SET @WorkMinsPerDay = 540;
            DECLARE @TotalSlaMinutes INT = (@SlaDays*@WorkMinsPerDay)+(@SlaHours*60);
            IF @TotalSlaMinutes > 0
                EXEC dbo.usp_CalculateDueDate @StartDate=@Now, @SLAMinutes=@TotalSlaMinutes, @DueDate=@ComputedDue OUTPUT;
        END
    END

    DECLARE @FinalDueDate DATETIME = ISNULL(@DueDate, @ComputedDue);

    INSERT INTO dbo.Finance_TicketTasks
        (ParentWorkOrderId, Title, Description, CategoryId, SubCategoryId, ItemId, FinanceTaxonomyId,
         AssignedToUserId, CreatedByUserId, Status, DueDate, SlaText)
    VALUES
        (@ParentWorkOrderId, @Title, @Description, @CategoryId, @SubCategoryId, @ItemId, @FinanceTaxonomyId,
         @AssignedToUserId, @CreatedByUserId, N'Pending', @FinalDueDate, @SlaText);

    SET @NewTaskId = SCOPE_IDENTITY();
END
GO

IF OBJECT_ID('dbo.usp_FinanceTask_GetById','P') IS NOT NULL DROP PROCEDURE dbo.usp_FinanceTask_GetById;
GO
CREATE PROCEDURE [dbo].[usp_FinanceTask_GetById]
    @TaskId BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT TOP 1
        t.TaskId, t.ParentWorkOrderId, t.Title, t.Description,
        t.CategoryId,    COALESCE(c.CATEGORYNAME, ft.MainCatName) AS CategoryName,
        t.SubCategoryId, COALESCE(sc.NAME, ft.SubCatName)         AS SubCategoryName,
        t.ItemId,        COALESCE(i.NAME, ft.ItemName)            AS ItemName,
        t.FinanceTaxonomyId,
        t.AssignedToUserId, ua.FullName AS AssignedToName, ua.Email AS AssignedToEmail,
        t.CreatedByUserId,  uc.FullName AS CreatedByName,
        t.Status, t.DueDate, t.SlaText,
        t.CreatedDate, t.ModifiedDate, t.CompletedDate,
        CASE WHEN t.Status IN (N'Pending', N'In Progress')
              AND t.DueDate IS NOT NULL AND t.DueDate < GETDATE() THEN 1 ELSE 0 END AS IsOverdue,
        wo.TITLE AS ParentTicketTitle
    FROM dbo.Finance_TicketTasks t
    LEFT JOIN dbo.CategoryDefinition    c  ON t.CategoryId    = c.CATEGORYID
    LEFT JOIN dbo.SubCategoryDefinition sc ON t.SubCategoryId = sc.SUBCATEGORYID
    LEFT JOIN dbo.ItemDefinition        i  ON t.ItemId        = i.ITEMID
    LEFT JOIN dbo.Finance_Taxonomy      ft ON t.FinanceTaxonomyId = ft.TaxonomyId
    INNER JOIN dbo.Users                ua ON t.AssignedToUserId = ua.UserId
    INNER JOIN dbo.Users                uc ON t.CreatedByUserId  = uc.UserId
    LEFT JOIN dbo.WorkOrder             wo ON t.ParentWorkOrderId = wo.WORKORDERID
    WHERE t.TaskId = @TaskId;
END
GO
