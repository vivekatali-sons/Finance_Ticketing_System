-- ============================================================================
-- Taxonomy admin: add a Section, and add a Category/Sub-Category/Item leaf under
-- a Section + Business Unit. A node is written to BOTH trees so it shows up in
-- ticket creation / assignment / approvers (Finance_Taxonomy) AND the SLA modal
-- (global CategoryDefinition / SubCategoryDefinition / ItemDefinition).
-- Find-or-create at each level, so "add category" / "add sub" / "add item" are
-- all the same call with the new name at the relevant level. Audited. Idempotent.
-- Legacy PK tables use MAX+1 ids.
-- ============================================================================

CREATE OR ALTER PROCEDURE dbo.usp_Finance_Section_List
AS
BEGIN
    SET NOCOUNT ON;
    SELECT SectionId, Code, Name, DisplayOrder, IsActive
    FROM dbo.Finance_Section WHERE IsActive = 1 ORDER BY DisplayOrder, SectionId;
END
GO

CREATE OR ALTER PROCEDURE dbo.usp_Finance_Section_Add
    @Code NVARCHAR(20), @Name NVARCHAR(200) = NULL, @ChangedByUserId INT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET @Code = UPPER(LTRIM(RTRIM(@Code)));
    IF @Code IS NULL OR LEN(@Code) = 0 THROW 50020, 'Section code is required.', 1;
    IF EXISTS (SELECT 1 FROM dbo.Finance_Section WHERE Code = @Code) THROW 50021, 'A section with this code already exists.', 1;

    DECLARE @isIdent BIT = (SELECT is_identity FROM sys.columns WHERE object_id = OBJECT_ID('dbo.Finance_Section') AND name = 'SectionId');
    DECLARE @id INT = ISNULL((SELECT MAX(SectionId) FROM dbo.Finance_Section), 0) + 1;
    DECLARE @ord INT = ISNULL((SELECT MAX(DisplayOrder) FROM dbo.Finance_Section), 0) + 1;

    IF @isIdent = 1 SET IDENTITY_INSERT dbo.Finance_Section ON;
    INSERT INTO dbo.Finance_Section (SectionId, Code, Name, DisplayOrder, IsActive)
    VALUES (@id, @Code, ISNULL(NULLIF(LTRIM(RTRIM(@Name)), N''), @Code), @ord, 1);
    IF @isIdent = 1 SET IDENTITY_INSERT dbo.Finance_Section OFF;

    DECLARE @secDetail NVARCHAR(1000) = N'Added section ' + @Code;
    EXEC dbo.usp_Finance_ConfigAudit_Log @EntityType = N'Section', @EntityId = @id, @Action = N'Create',
         @Detail = @secDetail, @ChangedByUserId = @ChangedByUserId;

    SELECT SectionId, Code, Name, DisplayOrder, IsActive FROM dbo.Finance_Section WHERE SectionId = @id;
END
GO

CREATE OR ALTER PROCEDURE dbo.usp_Finance_Taxonomy_AddNode
    @SectionId           INT,
    @BusinessUnitId      BIGINT,
    @MainCatName         NVARCHAR(200),
    @SubCatName          NVARCHAR(200),
    @ItemName            NVARCHAR(200),
    @SlaDays             INT = NULL,
    @AttachmentsRequired BIT = 0,
    @ChangedByUserId     INT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET @MainCatName = LTRIM(RTRIM(@MainCatName));
    SET @SubCatName  = LTRIM(RTRIM(@SubCatName));
    SET @ItemName    = LTRIM(RTRIM(@ItemName));
    IF @MainCatName = N'' OR @SubCatName = N'' OR @ItemName = N'' THROW 50022, 'Category, sub-category and item are all required.', 1;

    DECLARE @secCode NVARCHAR(20) = (SELECT Code FROM dbo.Finance_Section WHERE SectionId = @SectionId AND IsActive = 1);
    IF @secCode IS NULL THROW 50023, 'Section not found.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.BusinessUnitDefinition WHERE BusinessUnitId = @BusinessUnitId) THROW 50024, 'Business unit not found.', 1;

    DECLARE @SlaText NVARCHAR(50) = CASE WHEN @SlaDays > 0 THEN CAST(@SlaDays AS NVARCHAR(10)) + N' Day' + CASE WHEN @SlaDays = 1 THEN N'' ELSE N's' END ELSE NULL END;

    ------------------------------------------------------------------ Tree 1: Finance_Taxonomy (per-BU leaf)
    DECLARE @taxId BIGINT = (SELECT TOP 1 TaxonomyId FROM dbo.Finance_Taxonomy
        WHERE SectionId = @SectionId AND ISNULL(BusinessUnitId, -1) = @BusinessUnitId
          AND MainCatName = @MainCatName AND SubCatName = @SubCatName AND ItemName = @ItemName);
    IF @taxId IS NULL
    BEGIN
        SET @taxId = ISNULL((SELECT MAX(TaxonomyId) FROM dbo.Finance_Taxonomy), 0) + 1;
        INSERT INTO dbo.Finance_Taxonomy (TaxonomyId, BusinessUnitId, SectionId, MainCatName, SubCatName, ItemName, SlaText, SlaDays, AttachmentsRequired, IsActive, DisplayOrder)
        VALUES (@taxId, @BusinessUnitId, @SectionId, @MainCatName, @SubCatName, @ItemName, @SlaText, @SlaDays, ISNULL(@AttachmentsRequired, 0), 1,
                ISNULL((SELECT MAX(DisplayOrder) FROM dbo.Finance_Taxonomy WHERE SectionId = @SectionId), 0) + 1);
    END
    ELSE
        UPDATE dbo.Finance_Taxonomy SET IsActive = 1 WHERE TaxonomyId = @taxId;

    ------------------------------------------------------------------ Tree 2: global CategoryDefinition/Sub/Item
    DECLARE @catName NVARCHAR(220) = @secCode + N' - ' + @MainCatName;
    DECLARE @catId BIGINT = (SELECT TOP 1 CATEGORYID FROM dbo.CategoryDefinition WHERE CATEGORYNAME = @catName AND ISNULL(ISDELETED, 0) = 0);
    IF @catId IS NULL
    BEGIN
        SET @catId = ISNULL((SELECT MAX(CATEGORYID) FROM dbo.CategoryDefinition), 0) + 1;
        INSERT INTO dbo.CategoryDefinition (CATEGORYID, CATEGORYNAME, CATEGORYDESCRIPTION, ISDELETED, AttachmentsRequired)
        VALUES (@catId, @catName, N'', 0, ISNULL(@AttachmentsRequired, 0));
    END

    DECLARE @subId BIGINT = (SELECT TOP 1 SUBCATEGORYID FROM dbo.SubCategoryDefinition WHERE CATEGORYID = @catId AND NAME = @SubCatName AND ISNULL(ISDELETED, 0) = 0);
    IF @subId IS NULL
    BEGIN
        SET @subId = ISNULL((SELECT MAX(SUBCATEGORYID) FROM dbo.SubCategoryDefinition), 0) + 1;
        INSERT INTO dbo.SubCategoryDefinition (SUBCATEGORYID, CATEGORYID, NAME, DESCRIPTION, ISDELETED)
        VALUES (@subId, @catId, @SubCatName, N'', 0);
    END

    DECLARE @itemId BIGINT = (SELECT TOP 1 ITEMID FROM dbo.ItemDefinition WHERE SUBCATEGORYID = @subId AND NAME = @ItemName AND ISNULL(ISDELETED, 0) = 0);
    IF @itemId IS NULL
    BEGIN
        SET @itemId = ISNULL((SELECT MAX(ITEMID) FROM dbo.ItemDefinition), 0) + 1;
        INSERT INTO dbo.ItemDefinition (ITEMID, SUBCATEGORYID, NAME, DESCRIPTION, ISDELETED, SlaText, ResolutionDays, ResolutionHours)
        VALUES (@itemId, @subId, @ItemName, N'', 0, @SlaText, ISNULL(@SlaDays, 0), 0);
    END

    DECLARE @taxDetail NVARCHAR(1000) = @secCode + N' / ' + @MainCatName + N' / ' + @SubCatName + N' / ' + @ItemName + N' (BU ' + CAST(@BusinessUnitId AS NVARCHAR(20)) + N')';
    EXEC dbo.usp_Finance_ConfigAudit_Log @EntityType = N'Taxonomy', @EntityId = @taxId, @Action = N'Create',
         @Detail = @taxDetail, @ChangedByUserId = @ChangedByUserId;

    SELECT @taxId AS TaxonomyId, @catId AS CategoryId, @subId AS SubCategoryId, @itemId AS ItemId;
END
GO
