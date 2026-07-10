-- ============================================================================
-- BU-agnostic taxonomy browse for the admin miller-column: clicking a Section
-- shows its categories (union across all BUs), then sub-categories, then items.
-- BU is only needed when ADDING a node. Returns a single "Name" column per level.
-- ============================================================================
CREATE OR ALTER PROCEDURE dbo.usp_Finance_Taxonomy_Browse
    @SectionId INT, @MainCat NVARCHAR(200) = NULL, @SubCat NVARCHAR(200) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF @MainCat IS NULL
        SELECT MainCatName AS Name FROM dbo.Finance_Taxonomy
        WHERE SectionId = @SectionId AND IsActive = 1
        GROUP BY MainCatName ORDER BY MIN(ISNULL(DisplayOrder, 999999)), MainCatName;
    ELSE IF @SubCat IS NULL
        SELECT SubCatName AS Name FROM dbo.Finance_Taxonomy
        WHERE SectionId = @SectionId AND MainCatName = @MainCat AND IsActive = 1
        GROUP BY SubCatName ORDER BY MIN(ISNULL(DisplayOrder, 999999)), SubCatName;
    ELSE
        SELECT ItemName AS Name FROM dbo.Finance_Taxonomy
        WHERE SectionId = @SectionId AND MainCatName = @MainCat AND SubCatName = @SubCat AND IsActive = 1
        GROUP BY ItemName ORDER BY MIN(ISNULL(DisplayOrder, 999999)), ItemName;
END
GO
