-- ============================================================================
-- Item 18 — EDP login auto-provisioning + User-level scoping.
--   * Finance_WhitelistedDomain: email domains allowed to auto-create a User on
--     first EDP/portal login (seed: ali-sons.com). Managed from User Management.
--   * Nav-gating permissions (dashboard.view / tickets.view_all / reports.view /
--     tasks.view) granted to every role EXCEPT 'User', so an auto-provisioned User
--     sees only Create Ticket + Created-by-Me.
--   * User role TicketScope -> 'own' (only their own tickets).
-- Idempotent.
-- ============================================================================

-- 1. Whitelisted domains
IF OBJECT_ID('dbo.Finance_WhitelistedDomain', 'U') IS NULL
    CREATE TABLE dbo.Finance_WhitelistedDomain (
        DomainId    INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_Finance_WhitelistedDomain PRIMARY KEY,
        Domain      NVARCHAR(200) NOT NULL,
        IsActive    BIT NOT NULL CONSTRAINT DF_FWD_Active DEFAULT (1),
        CreatedDate DATETIME NOT NULL CONSTRAINT DF_FWD_Created DEFAULT (GETDATE()),
        CONSTRAINT UQ_Finance_WhitelistedDomain UNIQUE (Domain)
    );
GO
IF NOT EXISTS (SELECT 1 FROM dbo.Finance_WhitelistedDomain WHERE Domain = 'ali-sons.com')
    INSERT INTO dbo.Finance_WhitelistedDomain (Domain) VALUES ('ali-sons.com');
GO

CREATE OR ALTER PROCEDURE dbo.usp_WhitelistedDomain_List AS
BEGIN SET NOCOUNT ON;
    SELECT DomainId, Domain, IsActive, CreatedDate FROM dbo.Finance_WhitelistedDomain ORDER BY Domain;
END
GO
CREATE OR ALTER PROCEDURE dbo.usp_WhitelistedDomain_Create @Domain NVARCHAR(200), @NewId INT OUTPUT AS
BEGIN SET NOCOUNT ON;
    SET @Domain = LOWER(LTRIM(RTRIM(REPLACE(REPLACE(@Domain, '@', ''), ' ', ''))));
    IF EXISTS (SELECT 1 FROM dbo.Finance_WhitelistedDomain WHERE Domain = @Domain)
    BEGIN UPDATE dbo.Finance_WhitelistedDomain SET IsActive = 1 WHERE Domain = @Domain;
          SET @NewId = (SELECT DomainId FROM dbo.Finance_WhitelistedDomain WHERE Domain = @Domain); RETURN; END
    INSERT INTO dbo.Finance_WhitelistedDomain (Domain) VALUES (@Domain);
    SET @NewId = SCOPE_IDENTITY();
END
GO
CREATE OR ALTER PROCEDURE dbo.usp_WhitelistedDomain_Delete @DomainId INT AS
BEGIN DELETE FROM dbo.Finance_WhitelistedDomain WHERE DomainId = @DomainId; END
GO
-- Returns 1 if the (case-insensitive) domain is whitelisted + active.
CREATE OR ALTER PROCEDURE dbo.usp_WhitelistedDomain_IsAllowed @Domain NVARCHAR(200) AS
BEGIN SET NOCOUNT ON;
    SELECT CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.Finance_WhitelistedDomain
        WHERE Domain = LOWER(LTRIM(RTRIM(@Domain))) AND IsActive = 1) THEN 1 ELSE 0 END AS BIT) AS IsAllowed;
END
GO

-- 2. Nav-gating permissions (ids 17-20)
SET IDENTITY_INSERT dbo.Permission ON;
INSERT INTO dbo.Permission (PermissionId, PermissionKey, Module, DisplayName, DisplayOrder)
SELECT v.id, v.k, v.m, v.d, v.id FROM (VALUES
  (17, N'dashboard.view',   N'General', N'View the dashboard'),
  (18, N'tickets.view_all', N'Tickets', N'View all / assigned tickets'),
  (19, N'reports.view',     N'Reports', N'View reports'),
  (20, N'tasks.view',       N'Tasks',   N'View tasks & approvals')) v(id,k,m,d)
WHERE NOT EXISTS (SELECT 1 FROM dbo.Permission p WHERE p.PermissionId = v.id);
SET IDENTITY_INSERT dbo.Permission OFF;
GO

-- Grant the nav permissions to every role EXCEPT 'User' (id 2).
INSERT INTO dbo.RolePermission (RoleId, PermissionId)
SELECT r.RoleId, p.PermissionId
FROM dbo.RoleDefinition r
CROSS JOIN dbo.Permission p
WHERE p.PermissionId IN (17,18,19,20)
  AND r.RoleName <> 'User'
  AND NOT EXISTS (SELECT 1 FROM dbo.RolePermission x WHERE x.RoleId = r.RoleId AND x.PermissionId = p.PermissionId);
GO

-- 3. User role sees only their own tickets.
UPDATE dbo.RoleDefinition SET TicketScope = 'own' WHERE RoleName = 'User';
GO
