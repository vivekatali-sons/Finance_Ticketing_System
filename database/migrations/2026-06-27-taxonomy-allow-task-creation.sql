-- =============================================================================
-- 2026-06-27-taxonomy-allow-task-creation.sql
--
-- Per-item control over whether the ticket "Add Task" button is shown. Some
-- taxonomy items (cat/sub-cat/item) should not allow any task creation at all
-- (no predefined tasks AND no manual add). This adds a flag the admin can toggle
-- from Settings -> Taxonomy at the item level.
--
--   AllowTaskCreation = 1 (default) -> Add Task button shown on tickets for the item
--                     = 0           -> Add Task button hidden
--
-- The flag lives on Finance_Taxonomy (per-BU node) but is toggled at the ITEM
-- level (all BU nodes for a Section/MainCat/SubCat/Item at once), matching how
-- predefined tasks are managed (usp_Finance_PredefinedTask_*ByItem).
-- =============================================================================
SET XACT_ABORT ON;
SET NOCOUNT ON;
GO

-- 1. Column (fast metadata-only add: NOT NULL with a constant default)
IF COL_LENGTH('dbo.Finance_Taxonomy', 'AllowTaskCreation') IS NULL
BEGIN
    ALTER TABLE dbo.Finance_Taxonomy
        ADD AllowTaskCreation BIT NOT NULL CONSTRAINT DF_FinTax_AllowTasks DEFAULT (1);
END
GO

-- 2. Item-level toggle (applies to every BU node for the item)
CREATE OR ALTER PROCEDURE dbo.usp_Finance_Taxonomy_SetAllowTasks
    @SectionId INT,
    @MainCat   NVARCHAR(200),
    @SubCat    NVARCHAR(200),
    @Item      NVARCHAR(300),
    @Allow     BIT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE dbo.Finance_Taxonomy
        SET AllowTaskCreation = @Allow
    WHERE SectionId  = @SectionId
      AND MainCatName = @MainCat
      AND SubCatName  = @SubCat
      AND ItemName    = @Item;
    SELECT @@ROWCOUNT AS Updated;
END
GO

-- 3. Item-level read (MIN across BU nodes: off if any node is off; default 1 if absent)
CREATE OR ALTER PROCEDURE dbo.usp_Finance_Taxonomy_GetAllowTasks
    @SectionId INT,
    @MainCat   NVARCHAR(200),
    @SubCat    NVARCHAR(200),
    @Item      NVARCHAR(300)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT ISNULL(CAST(MIN(CAST(AllowTaskCreation AS INT)) AS BIT), 1) AS AllowTaskCreation
    FROM dbo.Finance_Taxonomy
    WHERE SectionId  = @SectionId
      AND MainCatName = @MainCat
      AND SubCatName  = @SubCat
      AND ItemName    = @Item;
END
GO

PRINT 'Finance_Taxonomy.AllowTaskCreation + get/set SPs applied.';
GO
