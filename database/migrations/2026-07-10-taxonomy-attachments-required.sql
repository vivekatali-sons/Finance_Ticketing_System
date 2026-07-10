-- =============================================================================
-- 2026-07-10 | Attachments-Required moves into the Taxonomy tab
--
-- CONTEXT (verified against prod before writing this):
--   There are THREE unrelated AttachmentsRequired columns in this database.
--     * Finance_CategoryConfig.AttachmentsRequired  <- what Settings > Categories writes.
--       READ BY NOTHING AT RUNTIME. usp_WorkOrder_Create never looks at it. Dead metadata.
--     * Finance_Taxonomy.AttachmentsRequired        <- the REAL create-time gate. Read by
--       usp_Finance_Taxonomy_Items -> TicketCreatePage, which requires a file before submit.
--     * Finance_PredefinedTask / Finance_TicketTasks.AttachmentsRequired <- a DIFFERENT gate,
--       enforced server-side at TASK COMPLETION (usp_FinanceTask_Complete THROW 50036).
--       NOT TOUCHED HERE. There is no copy path between them.
--
-- WHAT THIS DOES
--   1. usp_Finance_TaxonomyNode_Edit gains @AttachmentsRequired BIT = NULL, cascading per
--      level exactly like the existing @IsActive block (a category spans many rows, one per
--      item x business unit). NULL = "not part of this edit", so a rename never clobbers it.
--   2. usp_Finance_Taxonomy_Browse returns a MIN + MAX rollup per node so the admin tree can
--      show required / optional / MIXED instead of pretending a mixed node is uniform.
--
-- WHAT THIS DELIBERATELY DOES NOT DO
--   It does NOT migrate the 10 Finance_CategoryConfig rows that currently read
--   AttachmentsRequired = 1. Doing so would flip 110 taxonomy leaves from 0 to 1 and START
--   forcing users to attach a file when raising tickets in those categories | new enforcement
--   that does not exist today, introduced mid-golive. The old tab's toggles were never
--   enforced, so nothing is lost by leaving them behind. If that enforcement IS wanted, run
--   the commented-out block at the bottom of this file, deliberately.
--
-- Both changes are additive and backward compatible: existing callers pass neither new
-- parameter, and the extra browse columns are ignored by a caller that does not select them.
-- APPLIED LIVE on FSS_ServiceDesk_V2 @ 10.171.1.2 on 2026-07-10.
-- =============================================================================

-- ---------------------------------------------------------------------------
-- 1. Node edit: rename / enable-disable / attachments-required, all audited.
-- ---------------------------------------------------------------------------
CREATE OR ALTER PROCEDURE dbo.usp_Finance_TaxonomyNode_Edit
    @SectionId INT, @Level NVARCHAR(10),      -- 'cat' | 'sub' | 'item'
    @MainCat NVARCHAR(200), @SubCat NVARCHAR(200) = NULL, @Item NVARCHAR(200) = NULL,
    @NewName NVARCHAR(200) = NULL, @IsActive BIT = NULL,
    @AttachmentsRequired BIT = NULL,
    @ChangedByUserId INT = NULL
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

    -- 1b) Attachment-required at TICKET CREATION. Same cascade shape as IsActive: a category
    -- is a virtual grouping over many leaf rows (one per item x business unit), so a single
    -- toggle fans out to all of them, exactly as enable/disable and rename already do.
    IF @AttachmentsRequired IS NOT NULL
    BEGIN
        IF @Level = 'cat'       UPDATE dbo.Finance_Taxonomy SET AttachmentsRequired = @AttachmentsRequired WHERE SectionId = @SectionId AND MainCatName = @MainCat;
        ELSE IF @Level = 'sub'  UPDATE dbo.Finance_Taxonomy SET AttachmentsRequired = @AttachmentsRequired WHERE SectionId = @SectionId AND MainCatName = @MainCat AND SubCatName = @SubCat;
        ELSE IF @Level = 'item' UPDATE dbo.Finance_Taxonomy SET AttachmentsRequired = @AttachmentsRequired WHERE SectionId = @SectionId AND MainCatName = @MainCat AND SubCatName = @SubCat AND ItemName = @Item;
        SET @act = N'Attachments';
        SET @detail = @secCode + N' ' + @Level + N' "' + COALESCE(@Item, @SubCat, @MainCat) + N'" attachments ' + CASE WHEN @AttachmentsRequired = 1 THEN N'required' ELSE N'optional' END;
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

-- ---------------------------------------------------------------------------
-- 2. Browse: per-node attachment rollup so the tree can show a MIXED state.
--    AnyRequired = MAX, AllRequired = MIN. A category whose items disagree shows as mixed
--    rather than silently claiming to be uniform.
-- ---------------------------------------------------------------------------
CREATE OR ALTER PROCEDURE dbo.usp_Finance_Taxonomy_Browse
    @SectionId INT, @MainCat NVARCHAR(200) = NULL, @SubCat NVARCHAR(200) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF @MainCat IS NULL
        SELECT MainCatName AS Name,
               MAX(CAST(ISNULL(AttachmentsRequired, 0) AS INT)) AS AnyRequired,
               MIN(CAST(ISNULL(AttachmentsRequired, 0) AS INT)) AS AllRequired
        FROM dbo.Finance_Taxonomy
        WHERE SectionId = @SectionId AND IsActive = 1
        GROUP BY MainCatName ORDER BY MIN(ISNULL(DisplayOrder, 999999)), MainCatName;
    ELSE IF @SubCat IS NULL
        SELECT SubCatName AS Name,
               MAX(CAST(ISNULL(AttachmentsRequired, 0) AS INT)) AS AnyRequired,
               MIN(CAST(ISNULL(AttachmentsRequired, 0) AS INT)) AS AllRequired
        FROM dbo.Finance_Taxonomy
        WHERE SectionId = @SectionId AND MainCatName = @MainCat AND IsActive = 1
        GROUP BY SubCatName ORDER BY MIN(ISNULL(DisplayOrder, 999999)), SubCatName;
    ELSE
        SELECT ItemName AS Name,
               MAX(CAST(ISNULL(AttachmentsRequired, 0) AS INT)) AS AnyRequired,
               MIN(CAST(ISNULL(AttachmentsRequired, 0) AS INT)) AS AllRequired
        FROM dbo.Finance_Taxonomy
        WHERE SectionId = @SectionId AND MainCatName = @MainCat AND SubCatName = @SubCat AND IsActive = 1
        GROUP BY ItemName ORDER BY MIN(ISNULL(DisplayOrder, 999999)), ItemName;
END
GO

-- ---------------------------------------------------------------------------
-- OPTIONAL, NOT RUN. Carry the 10 legacy Finance_CategoryConfig flags onto the taxonomy.
-- This FLIPS 110 leaves from 0 -> 1 and starts REQUIRING an attachment at ticket creation
-- for AP Payments / AP Invoice Booking / FA Asset Capitalisation / AP Petty Cash /
-- AP Vendor Management / FA Asset Disposal / BRS Postings / FA Asset Creation.
-- The legacy flags were never enforced, so this is NEW enforcement, not a restoration.
-- 'Account Payable' (CategoryId 1) has no taxonomy counterpart and cannot be carried over.
-- Run only if that enforcement is actually wanted.
--
-- UPDATE t SET t.AttachmentsRequired = 1
-- FROM   dbo.Finance_Taxonomy        t
-- JOIN   dbo.Finance_Section         s  ON s.SectionId = t.SectionId
-- JOIN   dbo.CategoryDefinition      cd ON cd.CATEGORYNAME = s.Code + ' - ' + t.MainCatName
-- JOIN   dbo.Finance_CategoryConfig  fc ON fc.CategoryId = cd.CATEGORYID
-- WHERE  fc.AttachmentsRequired = 1 AND t.AttachmentsRequired = 0;   -- 109 rows
--
-- -- 'FA - GL Postings' bridges only by hand: the taxonomy spells it 'FA GL postings'.
-- UPDATE t SET t.AttachmentsRequired = 1
-- FROM dbo.Finance_Taxonomy t JOIN dbo.Finance_Section s ON s.SectionId = t.SectionId
-- WHERE s.Code = 'FA' AND t.MainCatName = 'FA GL postings' AND t.AttachmentsRequired = 0;  -- 1 row
-- ---------------------------------------------------------------------------
