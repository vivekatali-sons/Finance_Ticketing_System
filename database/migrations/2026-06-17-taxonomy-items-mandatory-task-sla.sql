CREATE OR ALTER PROCEDURE dbo.usp_Finance_Taxonomy_Items
    @BusinessUnitId BIGINT, @SectionId INT, @MainCatName NVARCHAR(200), @SubCatName NVARCHAR(200)
AS
BEGIN
    SET NOCOUNT ON;
    -- MandatoryTaskSlaDays = extra SLA contributed by this node's MANDATORY sub-tasks,
    -- so the create-page preview can show the true end-to-end SLA (sub-cat + tasks).
    SELECT t.TaxonomyId, t.ItemName, t.SlaText, t.SlaDays, t.Priority, t.AttachmentsRequired, t.AttachmentsHint,
           ISNULL((SELECT SUM(ISNULL(pt.SlaDays,0)) FROM dbo.Finance_PredefinedTask pt
                   WHERE pt.TaxonomyId = t.TaxonomyId AND pt.IsMandatory = 1 AND pt.IsActive = 1), 0) AS MandatoryTaskSlaDays
    FROM dbo.Finance_Taxonomy t
    WHERE t.SectionId = @SectionId AND t.IsActive = 1
      AND t.MainCatName = @MainCatName AND t.SubCatName = @SubCatName
      AND (t.BusinessUnitId = @BusinessUnitId OR t.BusinessUnitId IS NULL)
    ORDER BY t.ItemName;
END