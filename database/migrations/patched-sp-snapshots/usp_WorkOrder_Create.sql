-- ============================================================================
-- 6. Wire the resolver into the 3 assignment paths (resolver first; NULL → the
--    existing round-robin, so AP/AR and any unmapped BU are byte-identical to
--    today). Reproduced faithfully from the current SP definitions.
-- ============================================================================

-- 6a. Ticket assignment ------------------------------------------------------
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

    IF @SectionId IS NULL OR @SectionId <= 0
    BEGIN
        RAISERROR('Section is required.', 16, 1);
        RETURN;
    END

    IF @PriorityId IS NULL SET @PriorityId = 3;

    DECLARE @SLAId BIGINT = NULL, @SLADays INT = 0, @SLAHours INT = 0;
    DECLARE @DueDate DATETIME = NULL, @Now DATETIME = GETDATE();

    IF @FinanceTaxonomyId IS NOT NULL
    BEGIN
        DECLARE @TaxSlaDays INT = NULL;
        SELECT @TaxSlaDays = SlaDays FROM dbo.Finance_Taxonomy WHERE TaxonomyId = @FinanceTaxonomyId;

        IF @TechnicianId IS NULL
        BEGIN
            DECLARE @nm NVARCHAR(200);
            -- BU-aware resolver first (BRS/FA per 23-June docs); NULL → round-robin.
            DECLARE @ruid BIGINT = NULL;
            EXEC dbo.usp_Finance_ResolveAssignee
                @TaxonomyId = @FinanceTaxonomyId, @BusinessUnitId = @BusinessUnitId,
                @UserId = @ruid OUTPUT, @Name = @nm OUTPUT;
            IF @ruid IS NOT NULL
                EXEC dbo.usp_Finance_EnsureTechnicianForUser @UserId = @ruid, @TechnicianId = @TechnicianId OUTPUT;
            IF @TechnicianId IS NULL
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

    IF @FinanceTaxonomyId IS NOT NULL
    BEGIN
        BEGIN TRY
            DECLARE @creatorUid INT = TRY_CONVERT(INT, @CreatedBy);
            IF @creatorUid IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.Users WHERE UserId=@creatorUid AND ISNULL(IsActive,1)=1)
                SELECT TOP 1 @creatorUid = UserId FROM dbo.Users WHERE UserId IN (72,74) AND ISNULL(IsActive,1)=1 ORDER BY UserId;

            IF @creatorUid IS NOT NULL
            BEGIN
                DECLARE @mand TABLE (rn INT IDENTITY(1,1), pid INT);
                INSERT INTO @mand(pid)
                    SELECT pt.PredefinedTaskId
                    FROM dbo.Finance_PredefinedTask pt
                    WHERE pt.TaxonomyId = @FinanceTaxonomyId AND pt.IsMandatory = 1 AND pt.IsActive = 1
                      AND NOT EXISTS (SELECT 1 FROM dbo.Finance_TicketTasks tt
                                      WHERE tt.ParentWorkOrderId = @NewWorkOrderId AND tt.Title = pt.TaskName)
                    ORDER BY pt.SeqNo;
                DECLARE @mi INT = 1, @mmax INT = (SELECT COUNT(*) FROM @mand), @mpid INT, @mNewTask BIGINT;
                WHILE @mi <= @mmax
                BEGIN
                    SELECT @mpid = pid FROM @mand WHERE rn = @mi;
                    EXEC dbo.usp_FinanceTask_SpawnPredefined
                        @PredefinedTaskId  = @mpid,
                        @ParentWorkOrderId = @NewWorkOrderId,
                        @CreatedByUserId   = @creatorUid,
                        @NewTaskId         = @mNewTask OUTPUT;
                    SET @mi = @mi + 1;
                END
            END
        END TRY
        BEGIN CATCH
        END CATCH
    END
END