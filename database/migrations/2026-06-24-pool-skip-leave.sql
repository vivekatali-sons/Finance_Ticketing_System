-- ============================================================================
-- BUG FIX: the AP round-robin pool pickers (usp_Finance_Taxonomy_NextTechnician
-- for tickets, usp_Finance_Taxonomy_NextUser for tasks) ignored leave, so a pool
-- member on leave today still got assigned. Now they round-robin only among
-- AVAILABLE members (active, not IsOnLeave, no Finance_TechnicianLeave covering
-- today). If EVERYONE in the pool is on leave, it still assigns someone (they can
-- be reassigned manually) so the ticket is never left unassigned.
-- (The owner+backup resolver was already leave-aware; this fixes the pool path.)
-- ============================================================================

CREATE OR ALTER PROCEDURE dbo.usp_Finance_Taxonomy_NextTechnician
    @TaxonomyId BIGINT, @TechnicianId BIGINT OUTPUT, @AssigneeName NVARCHAR(200) = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET @TechnicianId = NULL; SET @AssigneeName = NULL;
    DECLARE @Today DATE = CAST(GETDATE() AS DATE);
    DECLARE @last INT = ISNULL((SELECT LastSeqNo FROM dbo.Finance_TaxonomyAssignTracker WHERE TaxonomyId=@TaxonomyId), 0);

    -- Available = active pool member with a technician, NOT on leave today.
    -- (Members with no AssigneeUserId can't be leave-checked, so they count as available.)
    DECLARE @avail TABLE (SeqNo INT, TechnicianId BIGINT, AssigneeName NVARCHAR(200));
    INSERT INTO @avail (SeqNo, TechnicianId, AssigneeName)
    SELECT ta.SeqNo, ta.TechnicianId, ta.AssigneeName
    FROM dbo.Finance_TaxonomyAssignee ta
    WHERE ta.TaxonomyId=@TaxonomyId AND ta.IsActive=1 AND ta.TechnicianId IS NOT NULL
      AND (ta.AssigneeUserId IS NULL OR NOT EXISTS (
            SELECT 1 FROM dbo.Users u WHERE u.UserId = ta.AssigneeUserId
              AND (u.IsActive = 0 OR ISNULL(u.IsOnLeave,0) = 1
                   OR EXISTS (SELECT 1 FROM dbo.Finance_TechnicianLeave l WHERE l.UserId = ta.AssigneeUserId AND @Today BETWEEN l.FromDate AND l.ToDate))));

    -- round-robin among available: next after pointer, else wrap to first available
    SELECT TOP 1 @AssigneeName=AssigneeName, @TechnicianId=TechnicianId, @last=SeqNo FROM @avail WHERE SeqNo > @last ORDER BY SeqNo;
    IF @TechnicianId IS NULL
        SELECT TOP 1 @AssigneeName=AssigneeName, @TechnicianId=TechnicianId, @last=SeqNo FROM @avail ORDER BY SeqNo;

    -- everyone on leave -> assign anyway from the full pool (manual reassign later)
    IF @TechnicianId IS NULL
    BEGIN
        SELECT TOP 1 @AssigneeName=AssigneeName, @TechnicianId=TechnicianId, @last=SeqNo
        FROM dbo.Finance_TaxonomyAssignee WHERE TaxonomyId=@TaxonomyId AND IsActive=1 AND TechnicianId IS NOT NULL AND SeqNo > @last ORDER BY SeqNo;
        IF @TechnicianId IS NULL
            SELECT TOP 1 @AssigneeName=AssigneeName, @TechnicianId=TechnicianId, @last=SeqNo
            FROM dbo.Finance_TaxonomyAssignee WHERE TaxonomyId=@TaxonomyId AND IsActive=1 AND TechnicianId IS NOT NULL ORDER BY SeqNo;
    END

    -- hard fallback: never return NULL (item has no resolvable pool at all)
    IF @TechnicianId IS NULL
        SELECT TOP 1 @TechnicianId = TECHNICIANID, @AssigneeName = TECHNICIAN_NAME FROM dbo.Technicians WHERE TECHNICIAN_NAME = N'Ahmad Basil Salah Babaa';
    IF @TechnicianId IS NULL
        SELECT TOP 1 @TechnicianId = TECHNICIANID, @AssigneeName = TECHNICIAN_NAME FROM dbo.Technicians WHERE TECHNICIAN_NAME = N'Jeanar Malabanan Galicia';

    IF EXISTS (SELECT 1 FROM dbo.Finance_TaxonomyAssignTracker WHERE TaxonomyId=@TaxonomyId)
        UPDATE dbo.Finance_TaxonomyAssignTracker SET LastSeqNo=@last WHERE TaxonomyId=@TaxonomyId;
    ELSE
        INSERT INTO dbo.Finance_TaxonomyAssignTracker (TaxonomyId, LastSeqNo) VALUES (@TaxonomyId, @last);
END
GO

CREATE OR ALTER PROCEDURE dbo.usp_Finance_Taxonomy_NextUser
    @TaxonomyId BIGINT, @UserId BIGINT OUTPUT, @AssigneeName NVARCHAR(200) = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET @UserId = NULL; SET @AssigneeName = NULL;
    IF NOT EXISTS (SELECT 1 FROM dbo.Finance_TaxonomyAssignee WHERE TaxonomyId=@TaxonomyId AND IsActive=1 AND AssigneeUserId IS NOT NULL) RETURN;
    DECLARE @Today DATE = CAST(GETDATE() AS DATE);
    DECLARE @last INT = ISNULL((SELECT LastSeqNo FROM dbo.Finance_TaxonomyAssignTracker WHERE TaxonomyId=@TaxonomyId), 0);

    DECLARE @avail TABLE (SeqNo INT, UserId BIGINT, AssigneeName NVARCHAR(200));
    INSERT INTO @avail (SeqNo, UserId, AssigneeName)
    SELECT ta.SeqNo, ta.AssigneeUserId, ta.AssigneeName
    FROM dbo.Finance_TaxonomyAssignee ta
    WHERE ta.TaxonomyId=@TaxonomyId AND ta.IsActive=1 AND ta.AssigneeUserId IS NOT NULL
      AND NOT EXISTS (SELECT 1 FROM dbo.Users u WHERE u.UserId = ta.AssigneeUserId
            AND (u.IsActive = 0 OR ISNULL(u.IsOnLeave,0) = 1
                 OR EXISTS (SELECT 1 FROM dbo.Finance_TechnicianLeave l WHERE l.UserId = ta.AssigneeUserId AND @Today BETWEEN l.FromDate AND l.ToDate)));

    SELECT TOP 1 @UserId=UserId, @AssigneeName=AssigneeName, @last=SeqNo FROM @avail WHERE SeqNo > @last ORDER BY SeqNo;
    IF @UserId IS NULL
        SELECT TOP 1 @UserId=UserId, @AssigneeName=AssigneeName, @last=SeqNo FROM @avail ORDER BY SeqNo;

    -- everyone on leave -> assign anyway (manual reassign later)
    IF @UserId IS NULL
    BEGIN
        SELECT TOP 1 @UserId=AssigneeUserId, @AssigneeName=AssigneeName, @last=SeqNo
        FROM dbo.Finance_TaxonomyAssignee WHERE TaxonomyId=@TaxonomyId AND IsActive=1 AND AssigneeUserId IS NOT NULL AND SeqNo > @last ORDER BY SeqNo;
        IF @UserId IS NULL
            SELECT TOP 1 @UserId=AssigneeUserId, @AssigneeName=AssigneeName, @last=SeqNo
            FROM dbo.Finance_TaxonomyAssignee WHERE TaxonomyId=@TaxonomyId AND IsActive=1 AND AssigneeUserId IS NOT NULL ORDER BY SeqNo;
    END

    IF EXISTS (SELECT 1 FROM dbo.Finance_TaxonomyAssignTracker WHERE TaxonomyId=@TaxonomyId)
        UPDATE dbo.Finance_TaxonomyAssignTracker SET LastSeqNo=@last WHERE TaxonomyId=@TaxonomyId;
    ELSE
        INSERT INTO dbo.Finance_TaxonomyAssignTracker (TaxonomyId, LastSeqNo) VALUES (@TaxonomyId, @last);
END
GO
