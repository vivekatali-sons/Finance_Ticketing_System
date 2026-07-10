-- ============================================================================
-- Fine-grained predefined-task control: decouple AUTO-CREATE (spawn on ticket
-- open) and REQUIRES-APPROVAL from the old IsMandatory flag, so each task is
-- individually configurable from the admin (no more "first task always needs
-- approval"). Adds the two flags + CRUD SPs for the Item→Tasks admin UI.
-- The approver "by whom" stays in the existing Finance_TaxonomyApprover config
-- (any-of-set). Idempotent. Legacy MAX+1 ids.
-- ============================================================================
IF COL_LENGTH('dbo.Finance_PredefinedTask','RequiresApproval') IS NULL ALTER TABLE dbo.Finance_PredefinedTask ADD RequiresApproval BIT NULL;
GO
IF COL_LENGTH('dbo.Finance_PredefinedTask','AutoCreate') IS NULL ALTER TABLE dbo.Finance_PredefinedTask ADD AutoCreate BIT NULL;
GO
-- Backfill existing rows preserving old behaviour (mandatory = auto-spawn + approval).
UPDATE dbo.Finance_PredefinedTask
   SET RequiresApproval = ISNULL(RequiresApproval, IsMandatory),
       AutoCreate       = ISNULL(AutoCreate, IsMandatory)
 WHERE RequiresApproval IS NULL OR AutoCreate IS NULL;
GO

-- ─── Spawn: approval now comes from the per-task RequiresApproval flag ───────
CREATE OR ALTER PROCEDURE dbo.usp_FinanceTask_SpawnPredefined
    @PredefinedTaskId  INT,
    @ParentWorkOrderId BIGINT,
    @CreatedByUserId   INT,
    @NewTaskId         BIGINT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET @NewTaskId = NULL;

    DECLARE @TaxonomyId BIGINT, @Name NVARCHAR(400), @SlaText NVARCHAR(50),
            @SlaDays INT, @IsMandatory BIT, @ReqApprFlag BIT;
    SELECT @TaxonomyId=TaxonomyId, @Name=TaskName, @SlaText=SlaText,
           @SlaDays=ISNULL(SlaDays,0), @IsMandatory=IsMandatory,
           @ReqApprFlag=ISNULL(RequiresApproval, IsMandatory)
    FROM dbo.Finance_PredefinedTask WHERE PredefinedTaskId=@PredefinedTaskId AND IsActive=1;
    IF @Name IS NULL RETURN;

    DECLARE @Now DATETIME = GETDATE();
    DECLARE @uid INT, @anm NVARCHAR(200);
    DECLARE @BUp BIGINT = (SELECT BusinessUnitId FROM dbo.WorkOrder WHERE WORKORDERID=@ParentWorkOrderId);
    DECLARE @rUid BIGINT;
    EXEC dbo.usp_Finance_ResolveAssignee @TaxonomyId=@TaxonomyId, @BusinessUnitId=@BUp,
         @UserId=@rUid OUTPUT, @Name=@anm OUTPUT;
    IF @rUid IS NOT NULL SET @uid = @rUid;
    ELSE EXEC dbo.usp_Finance_PredefinedTask_NextAssignee @PredefinedTaskId=@PredefinedTaskId,
         @UserId=@uid OUTPUT, @AssigneeName=@anm OUTPUT;

    DECLARE @Due DATETIME = NULL;
    IF @SlaDays > 0 EXEC dbo.usp_Finance_PreviewDueDate @SlaDays=@SlaDays, @StartDate=@Now, @DueDate=@Due OUTPUT;

    DECLARE @ReqAppr BIT = @ReqApprFlag;   -- per-task RequiresApproval (decoupled from IsMandatory)
    DECLARE @AssigneeFull NVARCHAR(200) = (SELECT FullName FROM dbo.Users WHERE UserId=@uid);

    INSERT INTO dbo.Finance_TicketTasks
        (ParentWorkOrderId, Title, Description, FinanceTaxonomyId, AssignedToUserId, CreatedByUserId,
         Status, DueDate, SlaText, RequiresApproval, ApprovalStatus)
    VALUES
        (@ParentWorkOrderId, @Name, NULL, @TaxonomyId, @uid, @CreatedByUserId,
         N'In Progress', @Due, @SlaText, @ReqAppr, NULL);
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
                 + CASE WHEN @ReqAppr=1 THEN N' (approval required)' ELSE N'' END, 300),
            CONVERT(VARCHAR(50), @CreatedByUserId), GETDATE());
END
GO

-- ─── CRUD for the Item→Tasks admin UI ───────────────────────────────────────
CREATE OR ALTER PROCEDURE dbo.usp_Finance_PredefinedTask_List
    @TaxonomyId BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT PredefinedTaskId, TaxonomyId, TaskName, IsMandatory,
           ISNULL(AutoCreate, IsMandatory)       AS AutoCreate,
           ISNULL(RequiresApproval, IsMandatory) AS RequiresApproval,
           SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive
    FROM dbo.Finance_PredefinedTask
    WHERE TaxonomyId = @TaxonomyId AND IsActive = 1
    ORDER BY SeqNo, PredefinedTaskId;
END
GO

CREATE OR ALTER PROCEDURE dbo.usp_Finance_PredefinedTask_Set
    @PredefinedTaskId INT = NULL,
    @TaxonomyId       BIGINT,
    @TaskName         NVARCHAR(400),
    @IsMandatory      BIT = 1,
    @AutoCreate       BIT = 0,
    @RequiresApproval BIT = 0,
    @SlaDays          INT = 0,
    @Priority         NVARCHAR(20) = NULL,
    @AttachmentsHint  NVARCHAR(400) = NULL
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
        INSERT INTO dbo.Finance_PredefinedTask (PredefinedTaskId, TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive, AutoCreate, RequiresApproval)
        VALUES (@id, @TaxonomyId, @TaskName, @IsMandatory, @seq, @SlaText, ISNULL(@SlaDays, 0), @Priority, @AttachmentsHint, 1, @AutoCreate, @RequiresApproval);
        IF @isIdent = 1 SET IDENTITY_INSERT dbo.Finance_PredefinedTask OFF;
        SELECT @id AS PredefinedTaskId;
    END
    ELSE
    BEGIN
        UPDATE dbo.Finance_PredefinedTask
           SET TaskName = @TaskName, IsMandatory = @IsMandatory, AutoCreate = @AutoCreate,
               RequiresApproval = @RequiresApproval, SlaText = @SlaText, SlaDays = ISNULL(@SlaDays, 0),
               Priority = @Priority, AttachmentsHint = @AttachmentsHint
         WHERE PredefinedTaskId = @PredefinedTaskId;
        SELECT @PredefinedTaskId AS PredefinedTaskId;
    END
END
GO

CREATE OR ALTER PROCEDURE dbo.usp_Finance_PredefinedTask_Remove
    @PredefinedTaskId INT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE dbo.Finance_PredefinedTask SET IsActive = 0 WHERE PredefinedTaskId = @PredefinedTaskId;
END
GO
