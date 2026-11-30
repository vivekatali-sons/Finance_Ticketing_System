-- =============================================================================
-- 2026-09-07 | Task Assignment tab: assignee edits must be PER BUSINESS UNIT
--
-- Bug (reported by Finance, Jeanar Malabanan, 2026-09-07): "Any changes made to the
-- assignment settings (TASK) for one BU, it applies to all business units."
--
-- Cause: usp_Finance_TaskAssignment_SetAssignees (2026-09-04) resolved the target by
-- Section + MainCat + SubCat + Item + TaskName and cascaded the new pool onto EVERY BU
-- node of that item, while Settings > Assignment > Task Assignment lists one row per BU
-- (each row is one Finance_PredefinedTask on one BU taxonomy node).
--
-- Fix: the API now passes the edited row's PredefinedTaskId and the SP updates ONLY that
-- task. The item-wide cascade survives as an explicit opt-in (@ApplyToAllBus = 1) and is
-- never the default. Audit detail names the BU that was changed.
--
-- NOT YET APPLIED. Pairs with backend (SetTaskAssigneesRequest.PredefinedTaskId) and
-- frontend (SLAManagementPage saveTaskAssignees) changes in the same patch.
-- =============================================================================
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

CREATE OR ALTER PROCEDURE dbo.usp_Finance_TaskAssignment_SetAssignees
    @SectionId        INT,
    @MainCat          NVARCHAR(200),
    @SubCat           NVARCHAR(200),
    @Item             NVARCHAR(200),
    @TaskName         NVARCHAR(400),
    @AssigneeIds      NVARCHAR(MAX),        -- CSV of user ids; must contain at least one
    @ChangedByUserId  INT = NULL,
    @PredefinedTaskId INT = NULL,           -- the Assignment-tab row being edited (ONE BU node)
    @ApplyToAllBus    BIT = 0               -- explicit opt-in for the old item-wide cascade
AS
BEGIN
    SET NOCOUNT ON;
    SET @TaskName = LTRIM(RTRIM(@TaskName));
    IF @TaskName = N'' THROW 50040, 'Task name is required.', 1;

    -- NEVER-BLANK RULE: a task must keep at least one assignee.
    IF @AssigneeIds IS NULL
       OR NOT EXISTS (SELECT 1 FROM STRING_SPLIT(@AssigneeIds, ',') WHERE LTRIM(RTRIM(value)) <> '')
        THROW 50042, 'A task must have at least one assignee.', 1;

    IF @PredefinedTaskId IS NULL AND @ApplyToAllBus = 0
        THROW 50044, 'Select the business-unit row to edit (PredefinedTaskId is required).', 1;

    -- Target task rows: exactly one (per-BU edit) or every BU node of the item (opt-in cascade).
    DECLARE @targets TABLE (PredefinedTaskId INT PRIMARY KEY, BUCode NVARCHAR(50) NULL);

    IF @PredefinedTaskId IS NOT NULL
        INSERT INTO @targets (PredefinedTaskId, BUCode)
        SELECT pt.PredefinedTaskId, bu.BUCode
        FROM dbo.Finance_PredefinedTask pt
        JOIN dbo.Finance_Taxonomy t ON t.TaxonomyId = pt.TaxonomyId
        LEFT JOIN dbo.BusinessUnitDefinition bu ON bu.BusinessUnitId = t.BusinessUnitId
        WHERE pt.PredefinedTaskId = @PredefinedTaskId AND pt.IsActive = 1
          -- the id must belong to the row the user is looking at
          AND t.SectionId = @SectionId AND t.ItemName = @Item AND pt.TaskName = @TaskName;
    ELSE
        INSERT INTO @targets (PredefinedTaskId, BUCode)
        SELECT MIN(pt.PredefinedTaskId), MAX(bu.BUCode)
        FROM dbo.Finance_Taxonomy t
        JOIN dbo.Finance_PredefinedTask pt ON pt.TaxonomyId = t.TaxonomyId AND pt.TaskName = @TaskName AND pt.IsActive = 1
        LEFT JOIN dbo.BusinessUnitDefinition bu ON bu.BusinessUnitId = t.BusinessUnitId
        WHERE t.SectionId = @SectionId AND t.MainCatName = @MainCat AND t.SubCatName = @SubCat
          AND t.ItemName = @Item AND t.IsActive = 1
        GROUP BY t.TaxonomyId;

    IF NOT EXISTS (SELECT 1 FROM @targets) THROW 50043, 'Task not found for the given item.', 1;

    DECLARE @ptid INT, @bu NVARCHAR(50), @touched INT = 0, @bus NVARCHAR(400) = N'';
    DECLARE c CURSOR LOCAL FAST_FORWARD FOR SELECT PredefinedTaskId, BUCode FROM @targets;
    OPEN c; FETCH NEXT FROM c INTO @ptid, @bu;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        UPDATE dbo.Finance_PredefinedTaskAssignee SET IsActive = 0 WHERE PredefinedTaskId = @ptid;

        ;WITH ids AS (SELECT LTRIM(RTRIM(value)) AS uid, ROW_NUMBER() OVER (ORDER BY (SELECT 1)) AS seq
                      FROM STRING_SPLIT(@AssigneeIds, ',') WHERE LTRIM(RTRIM(value)) <> '')
        MERGE dbo.Finance_PredefinedTaskAssignee AS tgt
        USING (SELECT CAST(uid AS INT) AS AssigneeUserId, seq,
                      (SELECT FullName FROM dbo.Users u WHERE u.UserId = CAST(ids.uid AS INT)) AS AssigneeName
               FROM ids) AS src
        ON tgt.PredefinedTaskId = @ptid AND tgt.AssigneeUserId = src.AssigneeUserId
        WHEN MATCHED THEN UPDATE SET IsActive = 1, SeqNo = src.seq, AssigneeName = src.AssigneeName
        WHEN NOT MATCHED THEN INSERT (PredefinedTaskId, AssigneeName, AssigneeUserId, SeqNo, IsActive)
             VALUES (@ptid, src.AssigneeName, src.AssigneeUserId, src.seq, 1);

        SET @touched = @touched + 1;
        SET @bus = @bus + CASE WHEN @bus = N'' THEN N'' ELSE N', ' END + ISNULL(@bu, N'(no BU)');
        FETCH NEXT FROM c INTO @ptid, @bu;
    END
    CLOSE c; DEALLOCATE c;

    DECLARE @d NVARCHAR(1000) = @MainCat + N'/' + @SubCat + N'/' + @Item + N': task "' + @TaskName
        + N'" assignees set for BU ' + @bus + N' (' + CAST(@touched AS NVARCHAR(10)) + N' node(s))';
    EXEC dbo.usp_Finance_ConfigAudit_Log @EntityType = N'TaskAssignee', @EntityId = @PredefinedTaskId,
         @Action = N'Set', @Detail = @d, @ChangedByUserId = @ChangedByUserId;
END
GO
