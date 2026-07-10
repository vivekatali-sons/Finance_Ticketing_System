/* =============================================================================
   2026-06-29  Create-cascade consistency gate
   -----------------------------------------------------------------------------
   WHY: usp_Finance_Taxonomy_Items already hides items that cannot resolve an
        assignee or have no SLA ("no unassigned tickets" rule). But the
        Category and Sub-category SPs did NOT apply the same gate, so a category
        or sub-category could still appear while its only item was hidden -> a
        dead-end empty Item dropdown.

   FIX: Apply the IDENTICAL gate (active + SlaDays>0 + BU match + assignee via
        override / section-BU / pool) at the main-category and sub-category
        levels. Because the taxonomy is flat (one row per item leaf), grouping
        the gated rows by MainCatName / SubCatName makes a category appear iff
        it has >=1 creatable item. Net effect: "if the sub-category shows, the
        item shows" is now an invariant. Pure read SPs; no data change.
   ============================================================================= */
SET NOCOUNT ON;
GO

CREATE OR ALTER PROCEDURE dbo.usp_Finance_Taxonomy_MainCategories
    @BusinessUnitId BIGINT, @SectionId INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT t.MainCatName, MIN(ISNULL(t.MainCatCode,'')) AS MainCatCode
    FROM dbo.Finance_Taxonomy t
    WHERE t.SectionId = @SectionId AND t.IsActive = 1
      AND (t.BusinessUnitId = @BusinessUnitId OR t.BusinessUnitId IS NULL)
      AND t.SlaDays IS NOT NULL AND t.SlaDays > 0
      AND (   EXISTS (SELECT 1 FROM dbo.Finance_TaxonomyOverrideAssignee o WHERE o.TaxonomyId=t.TaxonomyId AND o.IsActive=1)
           OR EXISTS (SELECT 1 FROM dbo.Finance_SectionBuAssignee sb WHERE sb.SectionId=t.SectionId AND sb.BusinessUnitId=@BusinessUnitId AND sb.IsActive=1 AND sb.PrimaryUserId IS NOT NULL)
           OR EXISTS (SELECT 1 FROM dbo.Finance_TaxonomyAssignee ta WHERE ta.TaxonomyId=t.TaxonomyId AND ta.IsActive=1 AND ta.TechnicianId IS NOT NULL) )
    GROUP BY t.MainCatName
    ORDER BY MIN(ISNULL(t.DisplayOrder, 999999)), MIN(ISNULL(t.MainCatCode,'')), t.MainCatName;
END
GO

CREATE OR ALTER PROCEDURE dbo.usp_Finance_Taxonomy_SubCategories
    @BusinessUnitId BIGINT, @SectionId INT, @MainCatName NVARCHAR(200)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT t.SubCatName, MIN(ISNULL(t.SubCatCode,'')) AS SubCatCode
    FROM dbo.Finance_Taxonomy t
    WHERE t.SectionId = @SectionId AND t.IsActive = 1 AND t.MainCatName = @MainCatName
      AND (t.BusinessUnitId = @BusinessUnitId OR t.BusinessUnitId IS NULL)
      AND t.SlaDays IS NOT NULL AND t.SlaDays > 0
      AND (   EXISTS (SELECT 1 FROM dbo.Finance_TaxonomyOverrideAssignee o WHERE o.TaxonomyId=t.TaxonomyId AND o.IsActive=1)
           OR EXISTS (SELECT 1 FROM dbo.Finance_SectionBuAssignee sb WHERE sb.SectionId=t.SectionId AND sb.BusinessUnitId=@BusinessUnitId AND sb.IsActive=1 AND sb.PrimaryUserId IS NOT NULL)
           OR EXISTS (SELECT 1 FROM dbo.Finance_TaxonomyAssignee ta WHERE ta.TaxonomyId=t.TaxonomyId AND ta.IsActive=1 AND ta.TechnicianId IS NOT NULL) )
    GROUP BY t.SubCatName
    ORDER BY MIN(ISNULL(t.DisplayOrder, 999999)), MIN(ISNULL(t.SubCatCode,'')), t.SubCatName;
END
GO
