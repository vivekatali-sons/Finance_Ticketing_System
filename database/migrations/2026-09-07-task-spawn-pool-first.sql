-- =============================================================================
-- 2026-09-07 | Auto-assigned tasks must come from the TASK's assignee pool
--
-- Bug (reported by Finance, Jeanar Malabanan, 2026-09-07): "almost all of auto
-- assignment are incorrect". Live evidence (prod, last 7 days): 325 AP tasks were
-- auto-spawned, every one had a task pool configured, only 74 landed on someone in it.
--
-- Cause: usp_FinanceTask_SpawnPredefined asks the TICKET-level resolver
-- (usp_Finance_ResolveAssignee: BU override -> node override -> section-BU owner) FIRST
-- and only falls back to the task's round-robin pool when that returns NULL. For AP/AR
-- nodes that carry a per-node ticket assignee, the task pool shown (and now edited) under
-- Settings > Assignment > Task Assignment is therefore ignored.
--
-- Fix: precedence flipped. A task WITH a configured pool always round-robins through that
-- pool (usp_Finance_PredefinedTask_NextAssignee). Only a task with NO pool uses the
-- BU-aware ticket resolver, then the hard fallback inside NextAssignee. Everything else
-- (SLA, approval flag, attachments flag, parent hold, history row) is unchanged and
-- reproduced from the LIVE definition captured 2026-09-07 (07-01 body + 07-09 hold call).
--
-- PROPOSAL, NOT YET APPLIED. SP-only change: takes effect for every new ticket as soon as
-- it is applied, no backend or frontend deploy needed. Existing tasks are not re-assigned.
-- =============================================================================
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

CREATE OR ALTER PROCEDURE dbo.usp_FinanceTask_SpawnPredefined
    @PredefinedTaskId  INT,
    @ParentWorkOrderId BIGINT,
    @CreatedByUserId   INT,
    @Description       NVARCHAR(MAX) = NULL,
    @NewTaskId         BIGINT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET @NewTaskId = NULL;

    DECLARE @TaxonomyId BIGINT, @Name NVARCHAR(400), @SlaText NVARCHAR(50),
            @SlaDays INT, @IsMandatory BIT, @ReqApprFlag BIT, @AttReq BIT;
    SELECT @TaxonomyId=TaxonomyId, @Name=TaskName, @SlaText=SlaText,
           @SlaDays=ISNULL(SlaDays,0), @IsMandatory=IsMandatory,
           @ReqApprFlag=ISNULL(RequiresApproval, IsMandatory),
           @AttReq=ISNULL(AttachmentsRequired, 0)
    FROM dbo.Finance_PredefinedTask WHERE PredefinedTaskId=@PredefinedTaskId AND IsActive=1;
    IF @Name IS NULL RETURN;

    DECLARE @Now DATETIME = GETDATE();
    DECLARE @uid INT, @anm NVARCHAR(200);

    -- ── Assignment precedence (changed 2026-09-07) ──
    -- 1. The task's own assignee pool (Task Assignment settings), round-robin.
    -- 2. Only when the task has NO pool: the BU-aware ticket resolver.
    -- 3. Only when that is NULL too: NextAssignee's hard fallback (never unassigned).
    IF EXISTS (SELECT 1 FROM dbo.Finance_PredefinedTaskAssignee
               WHERE PredefinedTaskId=@PredefinedTaskId AND IsActive=1 AND AssigneeUserId IS NOT NULL)
    BEGIN
        EXEC dbo.usp_Finance_PredefinedTask_NextAssignee @PredefinedTaskId=@PredefinedTaskId,
             @UserId=@uid OUTPUT, @AssigneeName=@anm OUTPUT;
    END
    ELSE
    BEGIN
        DECLARE @BUp BIGINT = (SELECT BusinessUnitId FROM dbo.WorkOrder WHERE WORKORDERID=@ParentWorkOrderId);
        DECLARE @rUid BIGINT;
        EXEC dbo.usp_Finance_ResolveAssignee @TaxonomyId=@TaxonomyId, @BusinessUnitId=@BUp,
             @UserId=@rUid OUTPUT, @Name=@anm OUTPUT;
        IF @rUid IS NOT NULL SET @uid = @rUid;
        ELSE EXEC dbo.usp_Finance_PredefinedTask_NextAssignee @PredefinedTaskId=@PredefinedTaskId,
             @UserId=@uid OUTPUT, @AssigneeName=@anm OUTPUT;
    END

    DECLARE @Due DATETIME = NULL;
    IF @SlaDays > 0 EXEC dbo.usp_Finance_PreviewDueDate @SlaDays=@SlaDays, @StartDate=@Now, @DueDate=@Due OUTPUT;

    DECLARE @ReqAppr BIT = @ReqApprFlag;
    DECLARE @AssigneeFull NVARCHAR(200) = (SELECT FullName FROM dbo.Users WHERE UserId=@uid);
    DECLARE @Desc NVARCHAR(MAX) = NULLIF(LTRIM(RTRIM(@Description)), N'');

    INSERT INTO dbo.Finance_TicketTasks
        (ParentWorkOrderId, Title, Description, FinanceTaxonomyId, AssignedToUserId, CreatedByUserId,
         Status, DueDate, SlaText, RequiresApproval, ApprovalStatus, AttachmentsRequired)
    VALUES
        (@ParentWorkOrderId, @Name, @Desc, @TaxonomyId, @uid, @CreatedByUserId,
         N'In Progress', @Due, @SlaText, @ReqAppr, NULL, @AttReq);
    SET @NewTaskId = SCOPE_IDENTITY();

    IF @SlaDays > 0
    BEGIN
        DECLARE @ParentDue DATETIME = (SELECT DUEBYTIME FROM dbo.WorkOrder WHERE WORKORDERID=@ParentWorkOrderId);
        DECLARE @NewParentDue DATETIME, @StartFrom DATETIME = ISNULL(@ParentDue, @Now);
        EXEC dbo.usp_Finance_PreviewDueDate @SlaDays=@SlaDays, @StartDate=@StartFrom, @DueDate=@NewParentDue OUTPUT;
        UPDATE dbo.WorkOrder SET DUEBYTIME=@NewParentDue WHERE WORKORDERID=@ParentWorkOrderId;
    END

    INSERT INTO dbo.WO_update_history (WOID, Field_name, Field_desc, Old_value, New_nValue, Updated_by, Updated_on)
    VALUES (@ParentWorkOrderId, N'Task Added',
            CASE WHEN @IsMandatory=1 THEN N'Predefined mandatory task auto-started' ELSE N'Predefined optional task added' END,
            NULL,
            LEFT(CASE WHEN @IsMandatory=1 THEN N'Mandatory task "' ELSE N'Optional task "' END
                 + @Name + N'" assigned to ' + ISNULL(@AssigneeFull, N'?')
                 + CASE WHEN @ReqAppr=1 THEN N' (approval required)' ELSE N'' END
                 + CASE WHEN @AttReq=1 THEN N' (attachment required)' ELSE N'' END, 300),
            CONVERT(VARCHAR(50), @CreatedByUserId), GETDATE());

    EXEC dbo.usp_FinanceTask_HoldParentForTask @ParentWorkOrderId;
END
GO
