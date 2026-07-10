/* =============================================================================
   2026-06-29  AP assignee data-load gap  |  ASCM / ROSETTI / MHTD
   -----------------------------------------------------------------------------
   WHY: The create cascade hides any taxonomy item that cannot resolve an
        assignee (the "no unassigned tickets" gate). 21 active AP nodes for
        3 business units never had their assignees loaded, so their Item
        dropdown was empty even though the sub-category showed.

   SOURCE OF TRUTH: docs/29 June, 2026 Final/Tickets design 2.xlsx
        ("Process design - Final"). AP assignees ARE per-BU; the sheet
        specifies all 21 of these gaps (cross-tally = 21/21).

   MAPPING (verified against ids the system ALREADY uses for these people):
        Walid Ahmed Abdelshafie Abdelrahman -> TechnicianId 23, AssigneeUserId 1025
        Salman Farsi Ibralebbe Aliyar       -> TechnicianId 11, AssigneeUserId 1021

   Idempotent: each insert is guarded so re-running is a no-op.
   ============================================================================= */
SET NOCOUNT ON;
BEGIN TRAN;

DECLARE @rows TABLE (TaxonomyId BIGINT, AssigneeName NVARCHAR(200), SeqNo INT, TechnicianId BIGINT, AssigneeUserId BIGINT);

-- Walid only (SeqNo 1) : 17 ASCM + MHTD(892) + ROSETTI(845)
INSERT INTO @rows (TaxonomyId, AssigneeName, SeqNo, TechnicianId, AssigneeUserId)
SELECT tax, N'Walid Ahmed Abdelshafie Abdelrahman', 1, 23, 1025
FROM (VALUES
   (852),(861),(870),(854),(864),(860),(869),(848),(868),(865),
   (862),(858),(863),(856),(853),(866),(857),    -- ASCM (17)
   (892),                                         -- MHTD  Vendor Creation (Employees)
   (845)                                          -- ROSETTI Vendor Creation (Employees)
) v(tax);

-- Insurance (849) + Regular Supplier Invoice Booking (846): Salman (Seq 1) then Walid (Seq 2)
INSERT INTO @rows (TaxonomyId, AssigneeName, SeqNo, TechnicianId, AssigneeUserId)
VALUES
   (849, N'Salman Farsi Ibralebbe Aliyar', 1, 11, 1021),
   (849, N'Walid Ahmed Abdelshafie Abdelrahman', 2, 23, 1025),
   (846, N'Salman Farsi Ibralebbe Aliyar', 1, 11, 1021),
   (846, N'Walid Ahmed Abdelshafie Abdelrahman', 2, 23, 1025);

INSERT INTO dbo.Finance_TaxonomyAssignee (TaxonomyId, AssigneeName, SeqNo, TechnicianId, IsActive, AssigneeUserId)
SELECT r.TaxonomyId, r.AssigneeName, r.SeqNo, r.TechnicianId, 1, r.AssigneeUserId
FROM @rows r
WHERE NOT EXISTS (
   SELECT 1 FROM dbo.Finance_TaxonomyAssignee a
   WHERE a.TaxonomyId = r.TaxonomyId AND a.TechnicianId = r.TechnicianId AND a.IsActive = 1);

DECLARE @ins INT = @@ROWCOUNT;
PRINT CONCAT('Inserted ', @ins, ' AP assignee rows (expected 23 on a clean run).');

-- Safety check: every targeted node must now resolve an assignee
IF EXISTS (
   SELECT 1 FROM dbo.Finance_Taxonomy t
   WHERE t.TaxonomyId IN (852,861,870,854,864,860,869,848,868,865,862,858,863,856,853,866,857,849,846,892,845)
     AND NOT EXISTS (SELECT 1 FROM dbo.Finance_TaxonomyAssignee a
                     WHERE a.TaxonomyId = t.TaxonomyId AND a.IsActive = 1 AND a.TechnicianId IS NOT NULL))
BEGIN
   ROLLBACK TRAN;
   THROW 50000, 'One or more target nodes still have no assignee after seed. Rolled back.', 1;
END

COMMIT TRAN;
PRINT 'AP ASCM/ROSETTI/MHTD assignee gap closed.';
