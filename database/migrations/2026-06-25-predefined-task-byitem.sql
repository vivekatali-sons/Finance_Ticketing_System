-- ============================================================================
-- Item-level (BU-agnostic) predefined-task management. Finance_Taxonomy is
-- per-BU, but a task definition is the same across BUs (only the APPROVER varies
-- per BU, handled in the Approvers config). So the admin manages tasks per ITEM:
-- list = distinct tasks across all of the item's BU nodes; set/remove apply to
-- ALL of them. No BU needed to view/edit tasks. Idempotent.
-- ============================================================================
CREATE OR ALTER PROCEDURE dbo.usp_Finance_PredefinedTask_ListByItem
    @SectionId INT, @MainCat NVARCHAR(200), @SubCat NVARCHAR(200), @Item NVARCHAR(200)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT MIN(pt.PredefinedTaskId) AS PredefinedTaskId, pt.TaskName,
           MAX(CAST(pt.IsMandatory AS INT)) AS IsMandatory,
           MAX(CAST(ISNULL(pt.AutoCreate, pt.IsMandatory) AS INT)) AS AutoCreate,
           MAX(CAST(ISNULL(pt.RequiresApproval, pt.IsMandatory) AS INT)) AS RequiresApproval,
           MIN(pt.SeqNo) AS SeqNo, MAX(pt.SlaDays) AS SlaDays, MAX(pt.Priority) AS Priority
    FROM dbo.Finance_PredefinedTask pt
    JOIN dbo.Finance_Taxonomy t ON t.TaxonomyId = pt.TaxonomyId
    WHERE t.SectionId = @SectionId AND t.MainCatName = @MainCat AND t.SubCatName = @SubCat AND t.ItemName = @Item AND pt.IsActive = 1
    GROUP BY pt.TaskName
    ORDER BY MIN(pt.SeqNo), pt.TaskName;
END
GO

CREATE OR ALTER PROCEDURE dbo.usp_Finance_PredefinedTask_SetByItem
    @SectionId INT, @MainCat NVARCHAR(200), @SubCat NVARCHAR(200), @Item NVARCHAR(200),
    @PrevTaskName NVARCHAR(400) = NULL, @TaskName NVARCHAR(400),
    @IsMandatory BIT = 1, @AutoCreate BIT = 0, @RequiresApproval BIT = 0, @SlaDays INT = 0, @Priority NVARCHAR(20) = NULL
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
            UPDATE dbo.Finance_PredefinedTask SET TaskName = @TaskName, IsMandatory = @IsMandatory, AutoCreate = @AutoCreate, RequiresApproval = @RequiresApproval, SlaText = @SlaText, SlaDays = ISNULL(@SlaDays, 0), Priority = @Priority, IsActive = 1 WHERE TaxonomyId = @tid AND TaskName = @key;
        ELSE
            INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive, AutoCreate, RequiresApproval)
            VALUES (@tid, @TaskName, @IsMandatory, ISNULL((SELECT MAX(SeqNo) FROM dbo.Finance_PredefinedTask WHERE TaxonomyId = @tid), 0) + 1, @SlaText, ISNULL(@SlaDays, 0), @Priority, NULL, 1, @AutoCreate, @RequiresApproval);
        FETCH NEXT FROM c INTO @tid;
    END
    CLOSE c; DEALLOCATE c;
END
GO

CREATE OR ALTER PROCEDURE dbo.usp_Finance_PredefinedTask_RemoveByItem
    @SectionId INT, @MainCat NVARCHAR(200), @SubCat NVARCHAR(200), @Item NVARCHAR(200), @TaskName NVARCHAR(400)
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE pt SET pt.IsActive = 0
    FROM dbo.Finance_PredefinedTask pt JOIN dbo.Finance_Taxonomy t ON t.TaxonomyId = pt.TaxonomyId
    WHERE t.SectionId = @SectionId AND t.MainCatName = @MainCat AND t.SubCatName = @SubCat AND t.ItemName = @Item AND pt.TaskName = @TaskName;
END
GO
