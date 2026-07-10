/* =============================================================================
   2026-06-29  Assignee resolution decoupled from Change Status  (punch-list #6)
   PROBLEM: the resolution button is gated on tickets.add_resolution (already granted
   to Assignee), but the SAVE posts to /workorders/{id}/status, which the backend gates
   on tickets.change_status. So removing change-status from an assignee also killed
   resolution-save. FIX: a dedicated resolve path gated on tickets.add_resolution.

   usp_WorkOrder_Resolve: saves the resolution and marks the ticket Completed by
   delegating to usp_WorkOrder_UpdateStatus (which already enforces the "no open tasks"
   gate (THROW 50040), sets COMPLETEDTIME, and writes history). No logic duplicated and
   the status-transition matrix is intentionally bypassed (the assignee resolves their
   own work without Change Status).

   No permission change: tickets.add_resolution is already granted to Admin(1)/Manager(3)/
   Assignee(4)/Supervisor(7).
   ============================================================================= */
CREATE OR ALTER PROCEDURE dbo.usp_WorkOrder_Resolve
    @WorkOrderId BIGINT,
    @Resolution  NVARCHAR(MAX),
    @ModifiedBy  BIGINT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @CompletedStatusId BIGINT = (SELECT TOP 1 STATUSID FROM dbo.StatusDefinition WHERE STATUSNAME = N'Completed');
    IF @CompletedStatusId IS NULL THROW 50043, 'No Completed status configured.', 1;

    EXEC dbo.usp_WorkOrder_UpdateStatus
         @WorkOrderId = @WorkOrderId,
         @StatusId    = @CompletedStatusId,
         @Resolution  = @Resolution,
         @ModifiedBy  = @ModifiedBy;
END
