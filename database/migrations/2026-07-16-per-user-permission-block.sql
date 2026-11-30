-- 2026-07-16 | Per-user permission block (config lockout that overrides the Admin bypass).
-- A named Admin can be barred from specific WRITE permissions without losing other admin
-- rights. Enforced in RequirePermissionAttribute (checked BEFORE the Admin bypass) and
-- reflected in usp_User_GetPermissions (so the UI hides the blocked actions; VIEW is kept).
-- Applied for Ahmad Basil (UserId 1003): blocked sla.manage, roles.manage, users.manage,
-- users.reset_password. He KEEPS sla.view (+ all other view) and all ticket/task/approval work.
-- E2E verified: SLA edit/users/roles -> 403; SLA view + ticket create -> 200; other admins unaffected.
-- APPLIED LIVE 2026-07-16. Reversible: UPDATE Finance_UserPermissionBlock SET IsActive=0.

IF OBJECT_ID('dbo.Finance_UserPermissionBlock','U') IS NULL
CREATE TABLE dbo.Finance_UserPermissionBlock (
    Id INT IDENTITY(1,1) PRIMARY KEY,
    UserId INT NOT NULL,
    PermissionKey NVARCHAR(100) NOT NULL,
    IsActive BIT NOT NULL CONSTRAINT DF_FUPB_Active DEFAULT(1),
    Reason NVARCHAR(400) NULL,
    BlockedByUserId INT NULL,
    BlockedOn DATETIME NOT NULL CONSTRAINT DF_FUPB_On DEFAULT(GETDATE()),
    CONSTRAINT UQ_FUPB UNIQUE (UserId, PermissionKey)
);
GO
CREATE OR ALTER PROCEDURE [dbo].[usp_User_GetPermissions] @UserId INT
AS BEGIN
    SET NOCOUNT ON;
    SELECT p.PermissionKey FROM dbo.Users u
    INNER JOIN dbo.RolePermission rp ON u.RoleId = rp.RoleId
    INNER JOIN dbo.Permission p ON rp.PermissionId = p.PermissionId
    WHERE u.UserId = @UserId
      AND NOT EXISTS (SELECT 1 FROM dbo.Finance_UserPermissionBlock b
                      WHERE b.UserId=@UserId AND b.IsActive=1 AND b.PermissionKey=p.PermissionKey);
    SELECT rd.TicketScope FROM dbo.Users u
    INNER JOIN dbo.RoleDefinition rd ON u.RoleId = rd.RoleId WHERE u.UserId = @UserId;
END
GO
CREATE OR ALTER PROCEDURE dbo.usp_User_GetBlockedPermissions @UserId INT
AS BEGIN SET NOCOUNT ON;
  SELECT PermissionKey FROM dbo.Finance_UserPermissionBlock WHERE UserId=@UserId AND IsActive=1;
END
GO
-- Ahmad Basil (1003): view-only SLA + no roles/users admin.
INSERT INTO dbo.Finance_UserPermissionBlock (UserId, PermissionKey, Reason, BlockedByUserId)
SELECT 1003, k, 'View-only lockout on SLA + roles/users admin (2026-07-16)', 1003
FROM (VALUES ('sla.manage'),('roles.manage'),('users.manage'),('users.reset_password')) v(k)
WHERE NOT EXISTS (SELECT 1 FROM dbo.Finance_UserPermissionBlock b WHERE b.UserId=1003 AND b.PermissionKey=v.k);
GO
