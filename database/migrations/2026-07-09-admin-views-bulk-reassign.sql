/* =============================================================================
   2026-07-09/10  Admin "All Tasks" / "All Approvals" split + bulk reassign
   -----------------------------------------------------------------------------
   WHY: Admins were seeing EVERY task/approval inside the personal "My Tasks" and
   "My Approvals" pages (and their sidebar badges), which conflated their own work
   with the whole org's. Personal pages are now personal for everyone; admins get
   SEPARATE org-wide views with a "who is it assigned to / pending on" column and
   bulk reassign.

   1) SCOPE: personal endpoints are own-only; only the new admin endpoints see all.
      - usp_FinanceTask_ListByAssignee : + @ScopeAll BIT = 0. The internal
        `@amAdmin` role check no longer widens the WHERE; it is now
        `WHERE (@ScopeAll=1 OR t.AssignedToUserId=@UserId)`.
        /tasks/mine passes 0 (own) | /tasks/all passes 1 (all).
      - usp_Approval_ListPendingForUser : + @ScopeAll BIT = 0, same pattern
        `WHERE (@ScopeAll=1 OR a.ApproverID=@UserId)`.
        /approvals/pending passes 0 | /approvals/pending-all passes 1.
      - usp_FinanceTask_ListPendingApproval : unchanged (already had @IsAdmin);
        the PERSONAL controller now passes false, the admin endpoint passes true.
      - usp_WorkOrder_MyCounts : AssignedTasks + PendingApprovals are now OWN-ONLY,
        and two new columns were added for the admin sidebar badges:
          AllOpenTasks        = all 'In Progress' tasks         (0 for non-admins)
          AllPendingApprovals = all pending ticket + task approvals (0 for non-admins)

   2) NEW SPs (approver reassign, used by the admin bulk "reassign approver"):
      - usp_FinanceTask_ReassignApprover(@TaskId, @NewApproverUserId, @ModifiedBy, @Reason)
          Only when the task is 'Awaiting Approval'. Updates Finance_TicketTasks.ApproverUserId,
          replaces the Finance_TaskApprover set, writes a timeline row.
      - usp_Approval_ReassignApprover(@ApprovalId, @NewApproverUserId, @ModifiedBy, @Reason)
          Only when WO_approvals.Status='Pending'. Updates ApproverID/ApproverName/
          Approver_email, writes a timeline row.

   Bulk reassign itself LOOPS the existing, proven single-item SPs in the service/
   controller (same shape as WorkOrderService.TriageAssignBulkAsync), round-robining
   the admin's manually chosen target(s) across the selected items. No new bulk SPs.

   VERIFIED (2026-07-10, against PROD via the running API + rolled-back transactions):
     - ListByAssignee(admin 1003): own=1 vs all=393/410
     - MyCounts(admin): own AssignedTasks/PendingApprovals + AllOpenTasks=292, AllPendingApprovals=41
     - /tasks/all, /approvals/pending-all => 200 for Admin, 403 for non-admin
     - bulk endpoints => 400 on empty payload, 403 for non-admin
     - usp_FinanceTask_Reassign / usp_WorkOrder_AssignConsultant /
       usp_FinanceTask_ReassignApprover / usp_Approval_ReassignApprover all exercised
       inside a ROLLED-BACK transaction (no prod change, no notification emails).

   NOTE: ticket reassign fires assignment notification emails to the new (and old)
   technician via WorkOrderService.AssignConsultantAsync — a bulk reassign of N tickets
   sends N notifications. Intentional, but worth knowing before a large bulk action.

   All SP changes applied LIVE to PROD (FSS_ServiceDesk_V2). The paired C# + frontend
   ship with the deployment bundle.
   ============================================================================= */

-- usp_FinanceTask_ReassignApprover ------------------------------------------------
CREATE OR ALTER PROCEDURE dbo.usp_FinanceTask_ReassignApprover
    @TaskId BIGINT, @NewApproverUserId INT, @ModifiedBy INT = NULL, @Reason NVARCHAR(500) = NULL
AS BEGIN
    SET NOCOUNT ON;
    DECLARE @Parent BIGINT, @Status NVARCHAR(30), @OldApprover INT;
    SELECT @Parent=ParentWorkOrderId, @Status=Status, @OldApprover=ApproverUserId FROM dbo.Finance_TicketTasks WHERE TaskId=@TaskId;
    IF @Parent IS NULL THROW 50030,'Task not found.',1;
    IF @Status <> N'Awaiting Approval' THROW 50034,'Task is not awaiting approval.',1;
    IF NOT EXISTS (SELECT 1 FROM dbo.Users WHERE UserId=@NewApproverUserId AND IsActive=1) THROW 50031,'New approver not found or inactive.',1;
    DECLARE @Now DATETIME=GETDATE();
    DECLARE @newName NVARCHAR(200)=(SELECT FullName FROM dbo.Users WHERE UserId=@NewApproverUserId);
    DECLARE @oldName NVARCHAR(200)=(SELECT FullName FROM dbo.Users WHERE UserId=@OldApprover);
    UPDATE dbo.Finance_TicketTasks SET ApproverUserId=@NewApproverUserId, ModifiedDate=@Now WHERE TaskId=@TaskId;
    DELETE FROM dbo.Finance_TaskApprover WHERE TaskId=@TaskId;
    INSERT INTO dbo.Finance_TaskApprover (TaskId, ApproverUserId) VALUES (@TaskId, @NewApproverUserId);
    INSERT INTO dbo.WO_update_history (WOID,Field_name,Field_desc,Old_value,New_nValue,Updated_by,Updated_on)
    VALUES (@Parent,N'Approver Reassigned',N'Task approver reassigned',ISNULL(@oldName,N'?'),LEFT(ISNULL(@newName,N'?')+ISNULL(N' | '+@Reason,N''),300),CONVERT(VARCHAR(50),ISNULL(@ModifiedBy,0)),@Now);
    SELECT CAST(1 AS BIT) AS Success;
END
GO

-- usp_Approval_ReassignApprover --------------------------------------------------
CREATE OR ALTER PROCEDURE dbo.usp_Approval_ReassignApprover
    @ApprovalId BIGINT, @NewApproverUserId INT, @ModifiedBy INT = NULL, @Reason NVARCHAR(500) = NULL
AS BEGIN
    SET NOCOUNT ON;
    DECLARE @WOID BIGINT, @Status NVARCHAR(30), @OldName NVARCHAR(200);
    SELECT @WOID=WOID, @Status=Status, @OldName=ApproverName FROM dbo.WO_approvals WHERE SLNO=@ApprovalId;
    IF @WOID IS NULL THROW 50030,'Approval not found.',1;
    IF @Status <> 'Pending' THROW 50034,'Approval is not pending.',1;
    IF NOT EXISTS (SELECT 1 FROM dbo.Users WHERE UserId=@NewApproverUserId AND IsActive=1) THROW 50031,'New approver not found or inactive.',1;
    DECLARE @Now DATETIME=GETDATE();
    DECLARE @newName NVARCHAR(200)=(SELECT FullName FROM dbo.Users WHERE UserId=@NewApproverUserId);
    DECLARE @newEmail NVARCHAR(200)=(SELECT Email FROM dbo.Users WHERE UserId=@NewApproverUserId);
    UPDATE dbo.WO_approvals SET ApproverID=@NewApproverUserId, ApproverName=@newName, Approver_email=@newEmail WHERE SLNO=@ApprovalId;
    INSERT INTO dbo.WO_update_history (WOID,Field_name,Field_desc,Old_value,New_nValue,Updated_by,Updated_on)
    VALUES (@WOID,N'Approver Reassigned',N'Ticket approver reassigned',ISNULL(@OldName,N'?'),LEFT(ISNULL(@newName,N'?')+ISNULL(N' | '+@Reason,N''),300),CONVERT(VARCHAR(50),ISNULL(@ModifiedBy,0)),@Now);
    SELECT CAST(1 AS BIT) AS Success;
END
GO

-- The @ScopeAll edits to usp_FinanceTask_ListByAssignee / usp_Approval_ListPendingForUser
-- and the MyCounts rewrite were applied in place; see the apply script + the header notes.
