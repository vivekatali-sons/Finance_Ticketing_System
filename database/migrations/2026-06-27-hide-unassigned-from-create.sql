-- Create cascade must never offer an item that would produce an UNASSIGNED ticket
-- (no override / section-BU / pool) or a no-due-date ticket (SlaDays already required).
-- Guarantees: a user cannot pick such an item, so no unassigned / no-SLA tickets.
CREATE OR ALTER PROCEDURE dbo.usp_Finance_Taxonomy_Items
    @BusinessUnitId BIGINT, @SectionId INT, @MainCatName NVARCHAR(200), @SubCatName NVARCHAR(200)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT t.TaxonomyId, t.ItemName, t.SlaText, t.SlaDays, t.Priority, t.AttachmentsRequired, t.AttachmentsHint,
           ISNULL((SELECT SUM(ISNULL(pt.SlaDays,0)) FROM dbo.Finance_PredefinedTask pt
                   WHERE pt.TaxonomyId = t.TaxonomyId AND pt.IsMandatory = 1 AND pt.IsActive = 1), 0) AS MandatoryTaskSlaDays
    FROM dbo.Finance_Taxonomy t
    WHERE t.SectionId = @SectionId AND t.IsActive = 1
      AND t.MainCatName = @MainCatName AND t.SubCatName = @SubCatName
      AND (t.BusinessUnitId = @BusinessUnitId OR t.BusinessUnitId IS NULL)
      AND t.SlaDays IS NOT NULL AND t.SlaDays > 0
      AND (   EXISTS (SELECT 1 FROM dbo.Finance_TaxonomyOverrideAssignee o WHERE o.TaxonomyId=t.TaxonomyId AND o.IsActive=1)
           OR EXISTS (SELECT 1 FROM dbo.Finance_SectionBuAssignee sb WHERE sb.SectionId=t.SectionId AND sb.BusinessUnitId=@BusinessUnitId AND sb.IsActive=1 AND sb.PrimaryUserId IS NOT NULL)
           OR EXISTS (SELECT 1 FROM dbo.Finance_TaxonomyAssignee ta WHERE ta.TaxonomyId=t.TaxonomyId AND ta.IsActive=1 AND ta.TechnicianId IS NOT NULL) )
    ORDER BY t.ItemName;
END
