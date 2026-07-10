/* =============================================================================
   2026-06-29  Dashboard | Section -> Category breakdown (grouped, reconciles to total)
   One row per (Section, Main Category) for ALL new-system tickets in @Year (every
   status). The frontend groups by section (with a section subtotal) and lists the
   categories underneath. Sums EXACTLY to the dashboard total.
   LEFT JOIN taxonomy + COALESCE so any taxonomy-less ticket -> 'Uncategorized'.
   ============================================================================= */
CREATE OR ALTER PROCEDURE dbo.usp_Dashboard_SectionCategoryBreakdown
    @Year INT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF @Year IS NULL SET @Year = YEAR(GETDATE());

    SELECT s.Code     AS SectionCode,
           s.SectionId AS SectionId,
           COALESCE(t.MainCatName, 'Uncategorized') AS CategoryName,
           COUNT(*)   AS Count
    FROM dbo.vw_WorkOrder_All w
    JOIN dbo.Finance_Section s ON s.SectionId = w.SectionId
    LEFT JOIN dbo.Finance_Taxonomy t ON t.TaxonomyId = w.FinanceTaxonomyId
    WHERE YEAR(w.CREATEDTIME) = @Year
      AND w.WORKORDERID >= 2026000000
    GROUP BY s.Code, s.SectionId, COALESCE(t.MainCatName, 'Uncategorized')
    ORDER BY s.Code, COUNT(*) DESC, CategoryName;
END
