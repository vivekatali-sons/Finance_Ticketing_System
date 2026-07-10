-- 2026-06-26  Unify the SLA Configuration page onto the SINGLE source of truth.
-- Problem: the SLA page read/wrote dbo.Finance_SLADefinition (Item-keyed), but
-- usp_WorkOrder_Create/TriageAssign read dbo.Finance_Taxonomy.SlaDays FIRST and only
-- fall back to Finance_SLADefinition when SlaDays is 0/NULL. Since every AP/AR/BRS node
-- already has SlaDays>0, the taxonomy branch always wins and SLA-page edits were NEVER
-- read by ticket creation. The page also showed AR as "No SLA set" because the AR
-- Finance_SLADefinition rows were left 0/0 while the real SLA lived in Finance_Taxonomy.
--
-- Fix: repoint usp_FinanceSLA_List / _GetById / _Update / _Delete onto
-- dbo.Finance_Taxonomy.SlaDays so the page reads + writes the SAME store ticket creation
-- uses. Editing now reflects on ticket creation immediately. The list is COLLAPSED to one
-- row per (Section, MainCat, SubCat, Item) -- SLAs are standard per item across BUs -- and
-- an update writes to ALL of that item's BU nodes. _List is now server-side paged + filtered
-- (by section code + free-text search) and returns @TotalCount + @BlankCount (active items
-- with no SLA, for the top warning banner). Inactive items are INCLUDED so they can be
-- re-enabled; _Delete is a soft-disable (IsActive=0), _Update can set SlaDays and/or IsActive.

CREATE OR ALTER PROCEDURE dbo.usp_FinanceSLA_List
    @Section    NVARCHAR(20)  = NULL,   -- AP / AR / BRS / FA (section code); NULL = all
    @Search     NVARCHAR(200) = NULL,
    @OnlyBlank  BIT           = 0,
    @Page       INT           = 1,
    @PageSize   INT           = 25,
    @TotalCount INT           OUTPUT,
    @BlankCount INT           OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Offset INT = (@Page - 1) * @PageSize;

    SELECT t.SectionId, sec.Code AS SecCode, t.MainCatName, t.SubCatName, t.ItemName,
           MIN(t.TaxonomyId)            AS SLAId,
           MAX(ISNULL(t.SlaDays,0))     AS ResolutionDays,
           MAX(CONVERT(INT,t.IsActive)) AS IsActiveInt
    INTO #grp
    FROM dbo.Finance_Taxonomy t
    JOIN dbo.Finance_Section sec ON t.SectionId = sec.SectionId
    WHERE t.ItemName IS NOT NULL
    GROUP BY t.SectionId, sec.Code, t.MainCatName, t.SubCatName, t.ItemName;

    -- Blank count is GLOBAL (all active items with no SLA), independent of paging/filters,
    -- so the warning banner is accurate no matter which page/section is shown.
    SELECT @BlankCount = COUNT(*) FROM #grp WHERE ResolutionDays = 0 AND IsActiveInt = 1;

    SELECT @TotalCount = COUNT(*) FROM #grp
    WHERE (@Section IS NULL OR @Section = '' OR SecCode = @Section)
      AND (@OnlyBlank = 0 OR ResolutionDays = 0)
      AND (@Search IS NULL OR @Search = ''
           OR MainCatName LIKE '%' + @Search + '%'
           OR SubCatName  LIKE '%' + @Search + '%'
           OR ItemName    LIKE '%' + @Search + '%');

    SELECT
        SLAId,
        ItemName                                AS SLAName,
        CAST(SectionId AS BIGINT)               AS CategoryId,
        SecCode + ' - ' + ISNULL(MainCatName,'') AS CategoryName,
        CAST(0 AS BIGINT)                       AS SubCategoryId,
        SubCatName                              AS SubCategoryName,
        SLAId                                   AS ItemId,
        ItemName,
        ResolutionDays,
        0                                       AS ResolutionHours,
        CAST(IsActiveInt AS BIT)                AS IsActive,
        CAST(NULL AS DATETIME)                  AS CreatedDate,
        CAST(NULL AS DATETIME)                  AS ModifiedDate
    FROM #grp
    WHERE (@Section IS NULL OR @Section = '' OR SecCode = @Section)
      AND (@OnlyBlank = 0 OR ResolutionDays = 0)
      AND (@Search IS NULL OR @Search = ''
           OR MainCatName LIKE '%' + @Search + '%'
           OR SubCatName  LIKE '%' + @Search + '%'
           OR ItemName    LIKE '%' + @Search + '%')
    ORDER BY SecCode, MainCatName, SubCatName, ItemName
    OFFSET @Offset ROWS FETCH NEXT @PageSize ROWS ONLY;

    DROP TABLE #grp;
END
GO

CREATE OR ALTER PROCEDURE dbo.usp_FinanceSLA_GetById
    @SLAId BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @sec INT, @mc NVARCHAR(400), @sc NVARCHAR(400), @it NVARCHAR(400);
    SELECT @sec = SectionId, @mc = MainCatName, @sc = SubCatName, @it = ItemName
    FROM dbo.Finance_Taxonomy WHERE TaxonomyId = @SLAId;

    SELECT
        MIN(t.TaxonomyId)                            AS SLAId,
        t.ItemName                                  AS SLAName,
        CAST(t.SectionId AS BIGINT)                 AS CategoryId,
        sec.Code + ' - ' + ISNULL(t.MainCatName,'') AS CategoryName,
        CAST(0 AS BIGINT)                           AS SubCategoryId,
        t.SubCatName                                AS SubCategoryName,
        MIN(t.TaxonomyId)                           AS ItemId,
        t.ItemName                                  AS ItemName,
        MAX(ISNULL(t.SlaDays,0))                    AS ResolutionDays,
        0                                           AS ResolutionHours,
        CAST(MAX(CONVERT(INT,t.IsActive)) AS BIT)   AS IsActive,
        CAST(NULL AS DATETIME)                      AS CreatedDate,
        CAST(NULL AS DATETIME)                      AS ModifiedDate
    FROM dbo.Finance_Taxonomy t
    JOIN dbo.Finance_Section sec ON t.SectionId = sec.SectionId
    WHERE t.SectionId = @sec
      AND ISNULL(t.MainCatName,'') = ISNULL(@mc,'')
      AND ISNULL(t.SubCatName,'')  = ISNULL(@sc,'')
      AND t.ItemName = @it
    GROUP BY t.SectionId, sec.Code, t.MainCatName, t.SubCatName, t.ItemName;
END
GO

CREATE OR ALTER PROCEDURE dbo.usp_FinanceSLA_Update
    @SLAId           BIGINT,
    @SLAName         NVARCHAR(200) = NULL,
    @ResolutionDays  INT           = NULL,
    @ResolutionHours INT           = NULL,   -- ignored: taxonomy SLA is whole business days
    @IsActive        BIT           = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @sec INT, @mc NVARCHAR(400), @sc NVARCHAR(400), @it NVARCHAR(400);
    SELECT @sec = SectionId, @mc = MainCatName, @sc = SubCatName, @it = ItemName
    FROM dbo.Finance_Taxonomy WHERE TaxonomyId = @SLAId;
    IF @sec IS NULL THROW 50012, 'SLA item not found.', 1;

    UPDATE dbo.Finance_Taxonomy
    SET SlaDays  = CASE WHEN @ResolutionDays IS NULL THEN SlaDays  ELSE @ResolutionDays END,
        IsActive = CASE WHEN @IsActive       IS NULL THEN IsActive ELSE @IsActive       END
    WHERE SectionId = @sec
      AND ISNULL(MainCatName,'') = ISNULL(@mc,'')
      AND ISNULL(SubCatName,'')  = ISNULL(@sc,'')
      AND ItemName = @it;

    EXEC dbo.usp_FinanceSLA_GetById @SLAId = @SLAId;
END
GO

CREATE OR ALTER PROCEDURE dbo.usp_FinanceSLA_Delete
    @SLAId BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    -- Soft-disable: hides the item from ticket creation without destroying the taxonomy node.
    DECLARE @sec INT, @mc NVARCHAR(400), @sc NVARCHAR(400), @it NVARCHAR(400);
    SELECT @sec = SectionId, @mc = MainCatName, @sc = SubCatName, @it = ItemName
    FROM dbo.Finance_Taxonomy WHERE TaxonomyId = @SLAId;
    IF @sec IS NULL RETURN;

    UPDATE dbo.Finance_Taxonomy SET IsActive = 0
    WHERE SectionId = @sec
      AND ISNULL(MainCatName,'') = ISNULL(@mc,'')
      AND ISNULL(SubCatName,'')  = ISNULL(@sc,'')
      AND ItemName = @it;
END
GO
