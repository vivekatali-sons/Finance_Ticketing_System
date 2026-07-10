-- ============================================================================
-- Edit (rename / enable-disable, NO delete) a Category / Sub-Category / Item,
-- item-level (BU-agnostic) across both trees, every change audited. Plus audit
-- on the by-item task set/remove. Audit table = Finance_ConfigAudit (who/what/when).
-- ============================================================================
CREATE OR ALTER PROCEDURE dbo.usp_Finance_TaxonomyNode_Edit
    @SectionId INT, @Level NVARCHAR(10),      -- 'cat' | 'sub' | 'item'
    @MainCat NVARCHAR(200), @SubCat NVARCHAR(200) = NULL, @Item NVARCHAR(200) = NULL,
    @NewName NVARCHAR(200) = NULL, @IsActive BIT = NULL, @ChangedByUserId INT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @secCode NVARCHAR(20) = (SELECT Code FROM dbo.Finance_Section WHERE SectionId = @SectionId);
    DECLARE @detail NVARCHAR(1000), @act NVARCHAR(30);

    -- 1) Enable / disable first (keyed by current names; cascades to children for cat/sub).
    IF @IsActive IS NOT NULL
    BEGIN
        IF @Level = 'cat'       UPDATE dbo.Finance_Taxonomy SET IsActive = @IsActive WHERE SectionId = @SectionId AND MainCatName = @MainCat;
        ELSE IF @Level = 'sub'  UPDATE dbo.Finance_Taxonomy SET IsActive = @IsActive WHERE SectionId = @SectionId AND MainCatName = @MainCat AND SubCatName = @SubCat;
        ELSE IF @Level = 'item' UPDATE dbo.Finance_Taxonomy SET IsActive = @IsActive WHERE SectionId = @SectionId AND MainCatName = @MainCat AND SubCatName = @SubCat AND ItemName = @Item;
        SET @act = CASE WHEN @IsActive = 1 THEN N'Enable' ELSE N'Disable' END;
        SET @detail = @secCode + N' ' + @Level + N' "' + COALESCE(@Item, @SubCat, @MainCat) + N'" ' + CASE WHEN @IsActive = 1 THEN N'enabled' ELSE N'disabled' END;
        EXEC dbo.usp_Finance_ConfigAudit_Log @EntityType = N'Taxonomy', @EntityId = NULL, @Action = @act, @Detail = @detail, @ChangedByUserId = @ChangedByUserId;
    END

    -- 2) Rename (old -> new) across both trees.
    IF @NewName IS NOT NULL AND LTRIM(RTRIM(@NewName)) <> N'' AND @NewName <> COALESCE(@Item, @SubCat, @MainCat)
    BEGIN
        SET @NewName = LTRIM(RTRIM(@NewName));
        IF @Level = 'cat'
        BEGIN
            UPDATE dbo.Finance_Taxonomy SET MainCatName = @NewName WHERE SectionId = @SectionId AND MainCatName = @MainCat;
            UPDATE dbo.CategoryDefinition SET CATEGORYNAME = @secCode + N' - ' + @NewName WHERE CATEGORYNAME = @secCode + N' - ' + @MainCat;
            SET @detail = @secCode + N' category "' + @MainCat + N'" renamed to "' + @NewName + N'"';
        END
        ELSE IF @Level = 'sub'
        BEGIN
            UPDATE dbo.Finance_Taxonomy SET SubCatName = @NewName WHERE SectionId = @SectionId AND MainCatName = @MainCat AND SubCatName = @SubCat;
            -- Global tree groups categories differently from Finance_Taxonomy, so match
            -- by section + leaf name (not the divergent category grouping).
            UPDATE sc SET sc.NAME = @NewName FROM dbo.SubCategoryDefinition sc JOIN dbo.CategoryDefinition c ON c.CATEGORYID = sc.CATEGORYID
                WHERE c.CATEGORYNAME LIKE @secCode + N' - %' AND sc.NAME = @SubCat;
            SET @detail = @secCode + N'/' + @MainCat + N' sub "' + @SubCat + N'" renamed to "' + @NewName + N'"';
        END
        ELSE IF @Level = 'item'
        BEGIN
            UPDATE dbo.Finance_Taxonomy SET ItemName = @NewName WHERE SectionId = @SectionId AND MainCatName = @MainCat AND SubCatName = @SubCat AND ItemName = @Item;
            UPDATE it SET it.NAME = @NewName FROM dbo.ItemDefinition it
                JOIN dbo.SubCategoryDefinition sc ON sc.SUBCATEGORYID = it.SUBCATEGORYID
                JOIN dbo.CategoryDefinition c ON c.CATEGORYID = sc.CATEGORYID
                WHERE c.CATEGORYNAME LIKE @secCode + N' - %' AND sc.NAME = @SubCat AND it.NAME = @Item;
            SET @detail = @secCode + N'/' + @MainCat + N'/' + @SubCat + N' item "' + @Item + N'" renamed to "' + @NewName + N'"';
        END
        EXEC dbo.usp_Finance_ConfigAudit_Log @EntityType = N'Taxonomy', @EntityId = NULL, @Action = N'Rename', @Detail = @detail, @ChangedByUserId = @ChangedByUserId;
    END
END
GO

-- Re-create the by-item task SPs WITH audit (who/what) + @ChangedByUserId.
CREATE OR ALTER PROCEDURE dbo.usp_Finance_PredefinedTask_SetByItem
    @SectionId INT, @MainCat NVARCHAR(200), @SubCat NVARCHAR(200), @Item NVARCHAR(200),
    @PrevTaskName NVARCHAR(400) = NULL, @TaskName NVARCHAR(400),
    @IsMandatory BIT = 1, @AutoCreate BIT = 0, @RequiresApproval BIT = 0, @SlaDays INT = 0, @Priority NVARCHAR(20) = NULL,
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
            UPDATE dbo.Finance_PredefinedTask SET TaskName = @TaskName, IsMandatory = @IsMandatory, AutoCreate = @AutoCreate, RequiresApproval = @RequiresApproval, SlaText = @SlaText, SlaDays = ISNULL(@SlaDays, 0), Priority = @Priority, IsActive = 1 WHERE TaxonomyId = @tid AND TaskName = @key;
        ELSE
            INSERT INTO dbo.Finance_PredefinedTask (TaxonomyId, TaskName, IsMandatory, SeqNo, SlaText, SlaDays, Priority, AttachmentsHint, IsActive, AutoCreate, RequiresApproval)
            VALUES (@tid, @TaskName, @IsMandatory, ISNULL((SELECT MAX(SeqNo) FROM dbo.Finance_PredefinedTask WHERE TaxonomyId = @tid), 0) + 1, @SlaText, ISNULL(@SlaDays, 0), @Priority, NULL, 1, @AutoCreate, @RequiresApproval);
        FETCH NEXT FROM c INTO @tid;
    END
    CLOSE c; DEALLOCATE c;
    DECLARE @d NVARCHAR(1000) = @MainCat + N'/' + @SubCat + N'/' + @Item + N': task "' + @TaskName + N'" saved (auto=' + CAST(@AutoCreate AS NVARCHAR(1)) + N', approval=' + CAST(@RequiresApproval AS NVARCHAR(1)) + N')';
    EXEC dbo.usp_Finance_ConfigAudit_Log @EntityType = N'Task', @EntityId = NULL, @Action = N'Set', @Detail = @d, @ChangedByUserId = @ChangedByUserId;
END
GO

CREATE OR ALTER PROCEDURE dbo.usp_Finance_PredefinedTask_RemoveByItem
    @SectionId INT, @MainCat NVARCHAR(200), @SubCat NVARCHAR(200), @Item NVARCHAR(200), @TaskName NVARCHAR(400), @ChangedByUserId INT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE pt SET pt.IsActive = 0
    FROM dbo.Finance_PredefinedTask pt JOIN dbo.Finance_Taxonomy t ON t.TaxonomyId = pt.TaxonomyId
    WHERE t.SectionId = @SectionId AND t.MainCatName = @MainCat AND t.SubCatName = @SubCat AND t.ItemName = @Item AND pt.TaskName = @TaskName;
    DECLARE @d NVARCHAR(1000) = @MainCat + N'/' + @SubCat + N'/' + @Item + N': task "' + @TaskName + N'" removed';
    EXEC dbo.usp_Finance_ConfigAudit_Log @EntityType = N'Task', @EntityId = NULL, @Action = N'Remove', @Detail = @d, @ChangedByUserId = @ChangedByUserId;
END
GO
