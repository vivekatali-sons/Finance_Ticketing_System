-- ============================================================================
-- 2026-06-10  ·  Business Unit short codes (BU Code)
-- ============================================================================
-- Adds a short-code column (BUCode) to BusinessUnitDefinition, threads it
-- through the CRUD stored procedures, and reseeds the canonical BU list with
-- the finance-provided codes + legal names. The codes are also used on the
-- New Ticket form so the BU dropdown is searchable by code.
--
-- Idempotent: safe to re-run. Column add is guarded; SPs are DROP/CREATE;
-- the reseed clears the 1001-1099 range and re-inserts.
--
-- No FK references BusinessUnitDefinition, so the DELETE/reseed is safe.
-- ============================================================================

SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

-- ─── 1. Add BUCode column ──────────────────────────────────────────────────
IF NOT EXISTS (
    SELECT 1 FROM sys.columns
    WHERE object_id = OBJECT_ID(N'dbo.BusinessUnitDefinition') AND name = N'BUCode'
)
BEGIN
    ALTER TABLE dbo.BusinessUnitDefinition ADD BUCode NVARCHAR(20) NULL;
END
GO

-- ─── 2. CRUD stored procedures (now carry BUCode) ──────────────────────────
IF OBJECT_ID(N'dbo.usp_BusinessUnit_List', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_BusinessUnit_List;
GO
CREATE PROCEDURE dbo.usp_BusinessUnit_List
AS
BEGIN
    SET NOCOUNT ON;
    SELECT BusinessUnitId, BusinessUnitName, BUCode, BUGroup, IsActive
    FROM dbo.BusinessUnitDefinition
    WHERE IsActive = 1
    ORDER BY BusinessUnitName;
END
GO

IF OBJECT_ID(N'dbo.usp_BusinessUnit_ListAll', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_BusinessUnit_ListAll;
GO
CREATE PROCEDURE dbo.usp_BusinessUnit_ListAll
AS
BEGIN
    SET NOCOUNT ON;
    SELECT BusinessUnitId, BusinessUnitName, BUCode, BUGroup, IsActive
    FROM dbo.BusinessUnitDefinition
    ORDER BY BusinessUnitName;
END
GO

IF OBJECT_ID(N'dbo.usp_BusinessUnit_GetById', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_BusinessUnit_GetById;
GO
CREATE PROCEDURE dbo.usp_BusinessUnit_GetById
    @BusinessUnitId BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT TOP 1 BusinessUnitId, BusinessUnitName, BUCode, BUGroup, IsActive
    FROM dbo.BusinessUnitDefinition
    WHERE BusinessUnitId = @BusinessUnitId;
END
GO

IF OBJECT_ID(N'dbo.usp_BusinessUnit_Create', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_BusinessUnit_Create;
GO
CREATE PROCEDURE dbo.usp_BusinessUnit_Create
    @BusinessUnitName NVARCHAR(100),
    @BUCode           NVARCHAR(20)  = NULL,
    @BUGroup          NVARCHAR(20)  = NULL,
    @IsActive         BIT           = 1
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1 FROM dbo.BusinessUnitDefinition WHERE BusinessUnitName = @BusinessUnitName)
        THROW 50001, 'A business unit with this name already exists.', 1;

    DECLARE @NewId BIGINT =
        ISNULL((SELECT MAX(BusinessUnitId) FROM dbo.BusinessUnitDefinition WHERE BusinessUnitId >= 1000), 1000) + 1;

    INSERT INTO dbo.BusinessUnitDefinition (BusinessUnitId, BusinessUnitName, BUCode, BUGroup, IsActive)
    VALUES (@NewId, @BusinessUnitName, NULLIF(LTRIM(RTRIM(@BUCode)), ''), @BUGroup, ISNULL(@IsActive, 1));

    SELECT BusinessUnitId, BusinessUnitName, BUCode, BUGroup, IsActive
    FROM dbo.BusinessUnitDefinition
    WHERE BusinessUnitId = @NewId;
END
GO

IF OBJECT_ID(N'dbo.usp_BusinessUnit_Update', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_BusinessUnit_Update;
GO
CREATE PROCEDURE dbo.usp_BusinessUnit_Update
    @BusinessUnitId   BIGINT,
    @BusinessUnitName NVARCHAR(100),
    @BUCode           NVARCHAR(20)  = NULL,
    @BUGroup          NVARCHAR(20)  = NULL,
    @IsActive         BIT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.BusinessUnitDefinition WHERE BusinessUnitId = @BusinessUnitId)
        THROW 50002, 'Business unit not found.', 1;

    IF EXISTS (
        SELECT 1 FROM dbo.BusinessUnitDefinition
        WHERE BusinessUnitName = @BusinessUnitName AND BusinessUnitId <> @BusinessUnitId
    )
        THROW 50003, 'Another business unit already uses this name.', 1;

    UPDATE dbo.BusinessUnitDefinition
    SET BusinessUnitName = @BusinessUnitName,
        BUCode           = NULLIF(LTRIM(RTRIM(@BUCode)), ''),
        BUGroup          = @BUGroup,
        IsActive         = ISNULL(@IsActive, IsActive)
    WHERE BusinessUnitId = @BusinessUnitId;

    SELECT BusinessUnitId, BusinessUnitName, BUCode, BUGroup, IsActive
    FROM dbo.BusinessUnitDefinition
    WHERE BusinessUnitId = @BusinessUnitId;
END
GO

-- ─── 3. Reseed the canonical BU list with finance-provided codes ───────────
DELETE FROM dbo.BusinessUnitDefinition WHERE BusinessUnitId BETWEEN 1001 AND 1099;
GO

INSERT INTO dbo.BusinessUnitDefinition (BusinessUnitId, BusinessUnitName, BUCode, BUGroup, IsActive)
VALUES
    (1001, N'Ali & Sons Holding LLC',                      N'ASH',     NULL, 1),
    (1002, N'Amwaj Jewellery',                             N'AMWAJ',   NULL, 1),
    (1003, N'Euro Star Rent A Car',                        N'ERAC',    NULL, 1),
    (1004, N'Ali & Sons Real Estate',                      N'ASRE',    NULL, 1),
    (1005, N'Ali & Sons Contracting Company',              N'ASCC',    NULL, 1),
    (1006, N'Ali & Sons Contracting Company - Interior',   N'ASCI',    NULL, 1),
    (1007, N'Emarat Aloula Industries',                    N'EAI',     NULL, 1),
    (1008, N'Emarat Aloula Company Abu Dhabi',             N'EAC AUH', NULL, 1),
    (1009, N'Emarat Aloula Company Dubai',                 N'EAC DXB', NULL, 1),
    (1010, N'Al Maha Water Services Company',              N'Al Maha', NULL, 1),
    (1011, N'Ali & Sons Company',                          N'ASMD',    NULL, 1),
    (1012, N'Inter Emirates Motors',                       N'IEMM',    NULL, 1),
    (1013, N'Gulf Star Motors',                            N'GSMD',    NULL, 1),
    (1014, N'Ali & Sons Marine Engineering Factory',       N'ASMEF',   NULL, 1),
    (1015, N'Ali & Sons Oil-field Services',               N'ASOS',    NULL, 1),
    (1016, N'Ali & Sons Oil-field Manufacturing',          N'ASOEM',   NULL, 1);
GO

-- Sanity check
SELECT BusinessUnitId, BUCode, BusinessUnitName, IsActive
FROM dbo.BusinessUnitDefinition
WHERE BusinessUnitId BETWEEN 1001 AND 1099
ORDER BY BusinessUnitId;
GO
