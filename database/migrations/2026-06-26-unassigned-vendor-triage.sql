-- ============================================================================
-- 2026-06-26  Unassigned vendor-ticket triage (Stage 1: DB foundation)
--
-- Inbound external-vendor emails to finance.test@ali-sons.com become "Unassigned"
-- tickets (no taxonomy / no section / no assignee). A finance admin triages each
-- via a BU -> MainCat -> SubCat -> Item stepper; on confirm the ticket is given
-- the taxonomy + section + SLA, auto-assigned by the node's round-robin mapping,
-- the node's mandatory predefined tasks are spawned, and it leaves the queue
-- (status -> In Progress) exactly like a normally-created ticket.
--
-- This script is idempotent (CREATE OR ALTER / guarded ALTER/INSERT).
-- Adds: WorkOrder.ExternalRequesterEmail/Name, StatusDefinition 600 'Unassigned',
--       usp_WorkOrder_ListUnassigned, usp_WorkOrder_TriageAssign,
--       usp_Finance_Taxonomy_SlaPreview.
-- ============================================================================

-- 1) External-contact columns (vendors have no Users row) -------------------
IF COL_LENGTH('dbo.WorkOrder','ExternalRequesterEmail') IS NULL
    ALTER TABLE dbo.WorkOrder ADD ExternalRequesterEmail NVARCHAR(320) NULL;
GO
IF COL_LENGTH('dbo.WorkOrder','ExternalRequesterName') IS NULL
    ALTER TABLE dbo.WorkOrder ADD ExternalRequesterName NVARCHAR(320) NULL;
GO

-- 2) "Unassigned" status (clock stopped until triaged) ----------------------
IF NOT EXISTS (SELECT 1 FROM dbo.StatusDefinition WHERE STATUSID = 600)
    INSERT INTO dbo.StatusDefinition (STATUSID, STATUSNAME, ISPENDING, STATUSSTOPCLOCK, STATUSDESCRIPTION, ISDELETED, STATUSCOLOR)
    VALUES (600, N'Unassigned', 1, 1, N'Vendor email awaiting triage / assignment', 0, N'#F59E0B');
GO

-- 3) List the triage queue: vendor emails not yet triaged -------------------
CREATE OR ALTER PROCEDURE dbo.usp_WorkOrder_ListUnassigned
AS
BEGIN
    SET NOCOUNT ON;
    SELECT  wo.WORKORDERID                     AS WorkOrderId,
            wo.TITLE                           AS Title,
            wo.DESCRIPTION                     AS Description,
            wo.ExternalRequesterEmail          AS ExternalRequesterEmail,
            wo.ExternalRequesterName           AS ExternalRequesterName,
            wo.CREATEDTIME                      AS CreatedTime,
            wo.STATUSID                         AS StatusId,
            (SELECT COUNT(*) FROM dbo.WO_Attachments a
               WHERE CAST(a.WOID AS VARCHAR(50)) = CAST(wo.WORKORDERID AS VARCHAR(50))) AS AttachmentCount
    FROM dbo.WorkOrder wo
    WHERE wo.STATUSID = 600           -- Unassigned
      AND wo.FinanceTaxonomyId IS NULL
    ORDER BY wo.CREATEDTIME ASC;      -- oldest first (FIFO triage)
END
GO

-- 4) SLA preview for a node (stepper shows this when an Item is picked) ------
CREATE OR ALTER PROCEDURE dbo.usp_Finance_Taxonomy_SlaPreview
    @FinanceTaxonomyId BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Now DATETIME = GETDATE(), @SlaDays INT, @Due DATETIME = NULL;
    SELECT @SlaDays = SlaDays FROM dbo.Finance_Taxonomy WHERE TaxonomyId = @FinanceTaxonomyId;
    IF @SlaDays IS NOT NULL AND @SlaDays > 0
        EXEC dbo.usp_Finance_PreviewDueDate @SlaDays = @SlaDays, @StartDate = @Now, @DueDate = @Due OUTPUT;

    SELECT  ft.TaxonomyId   AS FinanceTaxonomyId,
            ft.SectionId    AS SectionId,
            s.Name          AS SectionName,
            ft.MainCatName  AS MainCatName,
            ft.SubCatName   AS SubCatName,
            ft.ItemName     AS ItemName,
            ft.SlaText      AS SlaText,
            ft.SlaDays      AS SlaDays,
            ft.Priority     AS Priority,
            @Due            AS PreviewDueDate
    FROM dbo.Finance_Taxonomy ft
    LEFT JOIN dbo.Finance_Section s ON s.SectionId = ft.SectionId
    WHERE ft.TaxonomyId = @FinanceTaxonomyId;
END
GO

-- 5) Triage + assign: taxonomy + section + SLA + round-robin + tasks --------
--    Mirrors usp_WorkOrder_Create's assignment + task-spawn, plus the
--    taxonomy/SLA/history of usp_WorkOrder_ChangeTaxonomy.
CREATE OR ALTER PROCEDURE dbo.usp_WorkOrder_TriageAssign
    @WorkOrderId       BIGINT,
    @FinanceTaxonomyId BIGINT,
    @ActorUserId       BIGINT = NULL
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

    -- due date from the node's SLA (same path as create)
    DECLARE @NewDue DATETIME = NULL;
    IF @TaxSlaDays IS NOT NULL AND @TaxSlaDays > 0
        EXEC dbo.usp_Finance_PreviewDueDate @SlaDays = @TaxSlaDays, @StartDate = @Now, @DueDate = @NewDue OUTPUT;

    -- round-robin technician from the node's assignment mapping
    DECLARE @TechId BIGINT = NULL, @TechName NVARCHAR(200) = NULL;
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
