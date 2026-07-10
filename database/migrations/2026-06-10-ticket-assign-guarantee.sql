-- ============================================================================
-- 2026-06-10  ·  Guarantee a ticket is never created Unassigned
-- ============================================================================
-- usp_WorkOrder_Create sets status In Progress when a technician resolves, else
-- Unassigned (301). The taxonomy round-robin (usp_Finance_Taxonomy_NextTechnician)
-- now ALWAYS returns a technician: round-robins the pool's resolvable techs and,
-- if the item has no resolvable pool at all, falls back to Ahmad Basil (then
-- Jeanar). So a taxonomy-created ticket is always assigned.
-- ============================================================================
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

CREATE OR ALTER PROCEDURE dbo.usp_Finance_Taxonomy_NextTechnician
    @TaxonomyId BIGINT, @TechnicianId BIGINT OUTPUT, @AssigneeName NVARCHAR(200) = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET @TechnicianId = NULL; SET @AssigneeName = NULL;

    DECLARE @last INT = ISNULL((SELECT LastSeqNo FROM dbo.Finance_TaxonomyAssignTracker WHERE TaxonomyId=@TaxonomyId), 0);

    -- next resolvable tech after the pointer
    SELECT TOP 1 @AssigneeName = AssigneeName, @TechnicianId = TechnicianId, @last = SeqNo
    FROM dbo.Finance_TaxonomyAssignee
    WHERE TaxonomyId=@TaxonomyId AND IsActive=1 AND TechnicianId IS NOT NULL AND SeqNo > @last
    ORDER BY SeqNo;

    -- wrap to the first resolvable tech
    IF @TechnicianId IS NULL
        SELECT TOP 1 @AssigneeName = AssigneeName, @TechnicianId = TechnicianId, @last = SeqNo
        FROM dbo.Finance_TaxonomyAssignee
        WHERE TaxonomyId=@TaxonomyId AND IsActive=1 AND TechnicianId IS NOT NULL
        ORDER BY SeqNo;

    -- hard fallback: never return NULL (item has no resolvable pool)
    IF @TechnicianId IS NULL
        SELECT TOP 1 @TechnicianId = TECHNICIANID, @AssigneeName = TECHNICIAN_NAME
        FROM dbo.Technicians WHERE TECHNICIAN_NAME = N'Ahmad Basil Salah Babaa';
    IF @TechnicianId IS NULL
        SELECT TOP 1 @TechnicianId = TECHNICIANID, @AssigneeName = TECHNICIAN_NAME
        FROM dbo.Technicians WHERE TECHNICIAN_NAME = N'Jeanar Malabanan Galicia';

    IF EXISTS (SELECT 1 FROM dbo.Finance_TaxonomyAssignTracker WHERE TaxonomyId=@TaxonomyId)
        UPDATE dbo.Finance_TaxonomyAssignTracker SET LastSeqNo=@last WHERE TaxonomyId=@TaxonomyId;
    ELSE
        INSERT INTO dbo.Finance_TaxonomyAssignTracker (TaxonomyId, LastSeqNo) VALUES (@TaxonomyId, @last);
END
GO
