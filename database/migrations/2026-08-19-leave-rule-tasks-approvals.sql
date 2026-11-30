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

    -- Hard fallback (empty pool) — unchanged behaviour.
    IF @UserId IS NULL
    BEGIN
        SET @UserId = 72;  -- Ahmad Basil Salah Babaa
        IF NOT EXISTS (SELECT 1 FROM dbo.Users WHERE UserId=@UserId AND IsActive=1) SET @UserId = 74; -- Jeanar
        IF @AssigneeName IS NULL SET @AssigneeName = (SELECT FullName FROM dbo.Users WHERE UserId=@UserId);
    END
END
GO

-- ── #4b: leave-aware approver pick inside usp_FinanceTask_Complete ─────────────
--    Full body reproduced from the live definition; only the @approver selection changed.
CREATE OR ALTER PROCEDURE dbo.usp_FinanceTask_Complete
    @TaskId BIGINT, @UserId INT, @Remarks NVARCHAR(1000) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Assigned INT, @ReqAppr BIT, @Parent BIGINT, @Title NVARCHAR(500), @Status NVARCHAR(30), @FinTax BIGINT, @PriorApprStatus NVARCHAR(20), @AttReq BIT;
    SELECT @Assigned=AssignedToUserId, @ReqAppr=RequiresApproval, @Parent=ParentWorkOrderId, @Title=Title, @Status=Status, @FinTax=FinanceTaxonomyId, @PriorApprStatus=ApprovalStatus, @AttReq=ISNULL(AttachmentsRequired,0)
    FROM dbo.Finance_TicketTasks WHERE TaskId=@TaskId;
    IF @Assigned IS NULL THROW 50030,'Task not found.',1;
    IF @UserId <> @Assigned THROW 50032,'Only the assigned user can complete this task.',1;
    IF @Status IN (N'Completed', N'Cancelled') THROW 50034,'Task is already closed.',1;

    IF @AttReq = 1 AND NOT EXISTS (SELECT 1 FROM dbo.Finance_TaskAttachments WHERE TaskId=@TaskId)
        THROW 50036,'This task requires an attachment. Please upload the supporting document before completing it.',1;

    DECLARE @who NVARCHAR(200)=(SELECT FullName FROM dbo.Users WHERE UserId=@UserId);
    DECLARE @RemarkSuffix NVARCHAR(520) = ISNULL(N' | Remarks: ' + NULLIF(LTRIM(RTRIM(@Remarks)), N''), N'');
    DECLARE @IsResubmit BIT = CASE WHEN @PriorApprStatus = N'Rejected' THEN 1 ELSE 0 END;

    IF @ReqAppr=1
    BEGIN
        DECLARE @set TABLE (ApproverUserId INT PRIMARY KEY);
        INSERT INTO @set (ApproverUserId)
            SELECT ta.ApproverUserId FROM dbo.Finance_TaxonomyApprover ta WHERE ta.TaxonomyId=@FinTax AND ta.IsActive=1;
        IF NOT EXISTS (SELECT 1 FROM @set)
            INSERT INTO @set (ApproverUserId)
            SELECT sa.ApproverUserId FROM dbo.Finance_SectionApprover sa
            JOIN dbo.Finance_Taxonomy ft ON ft.SectionId=sa.SectionId
            WHERE ft.TaxonomyId=@FinTax AND sa.IsActive=1;
        IF NOT EXISTS (SELECT 1 FROM @set)
        BEGIN
            DECLARE @ahmad INT=(SELECT TOP 1 UserId FROM dbo.Users WHERE FullName=N'Ahmad Basil Salah Babaa' AND IsActive=1);
            DECLARE @jeanar INT=(SELECT TOP 1 UserId FROM dbo.Users WHERE FullName=N'Jeanar Malabanan Galicia' AND IsActive=1);
            DECLARE @fb INT = ISNULL(CASE WHEN @TaskId % 2 = 0 THEN @ahmad ELSE @jeanar END, ISNULL(@ahmad,@jeanar));
            IF @fb IS NOT NULL INSERT INTO @set (ApproverUserId) VALUES (@fb);
        END

        -- LEAVE-AWARE approver pick: prefer an active, not-on-leave approver; fall back to any
        -- set member only if every candidate is on leave (approval must never be left unrouted).
        DECLARE @today DATE = CAST(GETDATE() AS DATE);
        DECLARE @approver INT = (
            SELECT TOP 1 s.ApproverUserId FROM @set s
            JOIN dbo.Users u ON u.UserId = s.ApproverUserId
            WHERE u.IsActive = 1 AND ISNULL(u.IsOnLeave,0) = 0
              AND NOT EXISTS (SELECT 1 FROM dbo.Finance_TechnicianLeave l
                              WHERE l.UserId = s.ApproverUserId AND @today BETWEEN l.FromDate AND l.ToDate)
            ORDER BY s.ApproverUserId);
        IF @approver IS NULL
            SET @approver = (SELECT TOP 1 ApproverUserId FROM @set ORDER BY ApproverUserId);

        DELETE FROM dbo.Finance_TaskApprover WHERE TaskId=@TaskId;
        INSERT INTO dbo.Finance_TaskApprover (TaskId, ApproverUserId) SELECT @TaskId, ApproverUserId FROM @set;

        UPDATE dbo.Finance_TicketTasks
        SET Status=N'Awaiting Approval', ApprovalStatus=N'Pending', ApproverUserId=@approver,
            AwaitingApprovalSince=GETDATE(), CompletionRemarks=@Remarks, ModifiedDate=GETDATE()
        WHERE TaskId=@TaskId;

        DECLARE @apprName NVARCHAR(400) = STUFF((SELECT N', '+u.FullName FROM @set s JOIN dbo.Users u ON u.UserId=s.ApproverUserId ORDER BY u.FullName FOR XML PATH(''),TYPE).value('.','NVARCHAR(MAX)'),1,2,N'');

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
    EXEC dbo.usp_FinanceTask_ResumeParentIfDone @Parent;
END
GO
