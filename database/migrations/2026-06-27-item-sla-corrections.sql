-- =============================================================================
-- 2026-06-27-item-sla-corrections.sql
--
-- Align ticket due-date (item-level / "Sub Category") SLAs to the authoritative
-- file: docs/27th June - Latest Taxonomy/Tickets design 1(Process design - Final_V1).csv
-- (Item duplicates Sub Category, so Sub Category SLA = item SLA = ticket due date.)
--
-- 6 item-paths were off (45 active Finance_Taxonomy nodes incl. text normalisation).
-- Sets both SlaDays (drives the due date) and SlaText (display) to the file value.
-- Original values are backed up to Finance_Taxonomy_SLA_bak_20260627.
--
-- DELIBERATELY EXCLUDED (flagged for review, NOT changed):
--   AR · Customer Refunds -> the file is self-inconsistent (2 days for GSMD, 3 days
--   elsewhere). See docs/27th June - Latest Taxonomy/FLAGGED-contradictions-to-review.csv
-- =============================================================================
SET XACT_ABORT ON;
SET NOCOUNT ON;
GO

BEGIN TRAN;

IF OBJECT_ID('dbo.Finance_Taxonomy_SLA_bak_20260627','U') IS NOT NULL
    DROP TABLE dbo.Finance_Taxonomy_SLA_bak_20260627;

SELECT t.TaxonomyId, s.Code AS Sec, t.ItemName, t.SlaDays AS OldSlaDays, t.SlaText AS OldSlaText
INTO dbo.Finance_Taxonomy_SLA_bak_20260627
FROM dbo.Finance_Taxonomy t
JOIN dbo.Finance_Section s ON s.SectionId = t.SectionId
WHERE t.IsActive = 1 AND (
       (s.Code = 'AP' AND t.ItemName = 'Insurance Refund'      AND (ISNULL(t.SlaDays,-1) <> 1 OR ISNULL(t.SlaText,'') <> '1Day'))
    OR (s.Code = 'FA' AND t.ItemName = 'Asset code for GRN'    AND (ISNULL(t.SlaDays,-1) <> 3 OR ISNULL(t.SlaText,'') <> '3Days'))
    OR (s.Code = 'FA' AND t.ItemName = 'Project Capitalisation'AND (ISNULL(t.SlaDays,-1) <> 3 OR ISNULL(t.SlaText,'') <> '3Days'))
    OR (s.Code = 'FA' AND t.ItemName = 'Asset Capitalisation'  AND (ISNULL(t.SlaDays,-1) <> 3 OR ISNULL(t.SlaText,'') <> '3Days'))
    OR (s.Code = 'FA' AND t.ItemName = 'Budget Confirmation'   AND (ISNULL(t.SlaDays,-1) <> 2 OR ISNULL(t.SlaText,'') <> '2Days'))
    OR (s.Code = 'FA' AND t.ItemName = 'NBV for few Vehicle'   AND (ISNULL(t.SlaDays,-1) <> 2 OR ISNULL(t.SlaText,'') <> '2Days')));

-- AP · Insurance Refund -> 1 day (file)
UPDATE t SET t.SlaDays = 1, t.SlaText = '1Day'
FROM dbo.Finance_Taxonomy t JOIN dbo.Finance_Section s ON s.SectionId = t.SectionId
WHERE s.Code = 'AP' AND t.ItemName = 'Insurance Refund' AND t.IsActive = 1;

-- FA -> 3 days (file)
UPDATE t SET t.SlaDays = 3, t.SlaText = '3Days'
FROM dbo.Finance_Taxonomy t JOIN dbo.Finance_Section s ON s.SectionId = t.SectionId
WHERE s.Code = 'FA' AND t.ItemName IN ('Asset code for GRN','Project Capitalisation','Asset Capitalisation') AND t.IsActive = 1;

-- FA -> 2 days (file)
UPDATE t SET t.SlaDays = 2, t.SlaText = '2Days'
FROM dbo.Finance_Taxonomy t JOIN dbo.Finance_Section s ON s.SectionId = t.SectionId
WHERE s.Code = 'FA' AND t.ItemName IN ('Budget Confirmation','NBV for few Vehicle') AND t.IsActive = 1;

-- Verify: no targeted node deviates from the file value; roll back if any do.
DECLARE @bad INT = (
    SELECT COUNT(*) FROM dbo.Finance_Taxonomy t JOIN dbo.Finance_Section s ON s.SectionId = t.SectionId
    WHERE t.IsActive = 1 AND (
           (s.Code='AP' AND t.ItemName='Insurance Refund'       AND t.SlaDays <> 1)
        OR (s.Code='FA' AND t.ItemName='Asset code for GRN'     AND t.SlaDays <> 3)
        OR (s.Code='FA' AND t.ItemName='Project Capitalisation' AND t.SlaDays <> 3)
        OR (s.Code='FA' AND t.ItemName='Asset Capitalisation'   AND t.SlaDays <> 3)
        OR (s.Code='FA' AND t.ItemName='Budget Confirmation'    AND t.SlaDays <> 2)
        OR (s.Code='FA' AND t.ItemName='NBV for few Vehicle'    AND t.SlaDays <> 2)));

IF @bad = 0
BEGIN COMMIT; PRINT 'Item SLA corrections applied.'; END
ELSE
BEGIN ROLLBACK; RAISERROR('Item SLA verification failed (%d nodes off) - rolled back.', 16, 1, @bad); END
GO
