/* =============================================================================
   2026-07-08  Fix sidebar badge counts (usp_WorkOrder_MyCounts)
   -----------------------------------------------------------------------------
   1) AssignedTasks counted Status <> 'Completed', so CANCELLED (and On Hold /
      Awaiting Approval) tasks inflated the "My Assigned Tasks" badge. Now counts
      only ACTIVE tasks (Status = 'In Progress').
   2) PendingApprovals counted ONLY ticket-level WO_approvals, so users whose
      approvals are TASK-level (the common case, e.g. Jeanar with 8 tasks Awaiting
      Approval) saw 0. Now it also counts task-level pending approvals, mirroring
      usp_FinanceTask_ListPendingApproval exactly, so the badge == the My Approvals list.
   ============================================================================= */
SET NOCOUNT ON;
GO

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
              AND w.STATUSID IN (1, 2)            -- In Progress + On Hold (the active ticket workload)
        ),
        -- Active tasks only. Excludes Completed AND Cancelled (and On Hold / Awaiting
        -- Approval), so cancelled tasks no longer inflate the badge.
        AssignedTasks = (
            SELECT COUNT(*) FROM dbo.Finance_TicketTasks k
            WHERE k.AssignedToUserId = @UserId
              AND k.Status = N'In Progress'
        ),
        Unassigned = (
            SELECT COUNT(*) FROM dbo.WorkOrder w
            WHERE w.STATUSID = 600 AND w.FinanceTaxonomyId IS NULL
        ),
        -- BOTH ticket-level (Send for Approval, current stage) AND task-level approvals
        -- awaiting this user — so the badge matches the My Approvals page.
        PendingApprovals = (
            (SELECT COUNT(*) FROM dbo.WO_approvals a
             WHERE a.ApproverID = @UserId AND a.Status = 'Pending' AND ISNULL(a.IsActive, 1) = 1
               AND NOT EXISTS (SELECT 1 FROM dbo.WO_approvals a2
                               WHERE a2.WOID = a.WOID AND a2.Status = 'Pending' AND a2.Approval_stage < a.Approval_stage))
          + (SELECT COUNT(*) FROM dbo.Finance_TicketTasks t
             WHERE t.Status = N'Awaiting Approval'
               AND (EXISTS (SELECT 1 FROM dbo.Finance_TaskApprover ta WHERE ta.TaskId = t.TaskId AND ta.ApproverUserId = @UserId)
                    OR (NOT EXISTS (SELECT 1 FROM dbo.Finance_TaskApprover ta2 WHERE ta2.TaskId = t.TaskId) AND t.ApproverUserId = @UserId)))
        );
END
GO
