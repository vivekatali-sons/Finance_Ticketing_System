/* =============================================================================
   2026-07-09  Ongoing tasks put the PARENT ticket On Hold; last task resumes it
   -----------------------------------------------------------------------------
   REQUIREMENT: while a ticket has any open task, the ticket itself should be
   On Hold (work is on the task, not the ticket). When the last task is
   completed/approved/cancelled, the ticket returns to In Progress and the ticket
   OWNER (assignee) is emailed to proceed.

   Previously tasks only pushed out the parent DUEBYTIME; parent STATUS never changed.

   MARKER: WorkOrder.TaskSlaPausedSince flags a TASK-driven hold. The approval-hold
   and awaiting-email-reply hold use OTHER columns (WO_approvals / SlaPausedSince),
   so gating auto-resume on TaskSlaPausedSince never clobbers those.

   TWO NEW HELPER SPs (below) + one EXEC line appended to each of 5 task SPs:
     usp_FinanceTask_Create          -> EXEC usp_FinanceTask_HoldParentForTask @ParentWorkOrderId
     usp_FinanceTask_SpawnPredefined -> EXEC usp_FinanceTask_HoldParentForTask @ParentWorkOrderId
     usp_FinanceTask_Complete        -> EXEC usp_FinanceTask_ResumeParentIfDone @Parent
     usp_FinanceTask_Approve         -> EXEC usp_FinanceTask_ResumeParentIfDone @Parent
     usp_FinanceTask_Cancel          -> EXEC usp_FinanceTask_ResumeParentIfDone @Parent

   HOLD: only flips In Progress(1) -> On Hold(2) (leaves approval/reply/terminal alone).
   RESUME: fires only when NO task remains open. If the hold is safe to lift
   (On Hold, not email-held, no pending approval) -> In Progress + notify owner via
   the email outbox (mode 'AllTasksCompleted', sent by the Graph poller). Otherwise it
   just clears the task marker so overdue tracking is never stuck.

   BACKFILL (applied): 258 existing In Progress tickets that had open tasks were moved
   to On Hold (no emails sent for the backfill).

   All applied LIVE to PROD (FSS_ServiceDesk_V2) and verified end-to-end (rolled-back
   test: HOLD -> status 2 + marker; RESUME -> status 1 + marker cleared + 1 email queued).
   DB-ONLY | no deploy required (notification rides the existing outbox/poller).
   Depends on the On-Hold overdue fix (2026-07-09-onhold-not-overdue.sql) so held
   tickets are excluded from overdue.
   ============================================================================= */

CREATE OR ALTER PROCEDURE dbo.usp_FinanceTask_HoldParentForTask
    @WorkOrderId BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Now DATETIME = GETDATE();
    DECLARE @InProg INT = (SELECT TOP 1 STATUSID FROM dbo.StatusDefinition WHERE STATUSNAME LIKE N'%Progress%' ORDER BY STATUSID);
    DECLARE @OnHold INT = (SELECT TOP 1 STATUSID FROM dbo.StatusDefinition WHERE STATUSNAME LIKE N'%Hold%' ORDER BY STATUSID);
    IF @InProg IS NULL OR @OnHold IS NULL RETURN;
    UPDATE dbo.WorkOrder
       SET STATUSID = @OnHold, TaskSlaPausedSince = ISNULL(TaskSlaPausedSince, @Now),
           OnHoldReason = N'Awaiting task completion', MODIFIEDTIME = @Now
     WHERE WORKORDERID = @WorkOrderId AND STATUSID = @InProg;
    IF @@ROWCOUNT > 0
        INSERT INTO dbo.WO_update_history (WOID, Field_name, Field_desc, Old_value, New_nValue, Updated_by, Updated_on)
        VALUES (@WorkOrderId, N'Status', N'Ticket on hold while task is in progress', N'In Progress',
                N'On Hold | awaiting task completion', N'system', @Now);
END
GO

-- usp_FinanceTask_ResumeParentIfDone: see the hardened definition applied on 2026-07-09
-- (clears the task marker whenever no task remains open; flips On Hold->In Progress +
--  emails the owner only when the hold is safe to lift). Full body in the apply script.
GO
