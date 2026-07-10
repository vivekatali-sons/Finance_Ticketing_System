/* =============================================================================
   2026-07-07  Cancelling a ticket auto-cancels its associated tasks.
   Helper usp_FinanceTask_CancelAllForTicket cancels EVERY non-closed task on the
   ticket (including mandatory ones - the whole ticket is being cancelled). It is
   called from both cancel paths:
     - usp_WorkOrder_UpdateStatus       (Change Status -> Cancelled)   [injected]
     - usp_WorkOrder_CancelUnassigned   (Unassigned -> Cancelled)       [injected]
   (The per-task usp_FinanceTask_Cancel still refuses mandatory tasks for manual
   single-task cancellation; only a full ticket-cancel overrides that.)
   ============================================================================= */
CREATE OR ALTER PROCEDURE dbo.usp_FinanceTask_CancelAllForTicket
    @WorkOrderId BIGINT,
    @ModifiedBy  BIGINT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE dbo.Finance_TicketTasks
       SET Status = N'Cancelled',
           AwaitingApprovalSince = NULL,
           OnHoldSince = NULL,
           EmailHoldSince = NULL,
           ModifiedDate = GETDATE()
     WHERE ParentWorkOrderId = @WorkOrderId
       AND Status NOT IN (N'Completed', N'Cancelled');

    IF @@ROWCOUNT > 0
        INSERT INTO dbo.WO_update_history (WOID, Field_name, Field_desc, Old_value, New_nValue, Updated_by, Updated_on)
        VALUES (@WorkOrderId, N'Task Cancelled', N'Auto-cancel on ticket cancel', NULL,
                N'All open tasks auto-cancelled because the ticket was cancelled',
                CONVERT(VARCHAR(50), @ModifiedBy), GETDATE());
END
GO

/* -----------------------------------------------------------------------------
   Applied to PROD as surgical injections (each inserted immediately before the
   final `SELECT @@ROWCOUNT AS RowsAffected;`, then CREATE OR ALTER of the SP):

   usp_WorkOrder_UpdateStatus  (Change Status -> Cancelled):
       IF @StatusId = @CancelledStatusId
           EXEC dbo.usp_FinanceTask_CancelAllForTicket @WorkOrderId, @ModifiedBy;

   usp_WorkOrder_CancelUnassigned  (Unassigned -> Cancelled 602):
       EXEC dbo.usp_FinanceTask_CancelAllForTicket @WorkOrderId, @ActorUserId;

   On a fresh environment, re-apply these two lines into the current live SP bodies.
   ----------------------------------------------------------------------------- */
