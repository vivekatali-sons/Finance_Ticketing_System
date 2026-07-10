-- ============================================================================
-- Create-Ticket dropdown order for AP. The cascade SPs sorted by code string
-- (A./B./C. ... and C.1, C.10, C.11 ...), giving the wrong sequence. Add a
-- DisplayOrder and sort by it, populated to the AP sheet order. Fallback to the
-- old code/name order for sections without DisplayOrder (AR/BRS/FA unchanged).
-- DisplayOrder encoding: CategoryPos*1000 (+ SubCatPos within a custom-ordered category).
-- SP-only. Idempotent. SectionId 1 = AP.
-- ============================================================================

IF COL_LENGTH('dbo.Finance_Taxonomy','DisplayOrder') IS NULL
    ALTER TABLE dbo.Finance_Taxonomy ADD DisplayOrder INT NULL;
GO

CREATE OR ALTER PROCEDURE dbo.usp_Finance_Taxonomy_MainCategories
    @BusinessUnitId BIGINT, @SectionId INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT MainCatName, MIN(ISNULL(MainCatCode,'')) AS MainCatCode
    FROM dbo.Finance_Taxonomy
    WHERE SectionId = @SectionId AND IsActive = 1
      AND (BusinessUnitId = @BusinessUnitId OR BusinessUnitId IS NULL)
    GROUP BY MainCatName
    ORDER BY MIN(ISNULL(DisplayOrder, 999999)), MIN(ISNULL(MainCatCode,'')), MainCatName;
END
GO

CREATE OR ALTER PROCEDURE dbo.usp_Finance_Taxonomy_SubCategories
    @BusinessUnitId BIGINT, @SectionId INT, @MainCatName NVARCHAR(200)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT SubCatName, MIN(ISNULL(SubCatCode,'')) AS SubCatCode
    FROM dbo.Finance_Taxonomy
    WHERE SectionId = @SectionId AND IsActive = 1 AND MainCatName = @MainCatName
      AND (BusinessUnitId = @BusinessUnitId OR BusinessUnitId IS NULL)
    GROUP BY SubCatName
    ORDER BY MIN(ISNULL(DisplayOrder, 999999)), MIN(ISNULL(SubCatCode,'')), SubCatName;
END
GO

-- AP category order (applies across all BUs; category names are shared).
UPDATE dbo.Finance_Taxonomy SET DisplayOrder =
    CASE MainCatName
        WHEN N'PAYMENTS'            THEN 1000
        WHEN N'INVOICE BOOKING'     THEN 2000
        WHEN N'RECONCILIATION'      THEN 3000
        WHEN N'PETTY CASH'          THEN 4000
        WHEN N'Inquiries/Follow-up' THEN 5000
        WHEN N'Monthly Reports'     THEN 6000
        WHEN N'Vendor Management'   THEN 7000
        ELSE 9000 END
WHERE SectionId = 1 AND IsActive = 1;
GO

-- AP > PAYMENTS sub-category order (overrides the category base with 1000 + position).
UPDATE dbo.Finance_Taxonomy SET DisplayOrder = 1000 +
    CASE SubCatName
        WHEN N'Regular Vendor Payments'                THEN 1
        WHEN N'Advance Payment to Supplier'            THEN 2
        WHEN N'Subcontractor'                          THEN 3
        WHEN N'PETTY CASH REIMBURSEMENT'               THEN 4
        WHEN N'Employees Payments'                     THEN 5
        WHEN N'Internal Memo Payment Request'          THEN 6
        WHEN N'Insurance Refund'                       THEN 7
        WHEN N'Customer Refund'                        THEN 8
        WHEN N'Related Party'                          THEN 9
        WHEN N'Utility Payment'                        THEN 10
        WHEN N'Salary Funds (exceptional)'             THEN 11
        WHEN N'Zero Payment / AP-AR Netting(Clearing)' THEN 12
        ELSE 99 END
WHERE SectionId = 1 AND IsActive = 1 AND MainCatName = N'PAYMENTS';
GO
