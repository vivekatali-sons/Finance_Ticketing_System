/* =============================================================================
   2026-07-08  Unassigned -> triage assignment must use the SAME resolver as create
   -----------------------------------------------------------------------------
   usp_WorkOrder_TriageAssign resolved the assignee with ONLY the round-robin pool
   (usp_Finance_Taxonomy_NextTechnician). But most AP/AR nodes are configured via
   the primary/backup OVERRIDE (dbo.Finance_TaxonomyOverrideAssignee) with an EMPTY
   pool, so NextTechnician found nothing and hit its hard fallback => every triaged
   ticket landed on "Ahmad Basil Salah Babaa" regardless of the real node owner.

   usp_WorkOrder_Create resolves in this order: node override primary/backup
   (BU-aware, leave-aware) -> EnsureTechnicianForUser -> round-robin pool. This makes
   triage use the exact same chain, so a triaged AR/AP ticket goes to its configured
   owner (and only falls back to the pool / hard fallback if no owner is configured).
   Only the assignee-resolution block changed; taxonomy/SLA/task-spawn are untouched.
   ============================================================================= */
SET NOCOUNT ON;
GO

CREATE OR ALTER PROCEDURE dbo.usp_WorkOrder_TriageAssign
    @WorkOrderId       BIGINT,
    @FinanceTaxonomyId BIGINT,
    @ActorUserId       BIGINT = NULL,
    @BusinessUnitId    BIGINT = NULL   -- the BU the triager picked in the Assign modal (like create)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @Now DATETIME = GETDATE();
    IF NOT EXISTS (SELECT 1 FROM dbo.WorkOrder WHERE WORKORDERID = @WorkOrderId)
        THROW 50060, 'Ticket not found.', 1;
    DECLARE @NewSec INT, @TaxSlaDays INT, @BU BIGINT, @NewPath NVARCHAR(400);
    SELECT @NewSec = SectionId, @TaxSlaDays = SlaDays, @BU = BusinessUnitId,
           @NewPath = MainCatName + N' / ' + SubCatName + N' / ' + ItemName
    FROM dbo.Finance_Taxonomy WHERE TaxonomyId = @FinanceTaxonomyId;
    IF @NewSec IS NULL THROW 50061, 'Invalid taxonomy node.', 1;
    -- BU precedence (same intent as create): the triager's picked BU FIRST, then the node's
    -- BU (per-BU AR/AP nodes), then the ticket's existing BU. Needed so section-level FA/BRS
    -- nodes (which carry no BU) still resolve their per-BU owner instead of the pool/Ahmad.
    SET @BU = COALESCE(@BusinessUnitId, @BU, (SELECT BusinessUnitId FROM dbo.WorkOrder WHERE WORKORDERID = @WorkOrderId));
    -- due date from the node's SLA (same path as create)
    DECLARE @NewDue DATETIME = NULL;
    IF @TaxSlaDays IS NOT NULL AND @TaxSlaDays > 0
        EXEC dbo.usp_Finance_PreviewDueDate @SlaDays = @TaxSlaDays, @StartDate = @Now, @DueDate = @NewDue OUTPUT;

    -- Assignee: SAME chain as usp_WorkOrder_Create -> node override primary/backup
    -- (BU-aware, leave-aware) FIRST, then round-robin pool. (Previously only the pool,
    -- which hard-fell-back to Ahmad for override-configured AP/AR nodes.)
    DECLARE @TechId BIGINT = NULL, @TechName NVARCHAR(200) = NULL, @ruid BIGINT = NULL;
    EXEC dbo.usp_Finance_ResolveAssignee
        @TaxonomyId = @FinanceTaxonomyId, @BusinessUnitId = @BU,
        @UserId = @ruid OUTPUT, @Name = @TechName OUTPUT;
    IF @ruid IS NOT NULL
        EXEC dbo.usp_Finance_EnsureTechnicianForUser @UserId = @ruid, @TechnicianId = @TechId OUTPUT;
    IF @TechId IS NULL
        EXEC dbo.usp_Finance_Taxonomy_NextTechnician
            @TaxonomyId = @FinanceTaxonomyId, @TechnicianId = @TechId OUTPUT, @AssigneeName = @TechName OUTPUT;

    DECLARE @OldDue DATETIME;
    SELECT @OldDue = DUEBYTIME FROM dbo.WorkOrder WHERE WORKORDERID = @WorkOrderId;
    DECLARE @actorUid INT = CAST(NULLIF(@ActorUserId, 0) AS INT);
    -- Atomic: taxonomy + assignment + tasks all commit together, or none.
    BEGIN TRY
        BEGIN TRANSACTION;
        UPDATE dbo.WorkOrder
           SET FinanceTaxonomyId = @FinanceTaxonomyId,
               SectionId         = @NewSec,
               BusinessUnitId    = COALESCE(@BU, BusinessUnitId),
               CATEGORYID        = NULL, SUBCATEGORYID = NULL, ItemId = NULL, SLAID = NULL,
               TECHNICIANID      = COALESCE(@TechId, TECHNICIANID),
               DUEBYTIME         = COALESCE(@NewDue, DUEBYTIME),
               STATUSID          = 1,            -- In Progress (leaves the Unassigned queue)
               MODIFIEDBY        = CONVERT(VARCHAR(50), @ActorUserId),
               MODIFIEDTIME      = @Now
         WHERE WORKORDERID = @WorkOrderId;
        -- timeline
        INSERT INTO dbo.WO_update_history (WOID, Field_name, Old_value, New_nValue, Updated_by, Updated_on)
        VALUES (@WorkOrderId, N'Category', N'(unassigned)', @NewPath, @ActorUserId, @Now);
        IF @TechId IS NOT NULL
            INSERT INTO dbo.WO_update_history (WOID, Field_name, Old_value, New_nValue, Updated_by, Updated_on)
            VALUES (@WorkOrderId, N'Assigned To', N'(unassigned)', ISNULL(@TechName, N'?'), @ActorUserId, @Now);
        IF @NewDue IS NOT NULL
            INSERT INTO dbo.WO_update_history (WOID, Field_name, Old_value, New_nValue, Updated_by, Updated_on)
            VALUES (@WorkOrderId, N'Due Date', ISNULL(CONVERT(NVARCHAR, @OldDue, 120), '(none)'), CONVERT(NVARCHAR, @NewDue, 120), @ActorUserId, @Now);
        INSERT INTO dbo.WO_update_history (WOID, Field_name, Old_value, New_nValue, Updated_by, Updated_on)
        VALUES (@WorkOrderId, N'Status', N'Unassigned', N'In Progress', @ActorUserId, @Now);
        -- spawn the node's mandatory (AutoCreate) predefined tasks, once
        IF NOT EXISTS (SELECT 1 FROM dbo.Finance_TicketTasks WHERE ParentWorkOrderId = @WorkOrderId)
        BEGIN
            DECLARE @mand TABLE (rn INT IDENTITY(1,1), pid INT);
            INSERT INTO @mand(pid)
                SELECT pt.PredefinedTaskId
                FROM dbo.Finance_PredefinedTask pt
                WHERE pt.TaxonomyId = @FinanceTaxonomyId
                  AND ISNULL(pt.AutoCreate, pt.IsMandatory) = 1
                  AND pt.IsActive = 1;
            DECLARE @mi INT = 1, @mmax INT = (SELECT COUNT(*) FROM @mand), @mpid INT, @newTask BIGINT;
            WHILE @mi <= @mmax
            BEGIN
                SELECT @mpid = pid FROM @mand WHERE rn = @mi;
                EXEC dbo.usp_FinanceTask_SpawnPredefined
                    @PredefinedTaskId = @mpid, @ParentWorkOrderId = @WorkOrderId,
                    @CreatedByUserId = @actorUid, @Description = NULL, @NewTaskId = @newTask OUTPUT;
                SET @mi = @mi + 1;
            END
        END
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
    SELECT @WorkOrderId AS WorkOrderId, @NewSec AS SectionId,
           @TechId AS TechnicianId, @TechName AS AssignedTo, @NewDue AS DueByTime;
END
GO
