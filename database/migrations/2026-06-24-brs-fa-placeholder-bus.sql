-- ============================================================================
-- Placeholder Business Units for the 23-June doc BU codes that have no match in
-- V2's BusinessUnitDefinition: ROSETTI (BRS), MHTD / ASCM / ASHO (FA). Created so
-- the BRS/FA assignment seed can map them now; the team will confirm the real
-- names/codes later (names marked "(pending name)"). Idempotent by BUCode.
-- After this, re-run 2026-06-24-brs-fa-assignment-seed.sql to map them.
-- ============================================================================
SET NOCOUNT ON;

DECLARE @codes TABLE (BUCode NVARCHAR(20), Nm NVARCHAR(100));
INSERT INTO @codes VALUES
 ('ROSETTI', N'ROSETTI (pending name)'),
 ('MHTD',    N'MHTD (pending name)'),
 ('ASCM',    N'ASCM (pending name)'),
 ('ASHO',    N'ASHO (pending name)');

DECLARE @maxId BIGINT = ISNULL((SELECT MAX(BusinessUnitId) FROM dbo.BusinessUnitDefinition WHERE BusinessUnitId >= 1000), 1000);

INSERT INTO dbo.BusinessUnitDefinition (BusinessUnitId, BusinessUnitName, BUCode, BUGroup, IsActive)
SELECT @maxId + ROW_NUMBER() OVER (ORDER BY c.BUCode), c.Nm, c.BUCode, NULL, 1
FROM @codes c
WHERE NOT EXISTS (SELECT 1 FROM dbo.BusinessUnitDefinition b WHERE b.BUCode = c.BUCode);

SELECT BUCode, BusinessUnitName, BusinessUnitId
FROM dbo.BusinessUnitDefinition
WHERE BUCode IN ('ROSETTI','MHTD','ASCM','ASHO')
ORDER BY BUCode;
GO
