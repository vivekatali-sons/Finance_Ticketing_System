/* =============================================================================
   2026-06-29  usp_WorkOrder_MyCounts  (punch-list #4)
   Open ticket + open task counts for the logged-in user, for the sidebar badges
   beside "Assigned to Me" (tickets) and "My Assigned Tasks".
   - Tickets: w.TECHNICIANID = the user's technician id (resolved by email, the SAME
     mapping usp_WorkOrder_List uses for @AssignedToMe), status In Progress(1)/On Hold(2).
   - Tasks: Finance_TicketTasks.AssignedToUserId = @UserId, not Completed.
   Read-only; additive (new SP).
   ============================================================================= */
CREATE OR ALTER PROCEDURE dbo.usp_WorkOrder_MyCounts
    @UserId BIGINT
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @MyTechId BIGINT;
    SELECT @MyTechId = t.TECHNICIANID
    FROM dbo.Technicians t
    JOIN dbo.Users u ON LOWER(LTRIM(RTRIM(t.Emp_EmailID))) = LOWER(LTRIM(RTRIM(u.Email)))
    WHERE u.UserId = @UserId AND ISNULL(t.ISDELETED, 0) = 0;

    SELECT
        AssignedTickets = (
            SELECT COUNT(*) FROM dbo.WorkOrder w
            WHERE @MyTechId IS NOT NULL
              AND w.TECHNICIANID = @MyTechId
              AND w.STATUSID IN (1, 2)            -- In Progress + On Hold (the active workload)
        ),
        AssignedTasks = (
            SELECT COUNT(*) FROM dbo.Finance_TicketTasks k
            WHERE k.AssignedToUserId = @UserId
              AND k.Status <> 'Completed'
        ),
        -- Unassigned triage queue (global; the leaf is permission-gated to triagers).
        -- Mirrors usp_WorkOrder_ListUnassigned's filter exactly.
        Unassigned = (
            SELECT COUNT(*) FROM dbo.WorkOrder w
            WHERE w.STATUSID = 600 AND w.FinanceTaxonomyId IS NULL
        ),
        -- Pending ticket approvals awaiting THIS user (current stage only) — mirrors
        -- usp_Approval_ListPendingForUser.
        PendingApprovals = (
            SELECT COUNT(*) FROM dbo.WO_approvals a
            WHERE a.ApproverID = @UserId AND a.Status = 'Pending' AND ISNULL(a.IsActive, 1) = 1
              AND NOT EXISTS (SELECT 1 FROM dbo.WO_approvals a2
                              WHERE a2.WOID = a.WOID AND a2.Status = 'Pending' AND a2.Approval_stage < a.Approval_stage)
        );
END
