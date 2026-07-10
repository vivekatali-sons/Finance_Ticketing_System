-- ============================================================================
-- Dedicated 'tasks.cancel' permission (id 16). Cancelling a task is now permission-
-- gated; granted to Admin only initially. (Admins also bypass permission checks
-- server-side; the explicit grant keeps the Roles UI + frontend permission list in
-- sync.) Other roles can be granted it later from User Management > Roles.
-- Idempotent.
-- ============================================================================
SET IDENTITY_INSERT dbo.Permission ON;
IF NOT EXISTS (SELECT 1 FROM dbo.Permission WHERE PermissionId = 16)
    INSERT dbo.Permission (PermissionId, PermissionKey, Module, DisplayName, DisplayOrder)
    VALUES (16, N'tasks.cancel', N'Tasks', N'Cancel a task', 16);
SET IDENTITY_INSERT dbo.Permission OFF;
GO

INSERT dbo.RolePermission (RoleId, PermissionId)
SELECT r.RoleId, 16
FROM dbo.RoleDefinition r
WHERE r.RoleName = 'Admin'
  AND NOT EXISTS (SELECT 1 FROM dbo.RolePermission x WHERE x.RoleId = r.RoleId AND x.PermissionId = 16);
GO
