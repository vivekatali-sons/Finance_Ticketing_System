-- ============================================================================
-- Multi-approver: a section (and a per-item override) can have SEVERAL approvers,
-- and ANY ONE of them can approve the task (load is shared, not stuck on one).
--   * Finance_SectionApprover / Finance_TaxonomyApprover -> multi-row (composite PK).
--   * Finance_TaskApprover (new): the allowed-approver SET snapshotted onto a task
--     at completion, so each configured approver sees it in My Approvals and any
--     one can act. Primary (lowest id) stays in Finance_TicketTasks.ApproverUserId
--     for the "assigned approver" display + notification.
--   * usp_FinanceTask_Complete  -> resolve the SET (node set -> section set ->
--     fallback) and snapshot it.
--   * usp_FinanceTask_ListPendingApproval -> show a task to anyone in its set.
--   * usp_FinanceTask_Approve   -> allow only someone in the set (or admin) to act.
-- SP-only, GET/POST style (soft-delete via IsActive). Idempotent.
-- ============================================================================
SET QUOTED_IDENTIFIER ON; SET ANSI_NULLS ON;
GO

-- ─── 1. Config tables: single PK -> composite (SectionId/TaxonomyId, ApproverUserId)
IF (SELECT COUNT(*) FROM sys.index_columns ic JOIN sys.key_constraints kc
      ON kc.parent_object_id=ic.object_id AND kc.unique_index_id=ic.index_id
    WHERE kc.name='PK_Finance_SectionApprover') = 1
BEGIN
    ALTER TABLE dbo.Finance_SectionApprover DROP CONSTRAINT PK_Finance_SectionApprover;
    ALTER TABLE dbo.Finance_SectionApprover ADD CONSTRAINT PK_Finance_SectionApprover PRIMARY KEY (SectionId, ApproverUserId);
END
GO
IF (SELECT COUNT(*) FROM sys.index_columns ic JOIN sys.key_constraints kc
      ON kc.parent_object_id=ic.object_id AND kc.unique_index_id=ic.index_id
    WHERE kc.name='PK_Finance_TaxonomyApprover') = 1
BEGIN
    ALTER TABLE dbo.Finance_TaxonomyApprover DROP CONSTRAINT PK_Finance_TaxonomyApprover;
    ALTER TABLE dbo.Finance_TaxonomyApprover ADD CONSTRAINT PK_Finance_TaxonomyApprover PRIMARY KEY (TaxonomyId, ApproverUserId);
END
GO

-- ─── 2. Snapshot of the allowed approver set per task
IF OBJECT_ID('dbo.Finance_TaskApprover','U') IS NULL
    CREATE TABLE dbo.Finance_TaskApprover (
        TaskId         BIGINT NOT NULL,
        ApproverUserId INT    NOT NULL,
        CONSTRAINT PK_Finance_TaskApprover PRIMARY KEY (TaskId, ApproverUserId)
    );
GO

-- ─── 3. Section default approvers (multi). Delimited "uid:name|uid:name".
CREATE OR ALTER PROCEDURE dbo.usp_Finance_SectionApprover_List
AS
BEGIN
    SET NOCOUNT ON;
    SELECT s.SectionId, s.SectionCode,
        -- Primary (lowest id) kept for back-compat with the single-approver UI.
        (SELECT TOP 1 sa.ApproverUserId FROM dbo.Finance_SectionApprover sa WHERE sa.SectionId=s.SectionId AND sa.IsActive=1 ORDER BY sa.ApproverUserId) AS ApproverUserId,
        (SELECT TOP 1 u.FullName FROM dbo.Finance_SectionApprover sa JOIN dbo.Users u ON u.UserId=sa.ApproverUserId WHERE sa.SectionId=s.SectionId AND sa.IsActive=1 ORDER BY sa.ApproverUserId) AS ApproverName,
        STUFF((SELECT N'|' + CAST(sa.ApproverUserId AS NVARCHAR(20)) + N':' + u.FullName
               FROM dbo.Finance_SectionApprover sa JOIN dbo.Users u ON u.UserId = sa.ApproverUserId
               WHERE sa.SectionId = s.SectionId AND sa.IsActive = 1
               ORDER BY u.FullName FOR XML PATH(''), TYPE).value('.','NVARCHAR(MAX)'), 1, 1, N'') AS Approvers
    FROM (VALUES (1, N'AP'), (2, N'AR'), (3, N'BRS'), (4, N'FA')) s(SectionId, SectionCode)
    ORDER BY s.SectionId;
END
GO

CREATE OR ALTER PROCEDURE dbo.usp_Finance_SectionApprover_Add
    @SectionId INT, @ApproverUserId INT
AS
BEGIN
    SET NOCOUNT ON;
    IF @ApproverUserId IS NULL RETURN;
    IF EXISTS (SELECT 1 FROM dbo.Finance_SectionApprover WHERE SectionId=@SectionId AND ApproverUserId=@ApproverUserId)
        UPDATE dbo.Finance_SectionApprover SET IsActive=1 WHERE SectionId=@SectionId AND ApproverUserId=@ApproverUserId;
    ELSE
        INSERT INTO dbo.Finance_SectionApprover (SectionId, ApproverUserId, IsActive) VALUES (@SectionId, @ApproverUserId, 1);
END
GO

CREATE OR ALTER PROCEDURE dbo.usp_Finance_SectionApprover_Remove
    @SectionId INT, @ApproverUserId INT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE dbo.Finance_SectionApprover SET IsActive=0 WHERE SectionId=@SectionId AND ApproverUserId=@ApproverUserId;
END
GO

-- Back-compat: single-set (clear the section's set, then add one). NULL just clears.
CREATE OR ALTER PROCEDURE dbo.usp_Finance_SectionApprover_Set
    @SectionId INT, @ApproverUserId INT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE dbo.Finance_SectionApprover SET IsActive=0 WHERE SectionId=@SectionId;
    IF @ApproverUserId IS NOT NULL EXEC dbo.usp_Finance_SectionApprover_Add @SectionId=@SectionId, @ApproverUserId=@ApproverUserId;
END
GO

-- ─── 4. Per-node approver overrides (multi)
CREATE OR ALTER PROCEDURE dbo.usp_Finance_TaxonomyApprover_Add
    @TaxonomyId BIGINT, @ApproverUserId INT
AS
BEGIN
    SET NOCOUNT ON;
    IF @ApproverUserId IS NULL RETURN;
    IF EXISTS (SELECT 1 FROM dbo.Finance_TaxonomyApprover WHERE TaxonomyId=@TaxonomyId AND ApproverUserId=@ApproverUserId)
        UPDATE dbo.Finance_TaxonomyApprover SET IsActive=1 WHERE TaxonomyId=@TaxonomyId AND ApproverUserId=@ApproverUserId;
    ELSE
        INSERT INTO dbo.Finance_TaxonomyApprover (TaxonomyId, ApproverUserId, IsActive) VALUES (@TaxonomyId, @ApproverUserId, 1);
END
GO

CREATE OR ALTER PROCEDURE dbo.usp_Finance_TaxonomyApprover_Remove
    @TaxonomyId BIGINT, @ApproverUserId INT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE dbo.Finance_TaxonomyApprover SET IsActive=0 WHERE TaxonomyId=@TaxonomyId AND ApproverUserId=@ApproverUserId;
END
GO

-- Back-compat: single-set node override. NULL clears (falls back to section set).
CREATE OR ALTER PROCEDURE dbo.usp_Finance_TaxonomyApprover_Set
    @TaxonomyId BIGINT, @ApproverUserId INT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE dbo.Finance_TaxonomyApprover SET IsActive=0 WHERE TaxonomyId=@TaxonomyId;
    IF @ApproverUserId IS NOT NULL EXEC dbo.usp_Finance_TaxonomyApprover_Add @TaxonomyId=@TaxonomyId, @ApproverUserId=@ApproverUserId;
END
GO

-- ─── 5. Per-node resolved approver SET (node set -> section set) + Source
CREATE OR ALTER PROCEDURE dbo.usp_Finance_ApproverMatrix_List
    @SectionId INT = NULL, @BusinessUnitId BIGINT = NULL, @Search NVARCHAR(200) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        t.TaxonomyId, t.SectionId,
        CASE t.SectionId WHEN 1 THEN N'AP' WHEN 2 THEN N'AR' WHEN 3 THEN N'BRS' WHEN 4 THEN N'FA'
             ELSE CAST(t.SectionId AS NVARCHAR(10)) END AS SectionCode,
        t.BusinessUnitId, b.BUCode, b.BusinessUnitName, t.MainCatName, t.SubCatName, t.ItemName,
        -- Primary (lowest id of the resolved set) kept for back-compat with the single-approver UI.
        COALESCE(
            (SELECT TOP 1 na.ApproverUserId FROM dbo.Finance_TaxonomyApprover na WHERE na.TaxonomyId=t.TaxonomyId AND na.IsActive=1 ORDER BY na.ApproverUserId),
            (SELECT TOP 1 sa.ApproverUserId FROM dbo.Finance_SectionApprover  sa WHERE sa.SectionId=t.SectionId  AND sa.IsActive=1 ORDER BY sa.ApproverUserId)) AS ApproverUserId,
        (SELECT u.FullName FROM dbo.Users u WHERE u.UserId = COALESCE(
            (SELECT TOP 1 na.ApproverUserId FROM dbo.Finance_TaxonomyApprover na WHERE na.TaxonomyId=t.TaxonomyId AND na.IsActive=1 ORDER BY na.ApproverUserId),
            (SELECT TOP 1 sa.ApproverUserId FROM dbo.Finance_SectionApprover  sa WHERE sa.SectionId=t.SectionId  AND sa.IsActive=1 ORDER BY sa.ApproverUserId))) AS ApproverName,
        CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.Finance_TaxonomyApprover na WHERE na.TaxonomyId=t.TaxonomyId AND na.IsActive=1) THEN 1 ELSE 0 END AS BIT) AS HasNodeOverride,
        CASE WHEN EXISTS (SELECT 1 FROM dbo.Finance_TaxonomyApprover na WHERE na.TaxonomyId=t.TaxonomyId AND na.IsActive=1) THEN N'node'
             WHEN EXISTS (SELECT 1 FROM dbo.Finance_SectionApprover  sa WHERE sa.SectionId=t.SectionId  AND sa.IsActive=1) THEN N'section'
             ELSE N'none' END AS Source,
        CASE WHEN EXISTS (SELECT 1 FROM dbo.Finance_TaxonomyApprover na WHERE na.TaxonomyId=t.TaxonomyId AND na.IsActive=1)
             THEN STUFF((SELECT N'|'+CAST(na.ApproverUserId AS NVARCHAR(20))+N':'+u.FullName
                         FROM dbo.Finance_TaxonomyApprover na JOIN dbo.Users u ON u.UserId=na.ApproverUserId
                         WHERE na.TaxonomyId=t.TaxonomyId AND na.IsActive=1
                         ORDER BY u.FullName FOR XML PATH(''),TYPE).value('.','NVARCHAR(MAX)'),1,1,N'')
             ELSE STUFF((SELECT N'|'+CAST(sa.ApproverUserId AS NVARCHAR(20))+N':'+u.FullName
                         FROM dbo.Finance_SectionApprover sa JOIN dbo.Users u ON u.UserId=sa.ApproverUserId
                         WHERE sa.SectionId=t.SectionId AND sa.IsActive=1
                         ORDER BY u.FullName FOR XML PATH(''),TYPE).value('.','NVARCHAR(MAX)'),1,1,N'')
        END AS ApproverMembers
    FROM dbo.Finance_Taxonomy t
    LEFT JOIN dbo.BusinessUnitDefinition b ON b.BusinessUnitId = t.BusinessUnitId
    WHERE t.IsActive = 1
      AND (@SectionId IS NULL OR t.SectionId = @SectionId)
      AND (@BusinessUnitId IS NULL OR t.BusinessUnitId = @BusinessUnitId)
      AND (@Search IS NULL OR @Search = N'' OR
           t.MainCatName LIKE N'%' + @Search + N'%' OR
           t.SubCatName  LIKE N'%' + @Search + N'%' OR
           t.ItemName    LIKE N'%' + @Search + N'%' OR
           b.BUCode      LIKE N'%' + @Search + N'%')
    ORDER BY t.SectionId, b.BUCode, t.MainCatName, t.SubCatName, t.ItemName;
END
GO

-- ─── 6. Complete: resolve the approver SET + snapshot it onto the task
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
    DECLARE @IsResubmit BIT = CASE WHEN @PriorApprStatus = N'Rejected' THEN 1 ELSE 0 END;

    IF @ReqAppr=1
    BEGIN
        -- Allowed approver SET: per-node override set -> section default set -> fallback.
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

        -- Primary (lowest id) drives the "assigned approver" column + notification.
        DECLARE @approver INT = (SELECT TOP 1 ApproverUserId FROM @set ORDER BY ApproverUserId);

        -- Snapshot the full set (refresh on resubmit).
        DELETE FROM dbo.Finance_TaskApprover WHERE TaskId=@TaskId;
        INSERT INTO dbo.Finance_TaskApprover (TaskId, ApproverUserId) SELECT @TaskId, ApproverUserId FROM @set;

        UPDATE dbo.Finance_TicketTasks
        SET Status=N'Awaiting Approval', ApprovalStatus=N'Pending', ApproverUserId=@approver,
            AwaitingApprovalSince=GETDATE(), CompletionRemarks=@Remarks, ModifiedDate=GETDATE()
        WHERE TaskId=@TaskId;

        -- Name(s) of all who can approve, for the timeline note.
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

-- ─── 7. Pending approval: show a task to ANYONE in its allowed set (+ admin)
CREATE OR ALTER PROCEDURE [dbo].[usp_FinanceTask_ListPendingApproval]
    @ApproverUserId INT, @IsAdmin BIT = 0
AS BEGIN
    SET NOCOUNT ON;
    SELECT t.TaskId, t.ParentWorkOrderId, wo.TITLE AS ParentTicketTitle, t.Title, t.Description,
        t.AssignedToUserId, ua.FullName AS AssignedToName, t.CreatedByUserId, uc.FullName AS CreatedByName,
        t.Status, t.DueDate, t.SlaText, t.CreatedDate, t.CompletedDate,
        COALESCE(c.CATEGORYNAME, ft.MainCatName) AS CategoryName, COALESCE(sc.NAME, ft.SubCatName) AS SubCategoryName, COALESCE(i.NAME, ft.ItemName) AS ItemName,
        t.RequiresApproval, t.ApprovalStatus, t.ApproverUserId, uap.FullName AS ApproverName, t.CompletionRemarks, t.IsMandatory,
        CASE WHEN t.DueDate IS NOT NULL AND t.DueDate < GETDATE() THEN 1 ELSE 0 END AS IsOverdue
    FROM dbo.Finance_TicketTasks t
    INNER JOIN dbo.Users ua ON t.AssignedToUserId=ua.UserId
    INNER JOIN dbo.Users uc ON t.CreatedByUserId=uc.UserId
    LEFT JOIN dbo.Users uap ON t.ApproverUserId=uap.UserId
    LEFT JOIN dbo.WorkOrder wo ON t.ParentWorkOrderId=wo.WORKORDERID
    LEFT JOIN dbo.CategoryDefinition c ON t.CategoryId=c.CATEGORYID
    LEFT JOIN dbo.SubCategoryDefinition sc ON t.SubCategoryId=sc.SUBCATEGORYID
    LEFT JOIN dbo.ItemDefinition i ON t.ItemId=i.ITEMID
    LEFT JOIN dbo.Finance_Taxonomy ft ON t.FinanceTaxonomyId=ft.TaxonomyId
    WHERE t.Status=N'Awaiting Approval'
      AND (@IsAdmin = 1
           OR EXISTS (SELECT 1 FROM dbo.Finance_TaskApprover ta WHERE ta.TaskId=t.TaskId AND ta.ApproverUserId=@ApproverUserId)
           OR (NOT EXISTS (SELECT 1 FROM dbo.Finance_TaskApprover ta2 WHERE ta2.TaskId=t.TaskId) AND t.ApproverUserId=@ApproverUserId))
    ORDER BY t.CreatedDate DESC;
END
GO

-- ─── 8. Approve/Reject: only someone in the allowed set (or admin) may act
CREATE OR ALTER PROCEDURE dbo.usp_FinanceTask_Approve
    @TaskId BIGINT, @ApproverUserId INT, @Approved BIT, @Remarks NVARCHAR(500)=NULL, @IsAdmin BIT = 0
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Parent BIGINT, @Title NVARCHAR(500), @Status NVARCHAR(30), @Since DATETIME, @Primary INT;
    SELECT @Parent=ParentWorkOrderId, @Title=Title, @Status=Status, @Since=AwaitingApprovalSince, @Primary=ApproverUserId
    FROM dbo.Finance_TicketTasks WHERE TaskId=@TaskId;
    IF @Parent IS NULL THROW 50030,'Task not found.',1;
    IF @Status <> N'Awaiting Approval' THROW 50034,'Task is not awaiting approval.',1;

    -- Any configured approver (snapshot set) OR the primary OR an admin may act.
    IF @IsAdmin = 0
       AND NOT EXISTS (SELECT 1 FROM dbo.Finance_TaskApprover ta WHERE ta.TaskId=@TaskId AND ta.ApproverUserId=@ApproverUserId)
       AND ISNULL(@Primary, -1) <> @ApproverUserId
        THROW 50036,'You are not an approver for this task.',1;

    DECLARE @who NVARCHAR(200)=(SELECT FullName FROM dbo.Users WHERE UserId=@ApproverUserId);
    DECLARE @Now DATETIME = GETDATE();

    DECLARE @PausedMin INT = CASE WHEN @Since IS NULL THEN 0 ELSE DATEDIFF(MINUTE, @Since, @Now) END;
    IF @PausedMin < 0 SET @PausedMin = 0;
    DECLARE @Dur NVARCHAR(40) =
          CASE WHEN @PausedMin>=1440 THEN CAST(@PausedMin/1440 AS NVARCHAR(10))+N'd ' ELSE N'' END
        + CASE WHEN (@PausedMin%1440)/60>0 THEN CAST((@PausedMin%1440)/60 AS NVARCHAR(10))+N'h ' ELSE N'' END
        + CAST(@PausedMin%60 AS NVARCHAR(10))+N'm';

    IF @PausedMin > 0
        UPDATE dbo.WorkOrder SET DUEBYTIME = DATEADD(MINUTE, @PausedMin, DUEBYTIME) WHERE WORKORDERID=@Parent AND DUEBYTIME IS NOT NULL;

    IF @Approved=1
    BEGIN
        -- Record the ACTUAL approver (whoever acted), not just the primary.
        UPDATE dbo.Finance_TicketTasks
        SET Status=N'Completed', ApprovalStatus=N'Approved', ApproverUserId=@ApproverUserId, ApprovedByUserId=@ApproverUserId,
            ApprovalDate=@Now, ApprovalRemarks=@Remarks, CompletedDate=@Now,
            AwaitingApprovalSince=NULL, ModifiedDate=@Now
        WHERE TaskId=@TaskId;
        INSERT INTO dbo.WO_update_history (WOID, Field_name, Field_desc, Old_value, New_nValue, Updated_by, Updated_on)
        VALUES (@Parent, N'Task Approved', N'Task approved', NULL,
                LEFT(N'Task "'+@Title+N'" approved by '+ISNULL(@who,N'?')+ISNULL(N': '+@Remarks,N''),300),
                CONVERT(VARCHAR(50),@ApproverUserId), @Now);
    END
    ELSE
    BEGIN
        UPDATE dbo.Finance_TicketTasks
        SET Status=N'In Progress', ApprovalStatus=N'Rejected', ApprovedByUserId=@ApproverUserId,
            ApprovalDate=@Now, ApprovalRemarks=@Remarks, AwaitingApprovalSince=NULL, ModifiedDate=@Now,
            DueDate = CASE WHEN @PausedMin>0 AND DueDate IS NOT NULL THEN DATEADD(MINUTE, @PausedMin, DueDate) ELSE DueDate END
        WHERE TaskId=@TaskId;
        INSERT INTO dbo.WO_update_history (WOID, Field_name, Field_desc, Old_value, New_nValue, Updated_by, Updated_on)
        VALUES (@Parent, N'Task Rejected', N'Task rejected', NULL, LEFT(N'Task "'+@Title+N'" rejected by '+ISNULL(@who,N'?')+ISNULL(N': '+@Remarks,N''),300), CONVERT(VARCHAR(50),@ApproverUserId), @Now);
    END

    IF @PausedMin > 0
        INSERT INTO dbo.WO_update_history (WOID, Field_name, Field_desc, Old_value, New_nValue, Updated_by, Updated_on)
        VALUES (@Parent, N'SLA Resumed', N'SLA resumed after approval', NULL,
                LEFT(N'SLA resumed; due date extended by '+@Dur+N' (approval wait)',300),
                CONVERT(VARCHAR(50),@ApproverUserId), @Now);
END
GO

-- ─── 9. Backfill: snapshot current pending tasks from their single approver
INSERT INTO dbo.Finance_TaskApprover (TaskId, ApproverUserId)
SELECT t.TaskId, t.ApproverUserId
FROM dbo.Finance_TicketTasks t
WHERE t.Status=N'Awaiting Approval' AND t.ApproverUserId IS NOT NULL
  AND NOT EXISTS (SELECT 1 FROM dbo.Finance_TaskApprover ta WHERE ta.TaskId=t.TaskId AND ta.ApproverUserId=t.ApproverUserId);
GO
