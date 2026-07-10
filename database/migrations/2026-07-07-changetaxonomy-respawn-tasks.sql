/* =============================================================================
   2026-07-07  Change Category / Sub-Category must make the WORKFLOW FOLLOW THE
               RELOCATION, NOT THE ORIGIN  (reported by Jeanar Malabanan)
   -----------------------------------------------------------------------------
   Today usp_WorkOrder_ChangeTaxonomy only re-points FinanceTaxonomyId + SLA and
   logs history. It does NOT touch the ticket's predefined subtasks, so after a
   ticket is moved to a sub-category that HAS a subtask (e.g. "Regular Vendor
   Payments"), that subtask never appears, and the origin node's mandatory
   subtasks linger.

   This re-creates the SP so that WHEN THE NODE ACTUALLY CHANGES it also:
     (A) Cancels the ORIGIN node's auto-spawned mandatory subtasks that are still
         PRISTINE (Status='In Progress', no approval/hold activity, not completed)
         - i.e. work that hasn't started. Anything already worked / awaiting
           approval / on hold / completed is LEFT ALONE (never destroys work).
     (B) Spawns the NEW node's mandatory/AutoCreate predefined subtasks, de-duped
         by Title (skips any non-cancelled task the ticket already has), reusing
         the exact same usp_FinanceTask_SpawnPredefined path as ticket-create /
         triage-assign (round-robin assignee + task SLA + approval flag).

   Everything else (FinanceTaxonomyId / Section / due-date recompute / history)
   is unchanged from the live definition.
   ============================================================================= */
SET NOCOUNT ON;
GO

CREATE OR ALTER PROCEDURE dbo.usp_WorkOrder_ChangeTaxonomy
    @WorkOrderId       BIGINT,
    @FinanceTaxonomyId BIGINT,
    @ModifiedBy        BIGINT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Now DATETIME = GETDATE();

    -- BLOCK re-categorization once ANY task on this ticket has been completed. Relocating
    -- cancels/respawns tasks and reassigns, which would discard finished work. (50000-50099
    -- surfaces as a clean 400 message via ExceptionHandlingMiddleware.)
    IF EXISTS (SELECT 1 FROM dbo.Finance_TicketTasks WHERE ParentWorkOrderId = @WorkOrderId AND Status = N'Completed')
        THROW 50053, 'Category cannot be changed — a task on this ticket has already been completed. Cancel this ticket and raise a new one under the correct category instead.', 1;

    DECLARE @OldFinTax BIGINT, @OldCatId BIGINT, @OldDue DATETIME, @BizUnit BIGINT, @OldTech BIGINT;
    SELECT @OldFinTax = FinanceTaxonomyId, @OldCatId = CATEGORYID, @OldDue = DUEBYTIME,
           @BizUnit = BusinessUnitId, @OldTech = TECHNICIANID
    FROM dbo.WorkOrder WHERE WORKORDERID = @WorkOrderId;
    DECLARE @NewSec INT, @TaxSlaDays INT, @NewPath NVARCHAR(400);
    SELECT @NewSec = SectionId, @TaxSlaDays = SlaDays,
           @NewPath = MainCatName + N' / ' + SubCatName + N' / ' + ItemName
    FROM dbo.Finance_Taxonomy WHERE TaxonomyId = @FinanceTaxonomyId;
    IF @NewSec IS NULL THROW 50050, 'Invalid taxonomy node.', 1;
    -- Recompute the due date from the node's SLA (same path as ticket create).
    DECLARE @NewDue DATETIME = NULL;
    IF @TaxSlaDays IS NOT NULL AND @TaxSlaDays > 0
        EXEC dbo.usp_Finance_PreviewDueDate @SlaDays = @TaxSlaDays, @StartDate = @Now, @DueDate = @NewDue OUTPUT;
    -- Old display label: legacy category name, else the prior taxonomy path.
    DECLARE @OldDisp NVARCHAR(400);
    SELECT @OldDisp = CATEGORYNAME FROM dbo.CategoryDefinition WHERE CATEGORYID = @OldCatId;
    IF @OldDisp IS NULL
        SELECT @OldDisp = MainCatName + N' / ' + SubCatName + N' / ' + ItemName
        FROM dbo.Finance_Taxonomy WHERE TaxonomyId = @OldFinTax;
    UPDATE dbo.WorkOrder
       SET FinanceTaxonomyId = @FinanceTaxonomyId,
           SectionId         = @NewSec,
           CATEGORYID        = NULL,   -- detail falls back to ft.MainCatName
           SUBCATEGORYID     = NULL,   -- ... ft.SubCatName
           ItemId            = NULL,   -- ... ft.ItemName
           SLAID             = NULL,   -- taxonomy SLA is expressed via DUEBYTIME
           DUEBYTIME         = COALESCE(@NewDue, DUEBYTIME),
           MODIFIEDBY        = @ModifiedBy,
           MODIFIEDTIME      = @Now
     WHERE WORKORDERID = @WorkOrderId;
    INSERT INTO dbo.WO_update_history (WOID, Field_name, Old_value, New_nValue, Updated_by, Updated_on)
    VALUES (@WorkOrderId, N'Category', ISNULL(@OldDisp, N'(none)'), @NewPath, @ModifiedBy, @Now);
    IF @NewDue IS NOT NULL
        INSERT INTO dbo.WO_update_history (WOID, Field_name, Old_value, New_nValue, Updated_by, Updated_on)
        VALUES (@WorkOrderId, N'Due Date', ISNULL(CONVERT(NVARCHAR, @OldDue, 120), '(none)'), CONVERT(NVARCHAR, @NewDue, 120), @ModifiedBy, @Now);

    /* ---- WORKFLOW FOLLOWS THE RELOCATION (only when the node actually changed) ---- */
    IF @OldFinTax IS NULL OR @OldFinTax <> @FinanceTaxonomyId
    BEGIN
        -- (0) REASSIGN the ticket to the NEW node's owner, using the SAME resolver chain
        --     as ticket-create (override primary/backup -> BU-aware -> taxonomy round-robin).
        --     Previously ChangeTaxonomy only moved the category and left the old assignee.
        --     If the new node has no configured owner, the current assignee is kept.
        DECLARE @NewTech BIGINT = NULL, @ruid BIGINT = NULL, @rnm NVARCHAR(200) = NULL;
        EXEC dbo.usp_Finance_ResolveAssignee
            @TaxonomyId = @FinanceTaxonomyId, @BusinessUnitId = @BizUnit,
            @UserId = @ruid OUTPUT, @Name = @rnm OUTPUT;
        IF @ruid IS NOT NULL
            EXEC dbo.usp_Finance_EnsureTechnicianForUser @UserId = @ruid, @TechnicianId = @NewTech OUTPUT;
        IF @NewTech IS NULL
            EXEC dbo.usp_Finance_Taxonomy_NextTechnician
                @TaxonomyId = @FinanceTaxonomyId, @TechnicianId = @NewTech OUTPUT, @AssigneeName = @rnm OUTPUT;
        IF @NewTech IS NOT NULL AND @NewTech <> ISNULL(@OldTech, -1)
        BEGIN
            DECLARE @oldNm NVARCHAR(200) = (SELECT TOP 1 FullName FROM dbo.Users WHERE UserId = @OldTech);
            DECLARE @newNm NVARCHAR(200) = ISNULL(@rnm, (SELECT TOP 1 FullName FROM dbo.Users WHERE UserId = @NewTech));
            UPDATE dbo.WorkOrder
               SET TECHNICIANID = @NewTech,
                   STATUSID     = CASE WHEN STATUSID IN (301, 600) THEN 1 ELSE STATUSID END,
                   MODIFIEDBY   = @ModifiedBy, MODIFIEDTIME = @Now
             WHERE WORKORDERID = @WorkOrderId;
            INSERT INTO dbo.WO_update_history (WOID, Field_name, Old_value, New_nValue, Updated_by, Updated_on)
            VALUES (@WorkOrderId, N'Assigned To', ISNULL(@oldNm, N'(unassigned)'), ISNULL(@newNm, N'(assignee)'), @ModifiedBy, @Now);
        END

        -- (A) DELETE the origin node's AUTO-SPAWNED subtasks that have had NO work done,
        --     so a category change cleanly REMOVES them (instead of leaving lingering
        --     "Cancelled" chips). Identified by Title matching an AutoCreate predefined
        --     task of the ORIGIN node, and only when pristine (In Progress/On Hold, no
        --     approval, not completed, no remarks) - so MANUALLY-added tasks and any
        --     task with real work are never touched.
        DECLARE @removed INT = 0;
        IF @OldFinTax IS NOT NULL
        BEGIN
            DECLARE @rm TABLE (TaskId BIGINT PRIMARY KEY);
            INSERT INTO @rm (TaskId)
            SELECT t.TaskId
            FROM dbo.Finance_TicketTasks t
            WHERE t.ParentWorkOrderId     = @WorkOrderId
              AND t.FinanceTaxonomyId     = @OldFinTax
              AND t.Status                IN (N'In Progress', N'On Hold')
              AND t.ApprovalStatus        IS NULL
              AND t.AwaitingApprovalSince IS NULL
              AND t.CompletedDate         IS NULL
              AND t.CompletionRemarks     IS NULL
              AND EXISTS (SELECT 1 FROM dbo.Finance_PredefinedTask pt
                          WHERE pt.TaxonomyId = @OldFinTax AND pt.IsActive = 1
                            AND ISNULL(pt.AutoCreate, pt.IsMandatory) = 1
                            AND pt.TaskName = t.Title);
            DELETE FROM dbo.Finance_TaskAttachments WHERE TaskId IN (SELECT TaskId FROM @rm);
            DELETE FROM dbo.Finance_TaskApprover    WHERE TaskId IN (SELECT TaskId FROM @rm);
            DELETE FROM dbo.Finance_TicketTasks     WHERE TaskId IN (SELECT TaskId FROM @rm);
            SET @removed = @@ROWCOUNT;
            IF @removed > 0
                INSERT INTO dbo.WO_update_history (WOID, Field_name, Old_value, New_nValue, Updated_by, Updated_on)
                VALUES (@WorkOrderId, N'Tasks', CAST(@removed AS NVARCHAR(10)) + N' origin subtask(s) removed on relocation', N'Now follows ' + @NewPath, @ModifiedBy, @Now);
        END

        -- (B) Spawn the NEW node's mandatory / AutoCreate subtasks, de-duped by
        --     Title against any non-cancelled task the ticket already has.
        DECLARE @mby INT = ISNULL(CAST(@ModifiedBy AS INT), 1);
        DECLARE @mand TABLE (rn INT IDENTITY(1,1), pid INT);
        INSERT INTO @mand(pid)
            SELECT pt.PredefinedTaskId
            FROM dbo.Finance_PredefinedTask pt
            WHERE pt.TaxonomyId = @FinanceTaxonomyId
              AND ISNULL(pt.AutoCreate, pt.IsMandatory) = 1
              AND pt.IsActive = 1
              AND NOT EXISTS (
                  SELECT 1 FROM dbo.Finance_TicketTasks t
                  WHERE t.ParentWorkOrderId = @WorkOrderId
                    AND t.Title  = pt.TaskName
                    AND t.Status <> N'Cancelled');
        DECLARE @mi INT = 1, @mmax INT = (SELECT COUNT(*) FROM @mand), @mpid INT, @newTask BIGINT;
        WHILE @mi <= @mmax
        BEGIN
            SELECT @mpid = pid FROM @mand WHERE rn = @mi;
            EXEC dbo.usp_FinanceTask_SpawnPredefined
                 @PredefinedTaskId = @mpid, @ParentWorkOrderId = @WorkOrderId,
                 @CreatedByUserId = @mby, @Description = NULL, @NewTaskId = @newTask OUTPUT;
            SET @mi = @mi + 1;
        END
    END

    SELECT @@ROWCOUNT AS RowsAffected;
END
GO
