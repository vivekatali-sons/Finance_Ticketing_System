-- ============================================================================
-- 2026-06-02  ·  Finance auto-assignment matrix + load-balanced picker
-- ============================================================================
-- Adds the Item ↔ Technician eligibility table that Finance uses to route
-- new tickets. Multiple technicians can be eligible per Item; at create
-- time the SP picks the eligible technician with the *fewest open tickets*
-- (round-robin'ish without persisting cursor state). Ties break on
-- TechnicianId asc for deterministic behaviour.
-- ============================================================================

SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO


-- ─── 1. Finance_AutoAssignment table ───────────────────────────────────────
IF OBJECT_ID(N'dbo.Finance_AutoAssignment', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Finance_AutoAssignment (
        AssignmentId  BIGINT   IDENTITY(1,1) NOT NULL CONSTRAINT PK_Finance_AutoAssignment PRIMARY KEY,
        ItemId        BIGINT   NOT NULL,
        TechnicianId  BIGINT   NOT NULL,
        IsActive      BIT      NOT NULL CONSTRAINT DF_Finance_AutoAssign_IsActive DEFAULT (1),
        CreatedDate   DATETIME NOT NULL CONSTRAINT DF_Finance_AutoAssign_Created  DEFAULT (GETDATE()),
        CONSTRAINT FK_Finance_AutoAssign_Item       FOREIGN KEY (ItemId)       REFERENCES dbo.ItemDefinition (ITEMID),
        CONSTRAINT FK_Finance_AutoAssign_Technician FOREIGN KEY (TechnicianId) REFERENCES dbo.Technicians   (TECHNICIANID),
        CONSTRAINT UQ_Finance_AutoAssign UNIQUE (ItemId, TechnicianId)
    );

    CREATE INDEX IX_Finance_AutoAssign_Item       ON dbo.Finance_AutoAssignment (ItemId, IsActive);
    CREATE INDEX IX_Finance_AutoAssign_Technician ON dbo.Finance_AutoAssignment (TechnicianId, IsActive);
END
GO


-- ─── 2. usp_FinanceAssignment_List (full table for admin UI) ───────────────
IF OBJECT_ID(N'dbo.usp_FinanceAssignment_List', N'P') IS NOT NULL
    DROP PROCEDURE dbo.usp_FinanceAssignment_List;
GO

-- Returns one row per (Item × eligible Technician) so the admin UI can
-- render a flat table. ItemId is NOT distinct on the result — the UI
-- groups client-side. CategoryName/SubCategoryName included so the table
-- is self-explanatory.
CREATE PROCEDURE dbo.usp_FinanceAssignment_List
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        fa.AssignmentId,
        i.ITEMID                                AS ItemId,
        i.NAME                                  AS ItemName,
        sc.SUBCATEGORYID                        AS SubCategoryId,
        sc.NAME                                 AS SubCategoryName,
        c.CATEGORYID                            AS CategoryId,
        c.CATEGORYNAME                          AS CategoryName,
        fa.TechnicianId,
        t.TECHNICIAN_NAME                       AS TechnicianName,
        fa.IsActive,
        fa.CreatedDate
    FROM dbo.Finance_AutoAssignment fa
    INNER JOIN dbo.ItemDefinition        i  ON fa.ItemId       = i.ITEMID
    INNER JOIN dbo.SubCategoryDefinition sc ON i.SUBCATEGORYID = sc.SUBCATEGORYID
    INNER JOIN dbo.CategoryDefinition    c  ON sc.CATEGORYID   = c.CATEGORYID
    INNER JOIN dbo.Technicians           t  ON fa.TechnicianId = t.TECHNICIANID
    ORDER BY c.CATEGORYNAME, sc.NAME, i.NAME, t.TECHNICIAN_NAME;
END
GO


-- ─── 3. usp_FinanceAssignment_ListByItem (eligible techs for one item) ────
IF OBJECT_ID(N'dbo.usp_FinanceAssignment_ListByItem', N'P') IS NOT NULL
    DROP PROCEDURE dbo.usp_FinanceAssignment_ListByItem;
GO

CREATE PROCEDURE dbo.usp_FinanceAssignment_ListByItem
    @ItemId BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        fa.AssignmentId,
        fa.TechnicianId,
        t.TECHNICIAN_NAME AS TechnicianName,
        fa.IsActive,
        fa.CreatedDate
    FROM dbo.Finance_AutoAssignment fa
    INNER JOIN dbo.Technicians t ON fa.TechnicianId = t.TECHNICIANID
    WHERE fa.ItemId = @ItemId
    ORDER BY t.TECHNICIAN_NAME;
END
GO


-- ─── 4. usp_FinanceAssignment_Add ──────────────────────────────────────────
IF OBJECT_ID(N'dbo.usp_FinanceAssignment_Add', N'P') IS NOT NULL
    DROP PROCEDURE dbo.usp_FinanceAssignment_Add;
GO

-- Idempotent: re-adding the same (Item, Technician) just flips IsActive=1.
CREATE PROCEDURE dbo.usp_FinanceAssignment_Add
    @ItemId       BIGINT,
    @TechnicianId BIGINT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.ItemDefinition WHERE ITEMID = @ItemId)
        THROW 50020, 'Item not found.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.Technicians WHERE TECHNICIANID = @TechnicianId)
        THROW 50021, 'Technician not found.', 1;

    IF EXISTS (
        SELECT 1 FROM dbo.Finance_AutoAssignment
        WHERE ItemId = @ItemId AND TechnicianId = @TechnicianId
    )
    BEGIN
        UPDATE dbo.Finance_AutoAssignment
        SET IsActive = 1
        WHERE ItemId = @ItemId AND TechnicianId = @TechnicianId;
    END
    ELSE
    BEGIN
        INSERT INTO dbo.Finance_AutoAssignment (ItemId, TechnicianId, IsActive)
        VALUES (@ItemId, @TechnicianId, 1);
    END
END
GO


-- ─── 5. usp_FinanceAssignment_Remove ──────────────────────────────────────
IF OBJECT_ID(N'dbo.usp_FinanceAssignment_Remove', N'P') IS NOT NULL
    DROP PROCEDURE dbo.usp_FinanceAssignment_Remove;
GO

CREATE PROCEDURE dbo.usp_FinanceAssignment_Remove
    @AssignmentId BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM dbo.Finance_AutoAssignment WHERE AssignmentId = @AssignmentId)
        THROW 50022, 'Assignment rule not found.', 1;
    DELETE FROM dbo.Finance_AutoAssignment WHERE AssignmentId = @AssignmentId;
END
GO


-- ─── 6. usp_FinanceAssignment_PickForItem ──────────────────────────────────
-- Load-balanced pick. Counts each eligible technician's currently open
-- tickets (status NOT IN Completed/Resolved/Cancelled), returns the one
-- with the smallest workload. Tie-break on TechnicianId asc.
-- Returns NULL @TechnicianId when no eligible technicians exist — caller
-- falls back to Unassigned in that case.
IF OBJECT_ID(N'dbo.usp_FinanceAssignment_PickForItem', N'P') IS NOT NULL
    DROP PROCEDURE dbo.usp_FinanceAssignment_PickForItem;
GO

CREATE PROCEDURE dbo.usp_FinanceAssignment_PickForItem
    @ItemId       BIGINT,
    @TechnicianId BIGINT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET @TechnicianId = NULL;

    -- Closed/terminal statuses — these tickets DON'T count toward workload.
    -- Completed (3), Resolved (4), Cancelled (602).
    SELECT TOP 1 @TechnicianId = fa.TechnicianId
    FROM dbo.Finance_AutoAssignment fa
    LEFT JOIN dbo.WorkOrder wo
        ON wo.TECHNICIANID = fa.TechnicianId
        AND wo.STATUSID NOT IN (3, 4, 602)
    WHERE fa.ItemId  = @ItemId
      AND fa.IsActive = 1
    GROUP BY fa.TechnicianId
    ORDER BY COUNT(wo.WORKORDERID) ASC,
             fa.TechnicianId        ASC;
END
GO


-- ─── 7. Rewrite usp_WorkOrder_Create to use the picker ────────────────────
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

    IF @PriorityId IS NULL SET @PriorityId = 3;

    -- If no technician was explicitly passed in, run the Finance auto-assigner.
    -- The picker returns NULL if no eligible techs exist for the Item — the
    -- ticket then lands Unassigned, the existing fallback path.
    IF @TechnicianId IS NULL AND @ItemId IS NOT NULL
    BEGIN
        EXEC dbo.usp_FinanceAssignment_PickForItem
            @ItemId       = @ItemId,
            @TechnicianId = @TechnicianId OUTPUT;
    END

    -- Status: Unassigned (301) when no tech, In Progress (1) when assigned.
    DECLARE @StatusId BIGINT = CASE WHEN @TechnicianId IS NULL THEN 301 ELSE 1 END;

    -- SLA: Finance_SLADefinition is the source of truth. Keyed by Item.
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
        WHERE fs.ItemId   = @ItemId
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

    IF @TechnicianId IS NOT NULL
    BEGIN
        IF EXISTS (SELECT 1 FROM dbo.CategoryAssignmentTracker WHERE CategoryId = @CategoryId)
            UPDATE dbo.CategoryAssignmentTracker
            SET LastAssignedTechnicianId = @TechnicianId, LastAssignedDate = GETDATE()
            WHERE CategoryId = @CategoryId;
        ELSE
            INSERT INTO dbo.CategoryAssignmentTracker (CategoryId, LastAssignedTechnicianId, LastAssignedDate)
            VALUES (@CategoryId, @TechnicianId, GETDATE());
    END
END
GO


-- ─── 8. Smoke check ────────────────────────────────────────────────────────
SELECT COUNT(*) AS AutoAssignmentCount FROM dbo.Finance_AutoAssignment;
SELECT name FROM sys.procedures WHERE name LIKE 'usp_FinanceAssignment%' ORDER BY name;
GO
