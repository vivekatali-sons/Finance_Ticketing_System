-- ============================================================================
-- 2026-06-10  ·  Finance universal taxonomy + Section + round-robin assignment
-- ============================================================================
-- Ingests the latest Finance taxonomy (AP/AR/BRS/FA) from the 5th-June docs
-- into ONE universal table that drives the New Ticket cascade, the SLA due-date
-- preview, round-robin auto-assignment, and TTR reporting.
--
--   Finance_Section           AP | AR | BRS | FA
--   Finance_Taxonomy          one row per BU x Section x MainCat x SubCat x Item
--                             (BusinessUnitId NULL = applies to every BU in the section)
--   Finance_TaxonomyAssignee  ordered assignee pool per taxonomy row
--   Finance_TaxonomyAssignTracker  round-robin pointer per taxonomy row
--
-- WorkOrder gains SectionId + FinanceTaxonomyId so tickets record the team and
-- the exact taxonomy leaf (for TTR / per-team reporting).
--
-- Idempotent: guarded column adds, DROP/CREATE procs. Seed lives in the
-- companion file 2026-06-10-finance-universal-taxonomy-seed.sql.
-- ============================================================================
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

-- ─── Tables ────────────────────────────────────────────────────────────────
IF OBJECT_ID(N'dbo.Finance_Section', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Finance_Section (
        SectionId    INT           NOT NULL CONSTRAINT PK_Finance_Section PRIMARY KEY,
        Code         NVARCHAR(10)  NOT NULL,
        Name         NVARCHAR(100) NOT NULL,
        DisplayOrder INT           NOT NULL CONSTRAINT DF_Finance_Section_Ord DEFAULT (0),
        IsActive     BIT           NOT NULL CONSTRAINT DF_Finance_Section_Active DEFAULT (1)
    );
END
GO

IF OBJECT_ID(N'dbo.Finance_Taxonomy', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Finance_Taxonomy (
        TaxonomyId          BIGINT        NOT NULL CONSTRAINT PK_Finance_Taxonomy PRIMARY KEY,
        BusinessUnitId      BIGINT        NULL,   -- NULL = applies to all BUs in the section
        SectionId           INT           NOT NULL,
        MainCatCode         NVARCHAR(20)  NULL,
        MainCatName         NVARCHAR(200) NOT NULL,
        SubCatCode          NVARCHAR(20)  NULL,
        SubCatName          NVARCHAR(200) NOT NULL,
        ItemName            NVARCHAR(200) NOT NULL,
        SlaText             NVARCHAR(50)  NULL,
        SlaDays             INT           NULL,
        Priority            NVARCHAR(20)  NULL,
        AttachmentsRequired BIT           NOT NULL CONSTRAINT DF_Finance_Tax_Att DEFAULT (0),
        AttachmentsHint     NVARCHAR(500) NULL,
        IsActive            BIT           NOT NULL CONSTRAINT DF_Finance_Tax_Active DEFAULT (1),
        CONSTRAINT FK_Finance_Tax_Section FOREIGN KEY (SectionId) REFERENCES dbo.Finance_Section (SectionId)
    );
    CREATE INDEX IX_Finance_Tax_Lookup ON dbo.Finance_Taxonomy (SectionId, BusinessUnitId, IsActive);
END
GO

IF OBJECT_ID(N'dbo.Finance_TaxonomyAssignee', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Finance_TaxonomyAssignee (
        AssigneeId   BIGINT        IDENTITY(1,1) NOT NULL CONSTRAINT PK_Finance_TaxAssignee PRIMARY KEY,
        TaxonomyId   BIGINT        NOT NULL,
        AssigneeName NVARCHAR(200) NOT NULL,
        SeqNo        INT           NOT NULL,
        TechnicianId BIGINT        NULL,   -- resolved Users.UserId when the name matches
        IsActive     BIT           NOT NULL CONSTRAINT DF_Finance_TaxAssignee_Active DEFAULT (1),
        CONSTRAINT FK_Finance_TaxAssignee_Tax FOREIGN KEY (TaxonomyId) REFERENCES dbo.Finance_Taxonomy (TaxonomyId)
    );
    CREATE INDEX IX_Finance_TaxAssignee_Tax ON dbo.Finance_TaxonomyAssignee (TaxonomyId, SeqNo);
END
GO

IF OBJECT_ID(N'dbo.Finance_TaxonomyAssignTracker', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Finance_TaxonomyAssignTracker (
        TaxonomyId BIGINT NOT NULL CONSTRAINT PK_Finance_TaxAssignTracker PRIMARY KEY,
        LastSeqNo  INT    NOT NULL CONSTRAINT DF_Finance_TaxTracker_Last DEFAULT (0)
    );
END
GO

-- ─── WorkOrder: Section + Taxonomy reference ───────────────────────────────
IF NOT EXISTS (SELECT 1 FROM sys.columns WHERE object_id=OBJECT_ID(N'dbo.WorkOrder') AND name=N'SectionId')
    ALTER TABLE dbo.WorkOrder ADD SectionId INT NULL;
GO
IF NOT EXISTS (SELECT 1 FROM sys.columns WHERE object_id=OBJECT_ID(N'dbo.WorkOrder') AND name=N'FinanceTaxonomyId')
    ALTER TABLE dbo.WorkOrder ADD FinanceTaxonomyId BIGINT NULL;
GO

-- ─── Cascade lookups (BU + Section aware; NULL BusinessUnitId = all BUs) ─────
IF OBJECT_ID(N'dbo.usp_Finance_Section_List', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_Finance_Section_List;
GO
CREATE PROCEDURE dbo.usp_Finance_Section_List
AS
BEGIN
    SET NOCOUNT ON;
    SELECT SectionId, Code, Name FROM dbo.Finance_Section WHERE IsActive = 1 ORDER BY DisplayOrder, Name;
END
GO

IF OBJECT_ID(N'dbo.usp_Finance_Taxonomy_MainCategories', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_Finance_Taxonomy_MainCategories;
GO
CREATE PROCEDURE dbo.usp_Finance_Taxonomy_MainCategories
    @BusinessUnitId BIGINT, @SectionId INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT MainCatName, MIN(ISNULL(MainCatCode,'')) AS MainCatCode
    FROM dbo.Finance_Taxonomy
    WHERE SectionId = @SectionId AND IsActive = 1
      AND (BusinessUnitId = @BusinessUnitId OR BusinessUnitId IS NULL)
    GROUP BY MainCatName
    ORDER BY MainCatCode, MainCatName;
END
GO

IF OBJECT_ID(N'dbo.usp_Finance_Taxonomy_SubCategories', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_Finance_Taxonomy_SubCategories;
GO
CREATE PROCEDURE dbo.usp_Finance_Taxonomy_SubCategories
    @BusinessUnitId BIGINT, @SectionId INT, @MainCatName NVARCHAR(200)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT SubCatName, MIN(ISNULL(SubCatCode,'')) AS SubCatCode
    FROM dbo.Finance_Taxonomy
    WHERE SectionId = @SectionId AND IsActive = 1 AND MainCatName = @MainCatName
      AND (BusinessUnitId = @BusinessUnitId OR BusinessUnitId IS NULL)
    GROUP BY SubCatName
    ORDER BY SubCatCode, SubCatName;
END
GO

IF OBJECT_ID(N'dbo.usp_Finance_Taxonomy_Items', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_Finance_Taxonomy_Items;
GO
CREATE PROCEDURE dbo.usp_Finance_Taxonomy_Items
    @BusinessUnitId BIGINT, @SectionId INT, @MainCatName NVARCHAR(200), @SubCatName NVARCHAR(200)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT TaxonomyId, ItemName, SlaText, SlaDays, Priority, AttachmentsRequired, AttachmentsHint
    FROM dbo.Finance_Taxonomy
    WHERE SectionId = @SectionId AND IsActive = 1
      AND MainCatName = @MainCatName AND SubCatName = @SubCatName
      AND (BusinessUnitId = @BusinessUnitId OR BusinessUnitId IS NULL)
    ORDER BY ItemName;
END
GO

IF OBJECT_ID(N'dbo.usp_Finance_Taxonomy_GetById', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_Finance_Taxonomy_GetById;
GO
CREATE PROCEDURE dbo.usp_Finance_Taxonomy_GetById
    @TaxonomyId BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT TaxonomyId, BusinessUnitId, SectionId, MainCatName, SubCatName, ItemName,
           SlaText, SlaDays, Priority, AttachmentsRequired, AttachmentsHint
    FROM dbo.Finance_Taxonomy WHERE TaxonomyId = @TaxonomyId;
END
GO

-- ─── Working-days due-date (UAE weekend Fri/Sat; no TimeAttendance dependency) ─
IF OBJECT_ID(N'dbo.usp_Finance_PreviewDueDate', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_Finance_PreviewDueDate;
GO
CREATE PROCEDURE dbo.usp_Finance_PreviewDueDate
    @SlaDays INT, @StartDate DATETIME = NULL, @DueDate DATETIME OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    IF @StartDate IS NULL SET @StartDate = GETDATE();
    SET @DueDate = @StartDate;
    IF @SlaDays IS NULL OR @SlaDays <= 0 RETURN;
    DECLARE @added INT = 0;
    WHILE @added < @SlaDays
    BEGIN
        SET @DueDate = DATEADD(DAY, 1, @DueDate);
        IF DATENAME(WEEKDAY, @DueDate) NOT IN ('Friday','Saturday') SET @added = @added + 1;
    END
END
GO

-- ─── Round-robin next assignee for a taxonomy leaf ─────────────────────────
-- Advances the per-taxonomy pointer across the ordered assignee pool so ticket
-- 1 -> A, ticket 2 -> B, ticket 3 -> C, then wraps. Returns the resolved
-- Users.UserId when the assignee name matches an active user (else NULL).
IF OBJECT_ID(N'dbo.usp_Finance_Taxonomy_NextTechnician', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_Finance_Taxonomy_NextTechnician;
GO
CREATE PROCEDURE dbo.usp_Finance_Taxonomy_NextTechnician
    @TaxonomyId BIGINT, @TechnicianId BIGINT OUTPUT, @AssigneeName NVARCHAR(200) = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET @TechnicianId = NULL; SET @AssigneeName = NULL;

    DECLARE @cnt INT = (SELECT COUNT(*) FROM dbo.Finance_TaxonomyAssignee WHERE TaxonomyId=@TaxonomyId AND IsActive=1);
    IF @cnt = 0 RETURN;

    DECLARE @last INT = ISNULL((SELECT LastSeqNo FROM dbo.Finance_TaxonomyAssignTracker WHERE TaxonomyId=@TaxonomyId), 0);

    -- next assignee with SeqNo > @last, else wrap to the first
    SELECT TOP 1 @AssigneeName = AssigneeName, @TechnicianId = TechnicianId, @last = SeqNo
    FROM dbo.Finance_TaxonomyAssignee
    WHERE TaxonomyId=@TaxonomyId AND IsActive=1 AND SeqNo > @last
    ORDER BY SeqNo;

    IF @AssigneeName IS NULL
        SELECT TOP 1 @AssigneeName = AssigneeName, @TechnicianId = TechnicianId, @last = SeqNo
        FROM dbo.Finance_TaxonomyAssignee
        WHERE TaxonomyId=@TaxonomyId AND IsActive=1
        ORDER BY SeqNo;

    IF EXISTS (SELECT 1 FROM dbo.Finance_TaxonomyAssignTracker WHERE TaxonomyId=@TaxonomyId)
        UPDATE dbo.Finance_TaxonomyAssignTracker SET LastSeqNo=@last WHERE TaxonomyId=@TaxonomyId;
    ELSE
        INSERT INTO dbo.Finance_TaxonomyAssignTracker (TaxonomyId, LastSeqNo) VALUES (@TaxonomyId, @last);
END
GO

-- ─── Extend usp_WorkOrder_Create: Section + taxonomy-driven SLA + round-robin ─
IF OBJECT_ID(N'dbo.usp_WorkOrder_Create', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_WorkOrder_Create;
GO
CREATE PROCEDURE [dbo].[usp_WorkOrder_Create]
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
