-- ============================================================================
-- 2026-06-02  ·  Finance-specific SLA + Category Config schema
-- ============================================================================
-- Carves a clean Finance-only schema so the legacy contract data
-- (SLADefinition + its 38 5d entries) stays untouched and is no longer
-- surfaced in this app's SLA Management page.
--
-- New tables:
--   1. Finance_SLADefinition   — one row per Finance Item; this is the
--      source of truth the create-ticket form reads SLA from.
--   2. Finance_CategoryConfig  — per-category metadata for the Finance
--      flow (currently: AttachmentsRequired flag). Lives in its own table
--      so the shared CategoryDefinition stays a pure name/description
--      lookup for both legal + finance categories.
--
-- Migration behaviour:
--   * Finance_SLADefinition is seeded from the SLA fields currently
--     denormalised on ItemDefinition (SlaText / ResolutionDays /
--     ResolutionHours). Those columns become unused after this — left
--     in place to avoid risk; can be dropped in a follow-up.
--   * Finance_CategoryConfig is seeded from CategoryDefinition.AttachmentsRequired
--     for Finance categories (CATEGORYID >= 1000). The column on
--     CategoryDefinition becomes unused — left in place for the same reason.
--
-- Idempotent: re-running is safe. NOT EXISTS guards on every insert.
-- ============================================================================

SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO


-- ─── 1. Finance_SLADefinition ──────────────────────────────────────────────
IF OBJECT_ID(N'dbo.Finance_SLADefinition', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Finance_SLADefinition (
        FinanceSLAId    BIGINT        NOT NULL CONSTRAINT PK_Finance_SLADefinition PRIMARY KEY,
        ItemId          BIGINT        NOT NULL,
        SLAName         NVARCHAR(200) NOT NULL,
        ResolutionDays  INT           NOT NULL CONSTRAINT DF_Finance_SLA_ResDays  DEFAULT (0),
        ResolutionHours INT           NOT NULL CONSTRAINT DF_Finance_SLA_ResHours DEFAULT (0),
        IsActive        BIT           NOT NULL CONSTRAINT DF_Finance_SLA_IsActive DEFAULT (1),
        CreatedDate     DATETIME      NOT NULL CONSTRAINT DF_Finance_SLA_Created  DEFAULT (GETDATE()),
        ModifiedDate    DATETIME      NULL,
        CONSTRAINT FK_Finance_SLA_Item FOREIGN KEY (ItemId)
            REFERENCES dbo.ItemDefinition (ITEMID),
        CONSTRAINT UQ_Finance_SLA_Item UNIQUE (ItemId)
    );

    CREATE INDEX IX_Finance_SLA_IsActive ON dbo.Finance_SLADefinition (IsActive);
END
GO


-- ─── 2. Finance_CategoryConfig ─────────────────────────────────────────────
IF OBJECT_ID(N'dbo.Finance_CategoryConfig', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Finance_CategoryConfig (
        CategoryId           BIGINT   NOT NULL CONSTRAINT PK_Finance_CategoryConfig PRIMARY KEY,
        AttachmentsRequired  BIT      NOT NULL CONSTRAINT DF_Finance_Cat_AttRequired DEFAULT (0),
        ModifiedDate         DATETIME NULL,
        CONSTRAINT FK_Finance_Cat_Category FOREIGN KEY (CategoryId)
            REFERENCES dbo.CategoryDefinition (CATEGORYID)
    );
END
GO


-- ─── 3. Seed Finance_SLADefinition from ItemDefinition ─────────────────────
-- SLAId uses the same 100xxx numbering as the Item it covers, so admins can
-- read the SLA rule's ID and immediately know which Item it belongs to.
INSERT INTO dbo.Finance_SLADefinition
    (FinanceSLAId, ItemId, SLAName, ResolutionDays, ResolutionHours, IsActive)
SELECT
    i.ITEMID                                       AS FinanceSLAId,
    i.ITEMID                                       AS ItemId,
    CONCAT(c.CATEGORYNAME, ' / ', sc.NAME, ' / ', i.NAME) AS SLAName,
    ISNULL(i.ResolutionDays, 0)                    AS ResolutionDays,
    ISNULL(i.ResolutionHours, 0)                   AS ResolutionHours,
    1                                              AS IsActive
FROM dbo.ItemDefinition i
INNER JOIN dbo.SubCategoryDefinition sc ON i.SUBCATEGORYID = sc.SUBCATEGORYID
INNER JOIN dbo.CategoryDefinition    c  ON sc.CATEGORYID    = c.CATEGORYID
WHERE i.ITEMID >= 100000
  AND NOT EXISTS (SELECT 1 FROM dbo.Finance_SLADefinition fs WHERE fs.ItemId = i.ITEMID);
GO


-- ─── 4. Seed Finance_CategoryConfig from CategoryDefinition ───────────────
INSERT INTO dbo.Finance_CategoryConfig (CategoryId, AttachmentsRequired)
SELECT c.CATEGORYID, ISNULL(c.AttachmentsRequired, 0)
FROM dbo.CategoryDefinition c
WHERE c.CATEGORYID >= 1000
  AND NOT EXISTS (SELECT 1 FROM dbo.Finance_CategoryConfig fc WHERE fc.CategoryId = c.CATEGORYID);
GO


-- ─── 5. SPs: Finance SLA CRUD ──────────────────────────────────────────────

IF OBJECT_ID(N'dbo.usp_FinanceSLA_List', N'P') IS NOT NULL
    DROP PROCEDURE dbo.usp_FinanceSLA_List;
GO

CREATE PROCEDURE dbo.usp_FinanceSLA_List
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        fs.FinanceSLAId   AS SLAId,
        fs.SLAName        AS SLAName,
        c.CATEGORYID      AS CategoryId,
        c.CATEGORYNAME    AS CategoryName,
        sc.SUBCATEGORYID  AS SubCategoryId,
        sc.NAME           AS SubCategoryName,
        i.ITEMID          AS ItemId,
        i.NAME            AS ItemName,
        fs.ResolutionDays,
        fs.ResolutionHours,
        fs.IsActive,
        fs.CreatedDate,
        fs.ModifiedDate
    FROM dbo.Finance_SLADefinition fs
    INNER JOIN dbo.ItemDefinition         i  ON fs.ItemId        = i.ITEMID
    INNER JOIN dbo.SubCategoryDefinition  sc ON i.SUBCATEGORYID   = sc.SUBCATEGORYID
    INNER JOIN dbo.CategoryDefinition     c  ON sc.CATEGORYID     = c.CATEGORYID
    ORDER BY c.CATEGORYNAME, sc.NAME, i.NAME;
END
GO

IF OBJECT_ID(N'dbo.usp_FinanceSLA_GetById', N'P') IS NOT NULL
    DROP PROCEDURE dbo.usp_FinanceSLA_GetById;
GO

CREATE PROCEDURE dbo.usp_FinanceSLA_GetById
    @SLAId BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT TOP 1
        fs.FinanceSLAId   AS SLAId,
        fs.SLAName        AS SLAName,
        c.CATEGORYID      AS CategoryId,
        c.CATEGORYNAME    AS CategoryName,
        sc.SUBCATEGORYID  AS SubCategoryId,
        sc.NAME           AS SubCategoryName,
        i.ITEMID          AS ItemId,
        i.NAME            AS ItemName,
        fs.ResolutionDays,
        fs.ResolutionHours,
        fs.IsActive,
        fs.CreatedDate,
        fs.ModifiedDate
    FROM dbo.Finance_SLADefinition fs
    INNER JOIN dbo.ItemDefinition         i  ON fs.ItemId        = i.ITEMID
    INNER JOIN dbo.SubCategoryDefinition  sc ON i.SUBCATEGORYID   = sc.SUBCATEGORYID
    INNER JOIN dbo.CategoryDefinition     c  ON sc.CATEGORYID     = c.CATEGORYID
    WHERE fs.FinanceSLAId = @SLAId;
END
GO

IF OBJECT_ID(N'dbo.usp_FinanceSLA_GetByItem', N'P') IS NOT NULL
    DROP PROCEDURE dbo.usp_FinanceSLA_GetByItem;
GO

CREATE PROCEDURE dbo.usp_FinanceSLA_GetByItem
    @ItemId BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT TOP 1
        fs.FinanceSLAId   AS SLAId,
        fs.SLAName        AS SLAName,
        c.CATEGORYID      AS CategoryId,
        c.CATEGORYNAME    AS CategoryName,
        sc.SUBCATEGORYID  AS SubCategoryId,
        sc.NAME           AS SubCategoryName,
        i.ITEMID          AS ItemId,
        i.NAME            AS ItemName,
        fs.ResolutionDays,
        fs.ResolutionHours,
        fs.IsActive
    FROM dbo.Finance_SLADefinition fs
    INNER JOIN dbo.ItemDefinition         i  ON fs.ItemId        = i.ITEMID
    INNER JOIN dbo.SubCategoryDefinition  sc ON i.SUBCATEGORYID   = sc.SUBCATEGORYID
    INNER JOIN dbo.CategoryDefinition     c  ON sc.CATEGORYID     = c.CATEGORYID
    WHERE fs.ItemId = @ItemId
      AND fs.IsActive = 1;
END
GO

IF OBJECT_ID(N'dbo.usp_FinanceSLA_Create', N'P') IS NOT NULL
    DROP PROCEDURE dbo.usp_FinanceSLA_Create;
GO

CREATE PROCEDURE dbo.usp_FinanceSLA_Create
    @ItemId          BIGINT,
    @SLAName         NVARCHAR(200),
    @ResolutionDays  INT = 0,
    @ResolutionHours INT = 0,
    @IsActive        BIT = 1
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.ItemDefinition WHERE ITEMID = @ItemId)
        THROW 50010, 'Item not found.', 1;

    IF EXISTS (SELECT 1 FROM dbo.Finance_SLADefinition WHERE ItemId = @ItemId)
        THROW 50011, 'An SLA already exists for this item. Edit the existing one instead.', 1;

    DECLARE @NewId BIGINT =
        ISNULL((SELECT MAX(FinanceSLAId) FROM dbo.Finance_SLADefinition), 0) + 1;

    INSERT INTO dbo.Finance_SLADefinition
        (FinanceSLAId, ItemId, SLAName, ResolutionDays, ResolutionHours, IsActive)
    VALUES
        (@NewId, @ItemId, @SLAName, ISNULL(@ResolutionDays, 0), ISNULL(@ResolutionHours, 0), ISNULL(@IsActive, 1));

    EXEC dbo.usp_FinanceSLA_GetById @SLAId = @NewId;
END
GO

IF OBJECT_ID(N'dbo.usp_FinanceSLA_Update', N'P') IS NOT NULL
    DROP PROCEDURE dbo.usp_FinanceSLA_Update;
GO

CREATE PROCEDURE dbo.usp_FinanceSLA_Update
    @SLAId           BIGINT,
    @SLAName         NVARCHAR(200) = NULL,
    @ResolutionDays  INT           = NULL,
    @ResolutionHours INT           = NULL,
    @IsActive        BIT           = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Finance_SLADefinition WHERE FinanceSLAId = @SLAId)
        THROW 50012, 'SLA not found.', 1;

    UPDATE dbo.Finance_SLADefinition
    SET SLAName         = COALESCE(@SLAName, SLAName),
        ResolutionDays  = COALESCE(@ResolutionDays, ResolutionDays),
        ResolutionHours = COALESCE(@ResolutionHours, ResolutionHours),
        IsActive        = COALESCE(@IsActive, IsActive),
        ModifiedDate    = GETDATE()
    WHERE FinanceSLAId = @SLAId;

    EXEC dbo.usp_FinanceSLA_GetById @SLAId = @SLAId;
END
GO

IF OBJECT_ID(N'dbo.usp_FinanceSLA_Delete', N'P') IS NOT NULL
    DROP PROCEDURE dbo.usp_FinanceSLA_Delete;
GO

CREATE PROCEDURE dbo.usp_FinanceSLA_Delete
    @SLAId BIGINT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Finance_SLADefinition WHERE FinanceSLAId = @SLAId)
        THROW 50012, 'SLA not found.', 1;

    DELETE FROM dbo.Finance_SLADefinition WHERE FinanceSLAId = @SLAId;
END
GO


-- ─── 6. SPs: Finance Category Config ───────────────────────────────────────

IF OBJECT_ID(N'dbo.usp_FinanceCategoryConfig_List', N'P') IS NOT NULL
    DROP PROCEDURE dbo.usp_FinanceCategoryConfig_List;
GO

-- Lists every Finance category (CategoryDefinition row with CATEGORYID >= 1000)
-- together with its AttachmentsRequired flag from Finance_CategoryConfig.
-- LEFT JOIN so categories without a config row come through with the flag
-- defaulted to 0, instead of silently being dropped.
CREATE PROCEDURE dbo.usp_FinanceCategoryConfig_List
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        c.CATEGORYID                                AS CategoryId,
        c.CATEGORYNAME                              AS CategoryName,
        c.CATEGORYDESCRIPTION                       AS Description,
        ISNULL(fc.AttachmentsRequired, 0)           AS AttachmentsRequired,
        fc.ModifiedDate
    FROM dbo.CategoryDefinition c
    LEFT JOIN dbo.Finance_CategoryConfig fc ON c.CATEGORYID = fc.CategoryId
    WHERE c.CATEGORYID >= 1000
      AND (c.ISDELETED = 0 OR c.ISDELETED IS NULL)
    ORDER BY c.CATEGORYNAME;
END
GO

IF OBJECT_ID(N'dbo.usp_FinanceCategoryConfig_SetAttachmentsRequired', N'P') IS NOT NULL
    DROP PROCEDURE dbo.usp_FinanceCategoryConfig_SetAttachmentsRequired;
GO

-- Upsert by CategoryId — admins toggling the flag for a category that
-- doesn't yet have a config row simply creates one.
CREATE PROCEDURE dbo.usp_FinanceCategoryConfig_SetAttachmentsRequired
    @CategoryId           BIGINT,
    @AttachmentsRequired  BIT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.CategoryDefinition WHERE CATEGORYID = @CategoryId)
        THROW 50013, 'Category not found.', 1;

    IF EXISTS (SELECT 1 FROM dbo.Finance_CategoryConfig WHERE CategoryId = @CategoryId)
    BEGIN
        UPDATE dbo.Finance_CategoryConfig
        SET AttachmentsRequired = @AttachmentsRequired,
            ModifiedDate        = GETDATE()
        WHERE CategoryId = @CategoryId;
    END
    ELSE
    BEGIN
        INSERT INTO dbo.Finance_CategoryConfig (CategoryId, AttachmentsRequired, ModifiedDate)
        VALUES (@CategoryId, @AttachmentsRequired, GETDATE());
    END
END
GO


-- ─── 7. Refresh usp_Category_List to read AttachmentsRequired from the new
--      Finance_CategoryConfig table (LEFT JOIN — non-Finance categories
--      stay NULL on this field, so the existing legal categories see no
--      behaviour change).
IF OBJECT_ID(N'dbo.usp_Category_List', N'P') IS NOT NULL
    DROP PROCEDURE dbo.usp_Category_List;
GO

CREATE PROCEDURE dbo.usp_Category_List
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        c.CATEGORYID                       AS CategoryId,
        c.CATEGORYNAME                     AS CategoryName,
        c.CATEGORYDESCRIPTION              AS Description,
        1                                  AS IsActive,
        fc.AttachmentsRequired             AS AttachmentsRequired
    FROM dbo.CategoryDefinition c
    LEFT JOIN dbo.Finance_CategoryConfig fc ON c.CATEGORYID = fc.CategoryId
    WHERE c.ISDELETED = 0 OR c.ISDELETED IS NULL
    ORDER BY c.CATEGORYNAME;
END
GO


-- ─── 8. Sanity checks ──────────────────────────────────────────────────────
SELECT COUNT(*) AS FinanceSLACount        FROM dbo.Finance_SLADefinition;
SELECT COUNT(*) AS FinanceCategoryConfigs FROM dbo.Finance_CategoryConfig;
EXEC dbo.usp_FinanceSLA_List;
EXEC dbo.usp_FinanceCategoryConfig_List;
EXEC dbo.usp_FinanceSLA_GetByItem @ItemId = 100111;  -- PO Based
GO
