-- =============================================================================
-- 2026-07-14 | Task assignment + approver pool editable from the Taxonomy Edit-Task modal
--
-- Ports the Marketing Service Desk pattern into Finance: the Edit-Task modal in
-- Settings > Taxonomy now sets the task's ASSIGNEE pool (round-robin auto-assign) and
-- the item's APPROVER pool (any one can approve) directly, instead of only via the
-- separate Assignment/Approvers tabs.
--
--   * usp_Finance_PredefinedTask_SetByItem  + @AssigneeIds CSV; syncs
--     Finance_PredefinedTaskAssignee for each matched task (cascades across BU nodes,
--     like the existing attachment cascade). NULL = leave pool untouched, '' = clear.
--   * usp_Finance_PredefinedTask_ListByItem returns Assignees (names) + AssigneeIds.
--   * usp_Finance_TaxonomyApprover_ListByItem  (new) distinct approver pool for an item.
--   * usp_Finance_TaxonomyApprover_SetManyByItem (new) replaces the item's approver
--     pool across ALL its BU taxonomy nodes (Finance items are per-BU).
--
-- E2E verified via the live API: save->read round-trip for assignees + approvers,
-- plus replace + clear paths. APPLIED LIVE on FSS_ServiceDesk_V2 @ 10.171.1.2.
-- =============================================================================

-- ── by-item set (Edit Task modal) + cascade to open instances ──
CREATE OR ALTER PROCEDURE dbo.usp_Finance_PredefinedTask_SetByItem
    @SectionId INT, @MainCat NVARCHAR(200), @SubCat NVARCHAR(200), @Item NVARCHAR(200),
    @PrevTaskName NVARCHAR(400) = NULL, @TaskName NVARCHAR(400),
    @IsMandatory BIT = 1, @AutoCreate BIT = 0, @RequiresApproval BIT = 0, @AttachmentsRequired BIT = 0,
    @SlaDays INT = 0, @Priority NVARCHAR(20) = NULL,
    @AssigneeIds NVARCHAR(MAX) = NULL,   -- CSV of user ids; NULL = leave pool untouched, '' = clear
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

        -- Sync the predefined-task ASSIGNEE pool (Finance_PredefinedTaskAssignee) for this node's
        -- task row. NULL @AssigneeIds means 'not part of this save' (leave the pool as-is).
        IF @AssigneeIds IS NOT NULL
        BEGIN
            DECLARE @ptid INT = (SELECT MIN(PredefinedTaskId) FROM dbo.Finance_PredefinedTask WHERE TaxonomyId=@tid AND TaskName=@TaskName);
            IF @ptid IS NOT NULL
            BEGIN
                UPDATE dbo.Finance_PredefinedTaskAssignee SET IsActive=0 WHERE PredefinedTaskId=@ptid;
                ;WITH ids AS (SELECT LTRIM(RTRIM(value)) AS uid, ROW_NUMBER() OVER (ORDER BY (SELECT 1)) AS seq
                              FROM STRING_SPLIT(@AssigneeIds, ',') WHERE LTRIM(RTRIM(value)) <> '')
                MERGE dbo.Finance_PredefinedTaskAssignee AS tgt
                USING (SELECT CAST(uid AS INT) AS AssigneeUserId, seq,
                              (SELECT FullName FROM dbo.Users u WHERE u.UserId=CAST(ids.uid AS INT)) AS AssigneeName
                       FROM ids) AS src
                ON tgt.PredefinedTaskId=@ptid AND tgt.AssigneeUserId=src.AssigneeUserId
                WHEN MATCHED THEN UPDATE SET IsActive=1, SeqNo=src.seq, AssigneeName=src.AssigneeName
                WHEN NOT MATCHED THEN INSERT (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive)
                     VALUES (@ptid, src.AssigneeName, src.AssigneeUserId, src.seq, 1);
            END
        END

        FETCH NEXT FROM c INTO @tid;
    END
    CLOSE c; DEALLOCATE c;
    DECLARE @d NVARCHAR(1000) = @MainCat + N'/' + @SubCat + N'/' + @Item + N': task "' + @TaskName + N'" saved (auto=' + CAST(@AutoCreate AS NVARCHAR(1)) + N', approval=' + CAST(@RequiresApproval AS NVARCHAR(1)) + N', attachReq=' + CAST(@AttachmentsRequired AS NVARCHAR(1)) + N')';
    EXEC dbo.usp_Finance_ConfigAudit_Log @EntityType = N'Task', @EntityId = NULL, @Action = N'Set', @Detail = @d, @ChangedByUserId = @ChangedByUserId;
END
GO


CREATE OR ALTER PROCEDURE dbo.usp_Finance_PredefinedTask_ListByItem
    @SectionId INT, @MainCat NVARCHAR(200), @SubCat NVARCHAR(200), @Item NVARCHAR(200)
AS BEGIN SET NOCOUNT ON;
  ;WITH agg AS (
    SELECT pt.TaskName, MIN(pt.PredefinedTaskId) AS PredefinedTaskId,
           MAX(CAST(pt.IsMandatory AS INT)) AS IsMandatory,
           MAX(CAST(ISNULL(pt.AutoCreate,pt.IsMandatory) AS INT)) AS AutoCreate,
           MAX(CAST(ISNULL(pt.RequiresApproval,pt.IsMandatory) AS INT)) AS RequiresApproval,
           MAX(CAST(ISNULL(pt.AttachmentsRequired,0) AS INT)) AS AttachmentsRequired,
           MIN(pt.SeqNo) AS SeqNo, MAX(pt.SlaDays) AS SlaDays, MAX(pt.Priority) AS Priority
    FROM dbo.Finance_PredefinedTask pt JOIN dbo.Finance_Taxonomy t ON t.TaxonomyId=pt.TaxonomyId
    WHERE t.SectionId=@SectionId AND t.MainCatName=@MainCat AND t.SubCatName=@SubCat AND t.ItemName=@Item AND pt.IsActive=1
    GROUP BY pt.TaskName)
  SELECT agg.PredefinedTaskId, agg.TaskName, agg.IsMandatory, agg.AutoCreate, agg.RequiresApproval,
         agg.AttachmentsRequired, agg.SeqNo, agg.SlaDays, agg.Priority,
         STUFF((SELECT ',' + pa.AssigneeName FROM dbo.Finance_PredefinedTaskAssignee pa
                WHERE pa.PredefinedTaskId=agg.PredefinedTaskId AND pa.IsActive=1 ORDER BY pa.SeqNo
                FOR XML PATH(''), TYPE).value('.','NVARCHAR(MAX)'),1,1,'') AS Assignees,
         STUFF((SELECT ',' + CAST(pa.AssigneeUserId AS NVARCHAR(20)) FROM dbo.Finance_PredefinedTaskAssignee pa
                WHERE pa.PredefinedTaskId=agg.PredefinedTaskId AND pa.IsActive=1 ORDER BY pa.SeqNo
                FOR XML PATH(''), TYPE).value('.','NVARCHAR(MAX)'),1,1,'') AS AssigneeIds
  FROM agg ORDER BY agg.SeqNo, agg.TaskName;
END
GO


CREATE OR ALTER PROCEDURE dbo.usp_Finance_TaxonomyApprover_ListByItem
    @SectionId INT, @MainCat NVARCHAR(200), @SubCat NVARCHAR(200), @Item NVARCHAR(200)
AS BEGIN SET NOCOUNT ON;
  SELECT DISTINCT ta.ApproverUserId AS UserId, u.FullName
  FROM dbo.Finance_TaxonomyApprover ta
  JOIN dbo.Finance_Taxonomy t ON t.TaxonomyId=ta.TaxonomyId
  JOIN dbo.Users u ON u.UserId=ta.ApproverUserId
  WHERE ta.IsActive=1 AND t.SectionId=@SectionId AND t.MainCatName=@MainCat AND t.SubCatName=@SubCat AND t.ItemName=@Item
  ORDER BY u.FullName;
END
GO


CREATE OR ALTER PROCEDURE dbo.usp_Finance_TaxonomyApprover_SetManyByItem
    @SectionId INT, @MainCat NVARCHAR(200), @SubCat NVARCHAR(200), @Item NVARCHAR(200),
    @UserIds NVARCHAR(MAX) = NULL, @ChangedByUserId INT = NULL
AS BEGIN SET NOCOUNT ON;
  IF @UserIds IS NULL RETURN;   -- not part of this save
  DECLARE @nodes TABLE (TaxonomyId BIGINT);
  INSERT INTO @nodes SELECT TaxonomyId FROM dbo.Finance_Taxonomy
    WHERE SectionId=@SectionId AND MainCatName=@MainCat AND SubCatName=@SubCat AND ItemName=@Item;

  -- Deactivate current pool on every BU node of this item.
  UPDATE ta SET ta.IsActive=0 FROM dbo.Finance_TaxonomyApprover ta
    WHERE ta.TaxonomyId IN (SELECT TaxonomyId FROM @nodes);

  -- Re-apply the chosen pool to every BU node.
  ;WITH ids AS (SELECT DISTINCT CAST(LTRIM(RTRIM(value)) AS INT) AS uid
                FROM STRING_SPLIT(@UserIds, ',') WHERE LTRIM(RTRIM(value)) <> '')
  MERGE dbo.Finance_TaxonomyApprover AS tgt
  USING (SELECT n.TaxonomyId, i.uid FROM @nodes n CROSS JOIN ids i) AS src
  ON tgt.TaxonomyId=src.TaxonomyId AND tgt.ApproverUserId=src.uid
  WHEN MATCHED THEN UPDATE SET IsActive=1
  WHEN NOT MATCHED THEN INSERT (TaxonomyId, ApproverUserId, IsActive) VALUES (src.TaxonomyId, src.uid, 1);

  DECLARE @d NVARCHAR(1000)=@MainCat+N'/'+@SubCat+N'/'+@Item+N': approver pool set ('+ISNULL(@UserIds,N'')+N')';
  EXEC dbo.usp_Finance_ConfigAudit_Log @EntityType=N'Approver', @EntityId=NULL, @Action=N'SetMany', @Detail=@d, @ChangedByUserId=@ChangedByUserId;
END
GO

