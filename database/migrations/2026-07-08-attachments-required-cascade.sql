/* =============================================================================
   2026-07-08  Make the task "Attachment required" toggle take effect on tickets
               that ALREADY exist (not just future ones).
   -----------------------------------------------------------------------------
   Finance_TicketTasks snapshots AttachmentsRequired from the predefined template
   at spawn time, and usp_FinanceTask_Complete gates on the INSTANCE's value. So
   editing the template ("Edit Task" modal -> usp_Finance_PredefinedTask_SetByItem,
   also usp_..._Set) changed only future spawns; the 162 already-open task
   instances (e.g. Vendor Reconciliation) kept AttachmentsRequired=1 and still
   demanded a file even after the admin turned it OFF.

   Fix: (1) both save SPs now CASCADE AttachmentsRequired to still-open instances of
   the edited task, and (2) a one-time sync aligns every open instance to its
   template's current value.
   ============================================================================= */
SET NOCOUNT ON;
GO

-- ── by-item set (Edit Task modal) + cascade to open instances ──
CREATE OR ALTER PROCEDURE dbo.usp_Finance_PredefinedTask_SetByItem
    @SectionId INT, @MainCat NVARCHAR(200), @SubCat NVARCHAR(200), @Item NVARCHAR(200),
    @PrevTaskName NVARCHAR(400) = NULL, @TaskName NVARCHAR(400),
    @IsMandatory BIT = 1, @AutoCreate BIT = 0, @RequiresApproval BIT = 0, @AttachmentsRequired BIT = 0,
    @SlaDays INT = 0, @Priority NVARCHAR(20) = NULL,
    @ChangedByUserId INT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET @TaskName = LTRIM(RTRIM(@TaskName)); IF @TaskName = N'' THROW 50040, 'Task name is required.', 1;
    DECLARE @SlaText NVARCHAR(50) = CASE WHEN @SlaDays > 0 THEN CAST(@SlaDays AS NVARCHAR(10)) + N' Day' + CASE WHEN @SlaDays = 1 THEN N'' ELSE N's' END ELSE NULL END;
    DECLARE @key NVARCHAR(400) = COALESCE(NULLIF(@PrevTaskName, N''), @TaskName);
    DECLARE @tid BIGINT;
    DECLARE c CURSOR LOCAL FAST_FORWARD FOR
        SELECT TaxonomyId FROM dbo.Finance_Taxonomy WHERE SectionId = @SectionId AND MainCatName = @MainCat AND SubCatName = @SubCat AND ItemName = @Item AND IsActive = 1;
    OPEN c; FETCH NEXT FROM c INTO @tid;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        IF EXISTS (SELECT 1 FROM dbo.Finance_PredefinedTask WHERE TaxonomyId = @tid AND TaskName = @key)
            UPDATE dbo.Finance_PredefinedTask SET TaskName = @TaskName, IsMandatory = @IsMandatory, AutoCreate = @AutoCreate, RequiresApproval = @RequiresApproval, AttachmentsRequired = @AttachmentsRequired, SlaText = @SlaText, SlaDays = ISNULL(@SlaDays, 0), Priority = @Priority, IsActive = 1 WHERE TaxonomyId = @tid AND TaskName = @key;
        ELSE
            INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive, AutoCreate, RequiresApproval, AttachmentsRequired)
            VALUES (@tid, @TaskName, @IsMandatory, ISNULL((SELECT MAX(SeqNo) FROM dbo.Finance_PredefinedTask WHERE TaxonomyId = @tid), 0) + 1, @SlaText, ISNULL(@SlaDays, 0), @Priority, NULL, 1, @AutoCreate, @RequiresApproval, @AttachmentsRequired);

        -- CASCADE the attachment requirement onto still-open instances of this task
        UPDATE t SET t.AttachmentsRequired = @AttachmentsRequired, t.ModifiedDate = GETDATE()
        FROM dbo.Finance_TicketTasks t
        WHERE t.FinanceTaxonomyId = @tid AND t.Title IN (@key, @TaskName)
          AND t.Status NOT IN (N'Completed', N'Cancelled');

        FETCH NEXT FROM c INTO @tid;
    END
    CLOSE c; DEALLOCATE c;
    DECLARE @d NVARCHAR(1000) = @MainCat + N'/' + @SubCat + N'/' + @Item + N': task "' + @TaskName + N'" saved (auto=' + CAST(@AutoCreate AS NVARCHAR(1)) + N', approval=' + CAST(@RequiresApproval AS NVARCHAR(1)) + N', attachReq=' + CAST(@AttachmentsRequired AS NVARCHAR(1)) + N')';
    EXEC dbo.usp_Finance_ConfigAudit_Log @EntityType = N'Task', @EntityId = NULL, @Action = N'Set', @Detail = @d, @ChangedByUserId = @ChangedByUserId;
END
GO

-- ── by-id set (also cascades) ──
CREATE OR ALTER PROCEDURE dbo.usp_Finance_PredefinedTask_Set
    @PredefinedTaskId INT = NULL, @TaxonomyId BIGINT, @TaskName NVARCHAR(400),
    @IsMandatory BIT = 1, @AutoCreate BIT = 0, @RequiresApproval BIT = 0, @AttachmentsRequired BIT = 0,
    @SlaDays INT = 0, @Priority NVARCHAR(20) = NULL, @AttachmentsHint NVARCHAR(400) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET @TaskName = LTRIM(RTRIM(@TaskName));
    IF @TaskName = N'' THROW 50040, 'Task name is required.', 1;
    DECLARE @SlaText NVARCHAR(50) = CASE WHEN @SlaDays > 0 THEN CAST(@SlaDays AS NVARCHAR(10)) + N' Day' + CASE WHEN @SlaDays = 1 THEN N'' ELSE N's' END ELSE NULL END;
    IF @PredefinedTaskId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.Finance_PredefinedTask WHERE PredefinedTaskId = @PredefinedTaskId)
    BEGIN
        DECLARE @isIdent BIT = (SELECT is_identity FROM sys.columns WHERE object_id = OBJECT_ID('dbo.Finance_PredefinedTask') AND name = 'PredefinedTaskId');
        DECLARE @id  INT = ISNULL((SELECT MAX(PredefinedTaskId) FROM dbo.Finance_PredefinedTask), 0) + 1;
        DECLARE @seq INT = ISNULL((SELECT MAX(SeqNo) FROM dbo.Finance_PredefinedTask WHERE TaxonomyId = @TaxonomyId), 0) + 1;
        IF @isIdent = 1 SET IDENTITY_INSERT dbo.Finance_PredefinedTask ON;
        INSERT INTO dbo.Finance_PredefinedTask (PredefinedTaskId, TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive, AutoCreate, RequiresApproval, AttachmentsRequired)
        VALUES (@id, @TaxonomyId, @TaskName, @IsMandatory, @seq, @SlaText, ISNULL(@SlaDays, 0), @Priority, @AttachmentsHint, 1, @AutoCreate, @RequiresApproval, @AttachmentsRequired);
        IF @isIdent = 1 SET IDENTITY_INSERT dbo.Finance_PredefinedTask OFF;
        SELECT @id AS PredefinedTaskId;
    END
    ELSE
    BEGIN
        DECLARE @prevName NVARCHAR(400) = (SELECT TaskName FROM dbo.Finance_PredefinedTask WHERE PredefinedTaskId = @PredefinedTaskId);
        UPDATE dbo.Finance_PredefinedTask
           SET TaskName = @TaskName, IsMandatory = @IsMandatory, AutoCreate = @AutoCreate,
               RequiresApproval = @RequiresApproval, AttachmentsRequired = @AttachmentsRequired,
               SlaText = @SlaText, SlaDays = ISNULL(@SlaDays, 0), Priority = @Priority, AttachmentsHint = @AttachmentsHint
         WHERE PredefinedTaskId = @PredefinedTaskId;

        UPDATE t SET t.AttachmentsRequired = @AttachmentsRequired, t.ModifiedDate = GETDATE()
        FROM dbo.Finance_TicketTasks t
        WHERE t.FinanceTaxonomyId = @TaxonomyId AND t.Title IN (@prevName, @TaskName)
          AND t.Status NOT IN (N'Completed', N'Cancelled');

        SELECT @PredefinedTaskId AS PredefinedTaskId;
    END
END
GO

-- ── one-time: align every OPEN task instance to its template's current value ──
UPDATE t SET t.AttachmentsRequired = pt.AttachmentsRequired, t.ModifiedDate = GETDATE()
FROM dbo.Finance_TicketTasks t
JOIN dbo.Finance_PredefinedTask pt ON pt.TaxonomyId = t.FinanceTaxonomyId AND pt.TaskName = t.Title AND pt.IsActive = 1
WHERE t.Status NOT IN (N'Completed', N'Cancelled')
  AND ISNULL(t.AttachmentsRequired,0) <> ISNULL(pt.AttachmentsRequired,0);
GO
