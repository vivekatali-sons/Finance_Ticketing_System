-- ============================================================================
-- 2026-06-02  ·  BusinessUnit CRUD stored procedures
-- ============================================================================
-- Wires the Admin → Business Units page (CRUD). Soft-delete is the default
-- (sets IsActive = 0) so historical references stay intact; a real hard-delete
-- SP exists too but the API only invokes it when the BU has never been used
-- on a ticket (left for a future ticket-pipeline check).
-- ============================================================================

SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO


-- ─── usp_BusinessUnit_GetById ──────────────────────────────────────────────
IF OBJECT_ID(N'dbo.usp_BusinessUnit_GetById', N'P') IS NOT NULL
    DROP PROCEDURE dbo.usp_BusinessUnit_GetById;
GO

CREATE PROCEDURE dbo.usp_BusinessUnit_GetById
    @BusinessUnitId BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT TOP 1
        BusinessUnitId,
        BusinessUnitName,
        BUGroup,
        IsActive
    FROM dbo.BusinessUnitDefinition
    WHERE BusinessUnitId = @BusinessUnitId;
END
GO


-- ─── usp_BusinessUnit_ListAll (incl. inactive — for admin page) ────────────
IF OBJECT_ID(N'dbo.usp_BusinessUnit_ListAll', N'P') IS NOT NULL
    DROP PROCEDURE dbo.usp_BusinessUnit_ListAll;
GO

CREATE PROCEDURE dbo.usp_BusinessUnit_ListAll
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        BusinessUnitId,
        BusinessUnitName,
        BUGroup,
        IsActive
    FROM dbo.BusinessUnitDefinition
    ORDER BY BusinessUnitName;
END
GO


-- ─── usp_BusinessUnit_Create ───────────────────────────────────────────────
-- Generates the next BusinessUnitId by taking MAX + 1 in the 1000+ range.
-- Returns the new BU as a single row so the caller can echo it back.
IF OBJECT_ID(N'dbo.usp_BusinessUnit_Create', N'P') IS NOT NULL
    DROP PROCEDURE dbo.usp_BusinessUnit_Create;
GO

CREATE PROCEDURE dbo.usp_BusinessUnit_Create
    @BusinessUnitName NVARCHAR(100),
    @BUGroup          NVARCHAR(20) = NULL,
    @IsActive         BIT          = 1
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1 FROM dbo.BusinessUnitDefinition
        WHERE BusinessUnitName = @BusinessUnitName
    )
    BEGIN
        THROW 50001, 'A business unit with this name already exists.', 1;
    END

    DECLARE @NewId BIGINT =
        ISNULL((SELECT MAX(BusinessUnitId) FROM dbo.BusinessUnitDefinition WHERE BusinessUnitId >= 1000), 1000) + 1;

    INSERT INTO dbo.BusinessUnitDefinition (BusinessUnitId, BusinessUnitName, BUGroup, IsActive)
    VALUES (@NewId, @BusinessUnitName, @BUGroup, ISNULL(@IsActive, 1));

    SELECT BusinessUnitId, BusinessUnitName, BUGroup, IsActive
    FROM dbo.BusinessUnitDefinition
    WHERE BusinessUnitId = @NewId;
END
GO


-- ─── usp_BusinessUnit_Update ───────────────────────────────────────────────
-- Updates name/group/active in one call; throws if the BU is missing.
-- Returns the updated row.
IF OBJECT_ID(N'dbo.usp_BusinessUnit_Update', N'P') IS NOT NULL
    DROP PROCEDURE dbo.usp_BusinessUnit_Update;
GO

CREATE PROCEDURE dbo.usp_BusinessUnit_Update
    @BusinessUnitId   BIGINT,
    @BusinessUnitName NVARCHAR(100),
    @BUGroup          NVARCHAR(20) = NULL,
    @IsActive         BIT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (
        SELECT 1 FROM dbo.BusinessUnitDefinition WHERE BusinessUnitId = @BusinessUnitId
    )
    BEGIN
        THROW 50002, 'Business unit not found.', 1;
    END

    IF EXISTS (
        SELECT 1 FROM dbo.BusinessUnitDefinition
        WHERE BusinessUnitName = @BusinessUnitName
          AND BusinessUnitId <> @BusinessUnitId
    )
    BEGIN
        THROW 50003, 'Another business unit already uses this name.', 1;
    END

    UPDATE dbo.BusinessUnitDefinition
    SET BusinessUnitName = @BusinessUnitName,
        BUGroup          = @BUGroup,
        IsActive         = ISNULL(@IsActive, IsActive)
    WHERE BusinessUnitId = @BusinessUnitId;

    SELECT BusinessUnitId, BusinessUnitName, BUGroup, IsActive
    FROM dbo.BusinessUnitDefinition
    WHERE BusinessUnitId = @BusinessUnitId;
END
GO


-- ─── usp_BusinessUnit_ToggleActive ─────────────────────────────────────────
IF OBJECT_ID(N'dbo.usp_BusinessUnit_ToggleActive', N'P') IS NOT NULL
    DROP PROCEDURE dbo.usp_BusinessUnit_ToggleActive;
GO

CREATE PROCEDURE dbo.usp_BusinessUnit_ToggleActive
    @BusinessUnitId BIGINT,
    @IsActive       BIT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (
        SELECT 1 FROM dbo.BusinessUnitDefinition WHERE BusinessUnitId = @BusinessUnitId
    )
    BEGIN
        THROW 50002, 'Business unit not found.', 1;
    END

    UPDATE dbo.BusinessUnitDefinition
    SET IsActive = @IsActive
    WHERE BusinessUnitId = @BusinessUnitId;
END
GO


-- ─── usp_BusinessUnit_Delete (hard delete) ─────────────────────────────────
-- For now the API uses ToggleActive for soft-delete. Hard delete is reserved
-- for BUs that have never been used on a ticket — that check belongs in
-- service-layer once WorkOrder.BusinessUnitId column lands.
IF OBJECT_ID(N'dbo.usp_BusinessUnit_Delete', N'P') IS NOT NULL
    DROP PROCEDURE dbo.usp_BusinessUnit_Delete;
GO

CREATE PROCEDURE dbo.usp_BusinessUnit_Delete
    @BusinessUnitId BIGINT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (
        SELECT 1 FROM dbo.BusinessUnitDefinition WHERE BusinessUnitId = @BusinessUnitId
    )
    BEGIN
        THROW 50002, 'Business unit not found.', 1;
    END

    DELETE FROM dbo.BusinessUnitDefinition WHERE BusinessUnitId = @BusinessUnitId;
END
GO


-- ─── Smoke check ───────────────────────────────────────────────────────────
EXEC dbo.usp_BusinessUnit_ListAll;
GO
