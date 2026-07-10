-- ============================================================================
-- 2026-06-10  ·  Ticket auto-assign fallback (Ahmad / Jeanar)
-- ============================================================================
-- Tickets round-robin Finance_TaxonomyAssignee.TechnicianId. Unprovisioned pool
-- members were NULL (ticket landed Unassigned). Mirror the task fallback so
-- ticket auto-assign always resolves to a technician:
--   1. NULL TechnicianId rows -> Ahmad / Jeanar (alternating, same parity as
--      the AssigneeUserId fallback so a row maps to the same person both ways).
--   2. Taxonomy leaves with NO pool row at all -> insert one fallback row.
-- Data-driven: usp_WorkOrder_Create / usp_Finance_Taxonomy_NextTechnician are
-- unchanged; every pool now resolves.
-- Idempotent.
-- ============================================================================
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

DECLARE @ahmadTech  BIGINT = (SELECT TOP 1 TECHNICIANID FROM dbo.Technicians WHERE TECHNICIAN_NAME = N'Ahmad Basil Salah Babaa');
DECLARE @jeanarTech BIGINT = (SELECT TOP 1 TECHNICIANID FROM dbo.Technicians WHERE TECHNICIAN_NAME = N'Jeanar Malabanan Galicia');
DECLARE @ahmadUser  BIGINT = (SELECT TOP 1 UserId FROM dbo.Users WHERE FullName = N'Ahmad Basil Salah Babaa' AND IsActive = 1);
DECLARE @jeanarUser BIGINT = (SELECT TOP 1 UserId FROM dbo.Users WHERE FullName = N'Jeanar Malabanan Galicia' AND IsActive = 1);

-- 1. Fill unresolved technician rows, alternating (parity by AssigneeId).
;WITH un AS (
    SELECT AssigneeId, ROW_NUMBER() OVER (ORDER BY AssigneeId) AS rn
    FROM dbo.Finance_TaxonomyAssignee WHERE TechnicianId IS NULL
)
UPDATE a SET a.TechnicianId = CASE WHEN un.rn % 2 = 1 THEN @ahmadTech ELSE @jeanarTech END
FROM dbo.Finance_TaxonomyAssignee a JOIN un ON un.AssigneeId = a.AssigneeId;

-- 2. Taxonomy leaves with no pool at all -> insert a fallback row (alt by TaxonomyId).
INSERT INTO dbo.Finance_TaxonomyAssignee (TaxonomyId, AssigneeName, SeqNo, TechnicianId, AssigneeUserId, IsActive)
SELECT ft.TaxonomyId,
       CASE WHEN ft.TaxonomyId % 2 = 1 THEN N'Ahmad Basil Salah Babaa' ELSE N'Jeanar Malabanan Galicia' END,
       1,
       CASE WHEN ft.TaxonomyId % 2 = 1 THEN @ahmadTech ELSE @jeanarTech END,
       CASE WHEN ft.TaxonomyId % 2 = 1 THEN @ahmadUser ELSE @jeanarUser END,
       1
FROM dbo.Finance_Taxonomy ft
WHERE NOT EXISTS (SELECT 1 FROM dbo.Finance_TaxonomyAssignee a WHERE a.TaxonomyId = ft.TaxonomyId);
GO

SELECT 'assignee rows total' k, COUNT(*) v FROM dbo.Finance_TaxonomyAssignee
UNION ALL SELECT 'with TechnicianId', COUNT(*) FROM dbo.Finance_TaxonomyAssignee WHERE TechnicianId IS NOT NULL
UNION ALL SELECT 'with AssigneeUserId', COUNT(*) FROM dbo.Finance_TaxonomyAssignee WHERE AssigneeUserId IS NOT NULL
UNION ALL SELECT 'leaves with no pool', COUNT(*) FROM dbo.Finance_Taxonomy ft WHERE NOT EXISTS (SELECT 1 FROM dbo.Finance_TaxonomyAssignee a WHERE a.TaxonomyId=ft.TaxonomyId);
GO
