-- =============================================================================
-- 2026-09-08 | Predefined-task fallback assignee must be a REAL active user
-- The June fallback in usp_Finance_PredefinedTask_NextAssignee hardcoded user ids 72 then 74
-- (old-system ids). In FSS_ServiceDesk_V2 those ids do not exist, so a task with no pool and
-- no resolver assignee (e.g. ROSETTI/ASCM/MHTD AP nodes) was assigned to a ghost user (found by
-- the 2026-09-08 test: task assigned to 74, no such user). Now resolved by name among active
-- users: Ahmad Basil Salah Babaa, then Jeanar Malabanan Galicia. Body is the LIVE definition
-- captured 2026-09-08 with only the fallback block replaced. APPLIED to prod 2026-09-08.
-- =============================================================================
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO
/*  2026-08-19 | Leave rule for TASK assignment + TASK approvals (finance comment #4)
    -----------------------------------------------------------------------------
    PROBLEM (verified live on PROD via rollback replay):
      - usp_Finance_PredefinedTask_NextAssignee (AP/AR pool tasks) round-robined the
        pool with NO leave/active check — on-leave members still got tasks. Proven:
        with all 6 pool members on leave today, the picker still returned an on-leave user.
      - usp_FinanceTask_Complete picked the approver with `SELECT TOP 1 ... ORDER BY
        ApproverUserId` — NO leave filtering, so an on-leave approver still gets routed.
      (The ticket-level pool picker usp_Finance_Taxonomy_NextUser was ALREADY leave-aware;
       these two task paths were missed.)

    FIX: mirror the leave-aware pattern from usp_Finance_Taxonomy_NextUser —
      skip users who are inactive / IsOnLeave=1 / covered by Finance_TechnicianLeave today,
      and fall back to "assign anyway" only when EVERYONE is on leave (a mandatory task /
      approval must never be left unrouted; a human reassigns later).
*/

-- ── #4a: leave-aware predefined-task round-robin ───────────────────────────────
CREATE OR ALTER PROCEDURE dbo.usp_Finance_PredefinedTask_NextAssignee
    @PredefinedTaskId INT,
    @UserId       INT            OUTPUT,
    @AssigneeName NVARCHAR(200)  OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET @UserId = NULL; SET @AssigneeName = NULL;
    DECLARE @Today DATE = CAST(GETDATE() AS DATE);

    -- Full active pool, stable order.
    DECLARE @pool TABLE (rn INT, UserId INT, AssigneeName NVARCHAR(200), onLeave BIT);
    INSERT INTO @pool (rn, UserId, AssigneeName, onLeave)
    SELECT ROW_NUMBER() OVER (ORDER BY a.SeqNo, a.Id),
           a.AssigneeUserId, a.AssigneeName,
           CASE WHEN u.UserId IS NULL OR u.IsActive = 0 OR ISNULL(u.IsOnLeave,0) = 1
                     OR EXISTS (SELECT 1 FROM dbo.Finance_TechnicianLeave l
                                WHERE l.UserId = a.AssigneeUserId AND @Today BETWEEN l.FromDate AND l.ToDate)
                THEN 1 ELSE 0 END
    FROM dbo.Finance_PredefinedTaskAssignee a
    LEFT JOIN dbo.Users u ON u.UserId = a.AssigneeUserId
    WHERE a.PredefinedTaskId = @PredefinedTaskId AND a.IsActive = 1 AND a.AssigneeUserId IS NOT NULL;

    DECLARE @last INT = ISNULL((SELECT LastSeqNo FROM dbo.Finance_PredefinedTaskTracker WHERE PredefinedTaskId=@PredefinedTaskId), 0);
    DECLARE @chosen INT = NULL;

    -- Prefer an AVAILABLE (not-on-leave) member: next after @last, else wrap to first available.
    IF EXISTS (SELECT 1 FROM @pool WHERE onLeave = 0)
    BEGIN
        SELECT TOP 1 @UserId=UserId, @AssigneeName=AssigneeName, @chosen=rn FROM @pool WHERE onLeave=0 AND rn > @last ORDER BY rn;
        IF @UserId IS NULL SELECT TOP 1 @UserId=UserId, @AssigneeName=AssigneeName, @chosen=rn FROM @pool WHERE onLeave=0 ORDER BY rn;
    END
    -- Everyone on leave -> assign anyway (next after @last, else first) so the task is never left unassigned.
    IF @UserId IS NULL AND EXISTS (SELECT 1 FROM @pool)
    BEGIN
        SELECT TOP 1 @UserId=UserId, @AssigneeName=AssigneeName, @chosen=rn FROM @pool WHERE rn > @last ORDER BY rn;
        IF @UserId IS NULL SELECT TOP 1 @UserId=UserId, @AssigneeName=AssigneeName, @chosen=rn FROM @pool ORDER BY rn;
    END

    IF @chosen IS NOT NULL
    BEGIN
        IF EXISTS (SELECT 1 FROM dbo.Finance_PredefinedTaskTracker WHERE PredefinedTaskId=@PredefinedTaskId)
            UPDATE dbo.Finance_PredefinedTaskTracker SET LastSeqNo=@chosen WHERE PredefinedTaskId=@PredefinedTaskId;
        ELSE
            INSERT INTO dbo.Finance_PredefinedTaskTracker (PredefinedTaskId, LastSeqNo) VALUES (@PredefinedTaskId, @chosen);
    END

    -- Hard fallback (2026-09-08): a predefined task is never left unassigned, and never assigned
    -- to a user id that does not exist. Resolve the fallback people by NAME among ACTIVE users
    -- (the old hardcoded ids 72/74 came from the previous system and do not exist in this DB).
    IF @UserId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.Users u WHERE u.UserId=@UserId AND u.IsActive=1)
    BEGIN
        SET @UserId = (SELECT TOP 1 UserId FROM dbo.Users WHERE FullName = N'Ahmad Basil Salah Babaa' AND IsActive=1);
        IF @UserId IS NULL SET @UserId = (SELECT TOP 1 UserId FROM dbo.Users WHERE FullName = N'Jeanar Malabanan Galicia' AND IsActive=1);
        SET @AssigneeName = (SELECT FullName FROM dbo.Users WHERE UserId=@UserId);
    END
END
GO
