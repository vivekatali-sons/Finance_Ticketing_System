-- Make Section mandatory on ticket creation. Section is a required taxonomy
-- field; a ticket must never be created with Section = N/A. The client already
-- enforces it and the API now validates it, but usp_WorkOrder_Create is the
-- authoritative gate (SP-only data-access rule) so the guard lives here too.
-- A null/invalid @SectionId raises an error and writes no row.
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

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

    -- ── Finance taxonomy path (new universal model) ──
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
        -- ── Legacy item-driven path (unchanged) ──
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
END
GO
