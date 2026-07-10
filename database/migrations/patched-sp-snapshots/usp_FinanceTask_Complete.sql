-- ============================================================================
-- Clearer task/approval audit trail in WO_update_history (ticket + task timeline):
--   * usp_FinanceTask_Complete  — when a REJECTED task is re-completed, log a
--     distinct 'Task Resubmitted' event (not another 'Task Completed'), so the
--     timeline reads: Completed -> Rejected -> Resubmitted -> Approved.
--   * usp_FinanceTask_Approve   — include the approver's remark in the
--     'Task Approved' note (reject already includes its reason).
-- All SLA pause/resume + status logic preserved verbatim.
-- ============================================================================

CREATE OR ALTER PROCEDURE dbo.usp_FinanceTask_Complete
    @TaskId BIGINT, @UserId INT, @Remarks NVARCHAR(1000) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Assigned INT, @ReqAppr BIT, @Parent BIGINT, @Title NVARCHAR(500), @Status NVARCHAR(30), @FinTax BIGINT, @PriorApprStatus NVARCHAR(20);
    SELECT @Assigned=AssignedToUserId, @ReqAppr=RequiresApproval, @Parent=ParentWorkOrderId, @Title=Title, @Status=Status, @FinTax=FinanceTaxonomyId, @PriorApprStatus=ApprovalStatus
    FROM dbo.Finance_TicketTasks WHERE TaskId=@TaskId;
    IF @Assigned IS NULL THROW 50030,'Task not found.',1;
    IF @UserId <> @Assigned THROW 50032,'Only the assigned user can complete this task.',1;
    IF @Status IN (N'Completed', N'Cancelled') THROW 50034,'Task is already closed.',1;

    DECLARE @who NVARCHAR(200)=(SELECT FullName FROM dbo.Users WHERE UserId=@UserId);
    DECLARE @RemarkSuffix NVARCHAR(520) = ISNULL(N' | Remarks: ' + NULLIF(LTRIM(RTRIM(@Remarks)), N''), N'');
    -- A rejected task being completed again is a RESUBMISSION.
    DECLARE @IsResubmit BIT = CASE WHEN @PriorApprStatus = N'Rejected' THEN 1 ELSE 0 END;

    IF @ReqAppr=1
    BEGIN
        DECLARE @approver INT = (SELECT TOP 1 ta.ApproverUserId FROM dbo.Finance_TaxonomyApprover ta WHERE ta.TaxonomyId = @FinTax AND ta.IsActive = 1);
        IF @approver IS NULL
            SET @approver = (SELECT TOP 1 sa.ApproverUserId FROM dbo.Finance_SectionApprover sa JOIN dbo.Finance_Taxonomy ft ON ft.SectionId = sa.SectionId WHERE ft.TaxonomyId = @FinTax AND sa.IsActive = 1);
        IF @approver IS NULL
        BEGIN
            DECLARE @ahmad INT=(SELECT TOP 1 UserId FROM dbo.Users WHERE FullName=N'Ahmad Basil Salah Babaa' AND IsActive=1);
            DECLARE @jeanar INT=(SELECT TOP 1 UserId FROM dbo.Users WHERE FullName=N'Jeanar Malabanan Galicia' AND IsActive=1);
            SET @approver = ISNULL(CASE WHEN @TaskId % 2 = 0 THEN @ahmad ELSE @jeanar END, ISNULL(@ahmad,@jeanar));
        END
        UPDATE dbo.Finance_TicketTasks
        SET Status=N'Awaiting Approval', ApprovalStatus=N'Pending', ApproverUserId=@approver,
            AwaitingApprovalSince=GETDATE(), CompletionRemarks=@Remarks, ModifiedDate=GETDATE()
        WHERE TaskId=@TaskId;
        DECLARE @apprName NVARCHAR(200)=(SELECT FullName FROM dbo.Users WHERE UserId=@approver);
        INSERT INTO dbo.WO_update_history (WOID, Field_name, Field_desc, Old_value, New_nValue, Updated_by, Updated_on)
        VALUES (@Parent,
                CASE WHEN @IsResubmit=1 THEN N'Task Resubmitted' ELSE N'Task Completed' END,
                CASE WHEN @IsResubmit=1 THEN N'Task resubmitted for approval' ELSE N'Task awaiting approval' END,
                NULL,
                LEFT(CASE WHEN @IsResubmit=1
                          THEN N'Task "'+@Title+N'" resubmitted by '+ISNULL(@who,N'?')+N' | awaiting approval ('+ISNULL(@apprName,N'?')+N')'+@RemarkSuffix
                          ELSE N'Task "'+@Title+N'" completed by '+ISNULL(@who,N'?')+N' | awaiting approval ('+ISNULL(@apprName,N'?')+N')'+@RemarkSuffix END,300),
                CONVERT(VARCHAR(50),@UserId), GETDATE());
        INSERT INTO dbo.WO_update_history (WOID, Field_name, Field_desc, Old_value, New_nValue, Updated_by, Updated_on)
        VALUES (@Parent, N'SLA Paused', N'SLA paused pending approval', NULL,
                LEFT(N'SLA paused while "'+@Title+N'" awaits approval',300),
                CONVERT(VARCHAR(50),@UserId), GETDATE());
    END
    ELSE
    BEGIN
        UPDATE dbo.Finance_TicketTasks SET Status=N'Completed', CompletedDate=GETDATE(), CompletionRemarks=@Remarks, ModifiedDate=GETDATE() WHERE TaskId=@TaskId;
        INSERT INTO dbo.WO_update_history (WOID, Field_name, Field_desc, Old_value, New_nValue, Updated_by, Updated_on)
        VALUES (@Parent, N'Task Completed', N'Task completed', NULL,
                LEFT(N'Task "'+@Title+N'" completed by '+ISNULL(@who,N'?')+@RemarkSuffix,300),
                CONVERT(VARCHAR(50),@UserId), GETDATE());
    END
END