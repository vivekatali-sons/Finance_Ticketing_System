-- ============================================================================
-- Config audit trail: who changed what in the admin Settings (SLAs, attachment
-- rules, ...). Generic table + a log SP so any admin mutation can record an
-- entry. Written from the service layer right after the change succeeds.
-- SP-only. Idempotent.
-- ============================================================================
IF OBJECT_ID('dbo.Finance_ConfigAudit','U') IS NULL
CREATE TABLE dbo.Finance_ConfigAudit (
    AuditId         BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_Finance_ConfigAudit PRIMARY KEY,
    EntityType      NVARCHAR(50)   NOT NULL,   -- 'SLA' | 'CategoryConfig' | ...
    EntityId        BIGINT         NULL,
    Action          NVARCHAR(30)   NOT NULL,   -- 'Create' | 'Update' | 'Delete'
    Detail          NVARCHAR(1000) NULL,
    ChangedByUserId INT            NULL,
    ChangedByName   NVARCHAR(200)  NULL,
    ChangedOn       DATETIME       NOT NULL CONSTRAINT DF_FinConfigAudit_On DEFAULT (GETDATE())
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name='IX_Finance_ConfigAudit_Entity' AND object_id=OBJECT_ID('dbo.Finance_ConfigAudit'))
    CREATE INDEX IX_Finance_ConfigAudit_Entity ON dbo.Finance_ConfigAudit (EntityType, EntityId, ChangedOn);
GO

CREATE OR ALTER PROCEDURE dbo.usp_Finance_ConfigAudit_Log
    @EntityType      NVARCHAR(50),
    @EntityId        BIGINT = NULL,
    @Action          NVARCHAR(30),
    @Detail          NVARCHAR(1000) = NULL,
    @ChangedByUserId INT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO dbo.Finance_ConfigAudit (EntityType, EntityId, Action, Detail, ChangedByUserId, ChangedByName, ChangedOn)
    VALUES (@EntityType, @EntityId, @Action, @Detail, @ChangedByUserId,
            (SELECT FullName FROM dbo.Users WHERE UserId = @ChangedByUserId), GETDATE());
END
GO

-- View recent config changes (newest first), optionally filtered by entity.
CREATE OR ALTER PROCEDURE dbo.usp_Finance_ConfigAudit_List
    @EntityType NVARCHAR(50) = NULL, @Top INT = 200
AS
BEGIN
    SET NOCOUNT ON;
    SELECT TOP (@Top) AuditId, EntityType, EntityId, Action, Detail, ChangedByUserId, ChangedByName, ChangedOn
    FROM dbo.Finance_ConfigAudit
    WHERE (@EntityType IS NULL OR EntityType = @EntityType)
    ORDER BY ChangedOn DESC, AuditId DESC;
END
GO
