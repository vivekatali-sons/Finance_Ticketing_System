-- ============================================================================
-- Editable Task Assignment (Settings > Assignment > Task Assignment)
-- Makes the previously read-only Task-Assignment view editable (Admin/Manager/
-- Supervisor). Two pieces:
--   1. usp_Finance_TaskAssignment_List  — add AssigneeIds (CSV of user ids) so the
--      inline editor can seed the current pool without an extra round-trip.
--   2. usp_Finance_TaskAssignment_SetAssignees — assignees-ONLY update for a task
--      (does NOT touch flags/SLA, unlike usp_Finance_PredefinedTask_SetByItem),
--      cascades across every BU node of the item, and ENFORCES at least one
--      assignee (a task can never be left with an empty pool).
-- Idempotent (CREATE OR ALTER). Bodies reproduced from the live definitions.
-- ============================================================================

CREATE OR ALTER PROCEDURE dbo.usp_Finance_TaskAssignment_List AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        t.SectionId,
        s.Code            AS SectionCode,
        t.BusinessUnitId,
        bu.BUCode,
        bu.BusinessUnitName,
        t.MainCatName,
        t.SubCatName,
        t.ItemName,
        pt.PredefinedTaskId,
        pt.TaskName,
        pt.SeqNo,
        pt.IsMandatory,
        pt.RequiresApproval,
        pt.AutoCreate,
        pt.SlaText,
        pt.Priority,
        (SELECT STRING_AGG(a.AssigneeName, ' | ') WITHIN GROUP (ORDER BY a.SeqNo)
         FROM dbo.Finance_PredefinedTaskAssignee a
         WHERE a.PredefinedTaskId = pt.PredefinedTaskId AND a.IsActive = 1) AS Assignees,
        (SELECT COUNT(*) FROM dbo.Finance_PredefinedTaskAssignee a
         WHERE a.PredefinedTaskId = pt.PredefinedTaskId AND a.IsActive = 1) AS AssigneeCount,
        -- NEW: CSV of the active assignee user ids (for the inline editor to seed the picker).
        (SELECT STRING_AGG(CAST(a.AssigneeUserId AS NVARCHAR(20)), ',') WITHIN GROUP (ORDER BY a.SeqNo)
         FROM dbo.Finance_PredefinedTaskAssignee a
         WHERE a.PredefinedTaskId = pt.PredefinedTaskId AND a.IsActive = 1) AS AssigneeIds
    FROM dbo.Finance_PredefinedTask pt
    JOIN dbo.Finance_Taxonomy t   ON t.TaxonomyId = pt.TaxonomyId
    JOIN dbo.Finance_Section s    ON s.SectionId = t.SectionId
    LEFT JOIN dbo.BusinessUnitDefinition bu ON bu.BusinessUnitId = t.BusinessUnitId
    WHERE pt.IsActive = 1 AND t.IsActive = 1
    ORDER BY t.SectionId, bu.BUCode, t.MainCatName, t.SubCatName, t.ItemName, pt.SeqNo;
END
GO

-- Assignees-only update for a predefined task, cascaded across every BU node of the item.
-- Leaves all task FLAGS/SLA untouched. REJECTS an empty pool (min 1 assignee).
CREATE OR ALTER PROCEDURE dbo.usp_Finance_TaskAssignment_SetAssignees
    @SectionId       INT,
    @MainCat         NVARCHAR(200),
    @SubCat          NVARCHAR(200),
    @Item            NVARCHAR(200),
    @TaskName        NVARCHAR(400),
    @AssigneeIds     NVARCHAR(MAX),   -- CSV of user ids; must contain at least one
    @ChangedByUserId INT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET @TaskName = LTRIM(RTRIM(@TaskName));
    IF @TaskName = N'' THROW 50040, 'Task name is required.', 1;
    -- NEVER-BLANK RULE: a task must keep at least one assignee.
    IF @AssigneeIds IS NULL
       OR NOT EXISTS (SELECT 1 FROM STRING_SPLIT(@AssigneeIds, ',') WHERE LTRIM(RTRIM(value)) <> '')
        THROW 50042, 'A task must have at least one assignee.', 1;

    DECLARE @tid BIGINT, @touched INT = 0;
    DECLARE c CURSOR LOCAL FAST_FORWARD FOR
        SELECT TaxonomyId FROM dbo.Finance_Taxonomy
        WHERE SectionId = @SectionId AND MainCatName = @MainCat AND SubCatName = @SubCat AND ItemName = @Item AND IsActive = 1;
    OPEN c; FETCH NEXT FROM c INTO @tid;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        DECLARE @ptid INT = (SELECT MIN(PredefinedTaskId) FROM dbo.Finance_PredefinedTask
                             WHERE TaxonomyId = @tid AND TaskName = @TaskName AND IsActive = 1);
        IF @ptid IS NOT NULL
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
        END
        FETCH NEXT FROM c INTO @tid;
    END
    CLOSE c; DEALLOCATE c;

    IF @touched = 0 THROW 50043, 'Task not found for the given item.', 1;

    DECLARE @d NVARCHAR(1000) = @MainCat + N'/' + @SubCat + N'/' + @Item + N': task "' + @TaskName
        + N'" assignees updated across ' + CAST(@touched AS NVARCHAR(10)) + N' BU node(s)';
    EXEC dbo.usp_Finance_ConfigAudit_Log @EntityType = N'TaskAssignee', @EntityId = NULL, @Action = N'Set', @Detail = @d, @ChangedByUserId = @ChangedByUserId;
END
GO
