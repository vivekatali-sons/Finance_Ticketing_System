/* =============================================================================
   2026-07-08  Ticket-level approval REJECTED -> ticket back to In Progress
   -----------------------------------------------------------------------------
   "Send for Approval" (WO_approvals) parks the ticket On Hold. Previously, on
   APPROVE-all the app layer resumed it to In Progress (usp_Approval_ResumeAfterApproval)
   but on REJECT nothing changed the status, so the ticket stayed On Hold forever.
   Requirement: on rejection, move the ticket straight back to In Progress.
   Tasks are intentionally NOT touched.
   This lives inside usp_Approval_UpdateStatus (the SP the backend already calls on
   every decision) so it takes effect with NO backend redeploy. Result contract
   unchanged (still returns ApprovalResult).
   ============================================================================= */
SET NOCOUNT ON;
GO

CREATE OR ALTER PROCEDURE [dbo].[usp_Approval_UpdateStatus]
    @ApprovalId BIGINT,
    @Status NVARCHAR(50),
    @Comments NVARCHAR(MAX) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @WorkOrderId BIGINT, @CurrentSequence INT, @NextPendingCount INT, @ApproverName NVARCHAR(500);

    SELECT @WorkOrderId = WOID, @CurrentSequence = Approval_stage, @ApproverName = ApproverName
    FROM dbo.WO_approvals WHERE SLNO = @ApprovalId;

    UPDATE dbo.WO_approvals
    SET Status = @Status, Approver_remarks = @Comments, Approve_date = GETDATE()
    WHERE SLNO = @ApprovalId;

    INSERT INTO dbo.WO_update_history (WOID, Field_name, Field_desc, Old_value, New_nValue, Updated_by, Updated_on)
    VALUES (@WorkOrderId,
            CASE WHEN @Status = 'Rejected' THEN N'Approval Rejected' ELSE N'Approval Approved' END,
            N'Ticket approval decision', NULL,
            LEFT(N'Ticket ' + LOWER(@Status) + N' by ' + ISNULL(@ApproverName, N'?') + N' (stage ' + CAST(@CurrentSequence AS NVARCHAR(10)) + N')'
                 + ISNULL(N' | ' + NULLIF(LTRIM(RTRIM(@Comments)), N''), N''), 300),
            N'system', GETDATE());

    -- NEW: on rejection, take the ticket straight back to In Progress (it was parked
    -- On Hold when it was sent for approval). Tasks are left exactly as they are.
    IF @Status = 'Rejected'
    BEGIN
        DECLARE @InProg INT = (SELECT TOP 1 STATUSID FROM dbo.StatusDefinition WHERE STATUSNAME LIKE '%Progress%' ORDER BY STATUSID);
        DECLARE @OnHold  INT = (SELECT TOP 1 STATUSID FROM dbo.StatusDefinition WHERE STATUSNAME LIKE '%Hold%' ORDER BY STATUSID);
        UPDATE dbo.WorkOrder
           SET STATUSID = @InProg
         WHERE WORKORDERID = @WorkOrderId AND STATUSID = @OnHold;
        IF @@ROWCOUNT > 0
            INSERT INTO dbo.WO_update_history (WOID, Field_name, Field_desc, Old_value, New_nValue, Updated_by, Updated_on)
            VALUES (@WorkOrderId, N'Status Changed', N'Approval rejected', N'On Hold',
                    N'Approval rejected — ticket moved back to In Progress', N'system', GETDATE());
    END

    SELECT @NextPendingCount = COUNT(*) FROM dbo.WO_approvals
    WHERE WOID = @WorkOrderId AND Status = 'Pending' AND IsActive = 1;

    SELECT @ApprovalId AS ApprovalId, @WorkOrderId AS WorkOrderId, @Status AS Status,
           @NextPendingCount AS RemainingApprovals,
           CASE WHEN @Status = 'Rejected' THEN 'Rejected'
                WHEN @NextPendingCount = 0 AND @Status = 'Approved' THEN 'AllApproved'
                ELSE 'PendingMore' END AS ApprovalResult;
END
GO
