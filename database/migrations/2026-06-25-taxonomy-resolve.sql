-- Resolve a single Item node's TaxonomyId from (section + BU + names) for the
-- Item->Tasks admin (tasks are per-BU, browse is BU-agnostic). Idempotent.
CREATE OR ALTER PROCEDURE dbo.usp_Finance_Taxonomy_Resolve
    @SectionId INT, @BusinessUnitId BIGINT, @MainCat NVARCHAR(200), @SubCat NVARCHAR(200), @Item NVARCHAR(200)
AS BEGIN SET NOCOUNT ON;
    SELECT TOP 1 TaxonomyId FROM dbo.Finance_Taxonomy
    WHERE SectionId=@SectionId AND BusinessUnitId=@BusinessUnitId AND MainCatName=@MainCat AND SubCatName=@SubCat AND ItemName=@Item AND IsActive=1;
END
GO
