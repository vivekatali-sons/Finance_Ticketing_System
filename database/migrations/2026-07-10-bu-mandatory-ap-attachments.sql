-- =============================================================================
-- 2026-07-10 | BU mandatory at triage + AP attachments category-wide
--   * usp_WorkOrder_TriageAssign: THROW 50041 when the resolved BU is NULL. 29 active
--     FA/BRS nodes carry no BU of their own; without the guard a triage that omits
--     @BusinessUnitId silently lands BU = N/A. NOTE: the pre-2026-07-10 frontend does
--     not send a BU, so on FA/BRS nodes it now gets this error until the bundle deploys.
--   * Data: all 500 AP items set AttachmentsRequired=1 (xlsx: AP is category-wide,
--     all BUs). Legacy Finance_CategoryConfig FA/BRS flags carried by name (+38).
--     414 -> 546 required leaves. APPLIED LIVE 2026-07-10.
-- =============================================================================

UPDATE dbo.Finance_Taxonomy SET AttachmentsRequired=1 WHERE SectionId=1 AND AttachmentsRequired=0;   -- AP, 94 rows on first run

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
    -- BU is mandatory, like Section. 29 active FA/BRS nodes carry no BU of their own, so without
    -- this guard a triage that omits @BusinessUnitId silently lands BU = N/A (10 such tickets
    -- existed by 2026-07-10, each fixed by hand). Fail loudly instead.
    IF @BU IS NULL
        THROW 50041, 'Business Unit is required to assign this ticket. Pick a Business Unit in the Assign dialog.', 1;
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
