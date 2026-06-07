-- ============================================================================
-- 2026-06-02  ·  Wire Finance taxonomy + Finance SLA into WorkOrder create
-- ============================================================================
-- Adds BusinessUnitId + ItemId columns to WorkOrder so tickets carry the
-- full Finance taxonomy, and rewrites usp_WorkOrder_Create so the SLA
-- lookup hits Finance_SLADefinition (keyed by ItemId) instead of the legacy
-- SLADefinition (keyed by Category). Effect: every Finance ticket gets a
-- correct DUEBYTIME based on the admin-configured item SLA.
-- ============================================================================

SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

-- ─── 1. WorkOrder columns ──────────────────────────────────────────────────
IF NOT EXISTS (
    SELECT 1 FROM sys.columns
    WHERE object_id = OBJECT_ID(N'dbo.WorkOrder') AND name = N'BusinessUnitId'
)
BEGIN
    ALTER TABLE dbo.WorkOrder ADD BusinessUnitId BIGINT NULL;
END
GO

IF NOT EXISTS (
    SELECT 1 FROM sys.columns
    WHERE object_id = OBJECT_ID(N'dbo.WorkOrder') AND name = N'ItemId'
)
BEGIN
    ALTER TABLE dbo.WorkOrder ADD ItemId BIGINT NULL;
END
GO


-- ─── 2. usp_WorkOrder_Create: Finance-SLA-aware ────────────────────────────
IF OBJECT_ID(N'dbo.usp_WorkOrder_Create', N'P') IS NOT NULL
    DROP PROCEDURE dbo.usp_WorkOrder_Create;
GO

CREATE PROCEDURE dbo.usp_WorkOrder_Create
    @Title           NVARCHAR(500),
    @Description     NVARCHAR(MAX) = NULL,
    @RequesterId     BIGINT,
    @PriorityId      BIGINT        = NULL,
    @BusinessUnitId  BIGINT        = NULL,
    @CategoryId      BIGINT,
    @SubCategoryId   BIGINT        = NULL,
    @ItemId          BIGINT        = NULL,
    @TechnicianId    BIGINT        = NULL,
    @SiteId          BIGINT        = NULL,
    @RequestTypeId   BIGINT        = NULL,
    @ModeId          BIGINT        = NULL,
    @CreatedBy       BIGINT        = NULL,
    @NewWorkOrderId  BIGINT        OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    -- Default priority to Normal (3) if not specified.
    IF @PriorityId IS NULL SET @PriorityId = 3;

    -- Status: Unassigned (301) if no technician, else In Progress (1).
    DECLARE @StatusId BIGINT = CASE WHEN @TechnicianId IS NULL THEN 301 ELSE 1 END;

    -- Finance-SLA lookup keyed by ItemId. The Item is the canonical leaf of
    -- the Finance taxonomy, so SLA is admin-configurable per Item only.
    -- We DON'T fall back to the legacy SLADefinition (contract data) — if
    -- there's no Finance SLA, due date stays null and the ticket lands
    -- without a clock until an admin sets one.
    DECLARE @SLAId BIGINT       = NULL;
    DECLARE @SLADays INT        = 0;
    DECLARE @SLAHours INT       = 0;
    DECLARE @DueDate DATETIME   = NULL;
    DECLARE @Now DATETIME       = GETDATE();

    IF @ItemId IS NOT NULL
    BEGIN
        SELECT TOP 1
            @SLAId    = fs.FinanceSLAId,
            @SLADays  = ISNULL(fs.ResolutionDays, 0),
            @SLAHours = ISNULL(fs.ResolutionHours, 0)
        FROM dbo.Finance_SLADefinition fs
        WHERE fs.ItemId = @ItemId
          AND fs.IsActive = 1;
    END

    IF @SLAId IS NOT NULL AND (@SLADays > 0 OR @SLAHours > 0)
    BEGIN
        DECLARE @WH_Start TIME = '09:00:00';
        DECLARE @WH_End   TIME = '18:00:00';

        SELECT TOP 1
            @WH_Start = ISNULL(StartTime, '09:00:00'),
            @WH_End   = ISNULL(EndTime,   '18:00:00')
        FROM dbo.WorkingHours;

        DECLARE @WorkMinsPerDay INT = DATEDIFF(MINUTE, @WH_Start, @WH_End);
        IF @WorkMinsPerDay <= 0 SET @WorkMinsPerDay = 540;

        DECLARE @TotalSLAMinutes INT = (@SLADays * @WorkMinsPerDay) + (@SLAHours * 60);
        IF @TotalSLAMinutes > 0
        BEGIN
            EXEC dbo.usp_CalculateDueDate
                @StartDate  = @Now,
                @SLAMinutes = @TotalSLAMinutes,
                @DueDate    = @DueDate OUTPUT;
        END
    END

    INSERT INTO dbo.WorkOrder (
        TITLE, DESCRIPTION, REQUESTERID, STATUSID, PRIORITYID,
        CATEGORYID, SUBCATEGORYID, BusinessUnitId, ItemId,
        TECHNICIANID, SITEID, REQUESTTYPEID, MODEID,
        SLAID, DUEBYTIME, CREATEDTIME, CREATEDBYID
    )
    VALUES (
        @Title, @Description, @RequesterId, @StatusId, @PriorityId,
        @CategoryId, @SubCategoryId, @BusinessUnitId, @ItemId,
        @TechnicianId, @SiteId, @RequestTypeId, @ModeId,
        @SLAId, @DueDate, GETDATE(), @CreatedBy
    );

    SET @NewWorkOrderId = SCOPE_IDENTITY();

    -- Round-robin tracker is keyed by Category; keep updating it when a
    -- technician is pre-assigned so legacy behaviour is preserved.
    IF @TechnicianId IS NOT NULL
    BEGIN
        IF EXISTS (SELECT 1 FROM dbo.CategoryAssignmentTracker WHERE CategoryId = @CategoryId)
        BEGIN
            UPDATE dbo.CategoryAssignmentTracker
            SET LastAssignedTechnicianId = @TechnicianId,
                LastAssignedDate         = GETDATE()
            WHERE CategoryId = @CategoryId;
        END
        ELSE
        BEGIN
            INSERT INTO dbo.CategoryAssignmentTracker (CategoryId, LastAssignedTechnicianId, LastAssignedDate)
            VALUES (@CategoryId, @TechnicianId, GETDATE());
        END
    END
END
GO


-- Smoke test: confirm the proc exists with the new signature.
SELECT name AS ProcedureName,
       create_date,
       modify_date
FROM sys.procedures
WHERE name = 'usp_WorkOrder_Create';
GO
