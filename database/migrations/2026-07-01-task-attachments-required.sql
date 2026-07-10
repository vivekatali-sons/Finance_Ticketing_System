/* =============================================================================
   2026-07-01  Task "Attachments Required" — definition + spawn + completion gate
   -----------------------------------------------------------------------------
   * AttachmentsRequired BIT on Finance_PredefinedTask (config) + Finance_TicketTasks
     (the spawned instance).
   * Predefined-task Set/List (by-item + by-taxonomy) carry the flag.
   * Spawn copies it onto the ticket task.
   * usp_FinanceTask_Complete BLOCKS completion of a task that requires an
     attachment until at least one is uploaded (THROW 50036).
   Idempotent.
   ============================================================================= */
IF COL_LENGTH('dbo.Finance_PredefinedTask','AttachmentsRequired') IS NULL
    ALTER TABLE dbo.Finance_PredefinedTask ADD AttachmentsRequired BIT NOT NULL CONSTRAINT DF_FPT_AttReq DEFAULT 0;
GO
IF COL_LENGTH('dbo.Finance_TicketTasks','AttachmentsRequired') IS NULL
    ALTER TABLE dbo.Finance_TicketTasks ADD AttachmentsRequired BIT NOT NULL CONSTRAINT DF_FTT_AttReq DEFAULT 0;
GO

-- ── by-item set (used by the Edit Task modal) ──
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
        FETCH NEXT FROM c INTO @tid;
    END
    CLOSE c; DEALLOCATE c;
    DECLARE @d NVARCHAR(1000) = @MainCat + N'/' + @SubCat + N'/' + @Item + N': task "' + @TaskName + N'" saved (auto=' + CAST(@AutoCreate AS NVARCHAR(1)) + N', approval=' + CAST(@RequiresApproval AS NVARCHAR(1)) + N', attachReq=' + CAST(@AttachmentsRequired AS NVARCHAR(1)) + N')';
    EXEC dbo.usp_Finance_ConfigAudit_Log @EntityType = N'Task', @EntityId = NULL, @Action = N'Set', @Detail = @d, @ChangedByUserId = @ChangedByUserId;
END
GO

-- ── by-item list ──
CREATE OR ALTER PROCEDURE dbo.usp_Finance_PredefinedTask_ListByItem
    @SectionId INT, @MainCat NVARCHAR(200), @SubCat NVARCHAR(200), @Item NVARCHAR(200)
AS BEGIN SET NOCOUNT ON;
  SELECT MIN(pt.PredefinedTaskId) AS PredefinedTaskId, pt.TaskName,
         MAX(CAST(pt.IsMandatory AS INT)) AS IsMandatory,
         MAX(CAST(ISNULL(pt.AutoCreate,pt.IsMandatory) AS INT)) AS AutoCreate,
         MAX(CAST(ISNULL(pt.RequiresApproval,pt.IsMandatory) AS INT)) AS RequiresApproval,
         MAX(CAST(ISNULL(pt.AttachmentsRequired,0) AS INT)) AS AttachmentsRequired,
         MIN(pt.SeqNo) AS SeqNo, MAX(pt.SlaDays) AS SlaDays, MAX(pt.Priority) AS Priority
  FROM dbo.Finance_PredefinedTask pt JOIN dbo.Finance_Taxonomy t ON t.TaxonomyId=pt.TaxonomyId
  WHERE t.SectionId=@SectionId AND t.MainCatName=@MainCat AND t.SubCatName=@SubCat AND t.ItemName=@Item AND pt.IsActive=1
  GROUP BY pt.TaskName ORDER BY MIN(pt.SeqNo), pt.TaskName;
END
GO

-- ── by-taxonomy set (kept consistent) ──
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
        UPDATE dbo.Finance_PredefinedTask
           SET TaskName = @TaskName, IsMandatory = @IsMandatory, AutoCreate = @AutoCreate,
               RequiresApproval = @RequiresApproval, AttachmentsRequired = @AttachmentsRequired,
               SlaText = @SlaText, SlaDays = ISNULL(@SlaDays, 0), Priority = @Priority, AttachmentsHint = @AttachmentsHint
         WHERE PredefinedTaskId = @PredefinedTaskId;
        SELECT @PredefinedTaskId AS PredefinedTaskId;
    END
END
GO

-- ── by-taxonomy list ──
CREATE OR ALTER PROCEDURE dbo.usp_Finance_PredefinedTask_List
    @TaxonomyId BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT PredefinedTaskId, TaxonomyId, TaskName, IsMandatory,
           ISNULL(AutoCreate, IsMandatory)       AS AutoCreate,
           ISNULL(RequiresApproval, IsMandatory) AS RequiresApproval,
           ISNULL(AttachmentsRequired, 0)        AS AttachmentsRequired,
           SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive
    FROM dbo.Finance_PredefinedTask
    WHERE TaxonomyId = @TaxonomyId AND IsActive = 1
    ORDER BY SeqNo, PredefinedTaskId;
END
GO

-- ── spawn: copy AttachmentsRequired onto the ticket task ──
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
    DECLARE @BUp BIGINT = (SELECT BusinessUnitId FROM dbo.WorkOrder WHERE WORKORDERID=@ParentWorkOrderId);
    DECLARE @rUid BIGINT;
    EXEC dbo.usp_Finance_ResolveAssignee @TaxonomyId=@TaxonomyId, @BusinessUnitId=@BUp,
         @UserId=@rUid OUTPUT, @Name=@anm OUTPUT;
    IF @rUid IS NOT NULL SET @uid = @rUid;
    ELSE EXEC dbo.usp_Finance_PredefinedTask_NextAssignee @PredefinedTaskId=@PredefinedTaskId,
         @UserId=@uid OUTPUT, @AssigneeName=@anm OUTPUT;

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
END
GO

-- ── complete: BLOCK completion until a required attachment is uploaded ──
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

    -- Attachment gate: a task marked "attachments required" needs >=1 upload first.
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

        DECLARE @approver INT = (SELECT TOP 1 ApproverUserId FROM @set ORDER BY ApproverUserId);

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
END
GO
