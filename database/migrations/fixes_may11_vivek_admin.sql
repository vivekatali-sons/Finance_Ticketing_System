-- ============================================================================
-- 2026-05-11  ·  Promote vivek.k@ali-sons.com to Admin
-- ============================================================================
-- The Users row for vivek.k@ali-sons.com had been changed from Admin to
-- Consultant in the live DB at some point. The auto-admin block in
-- backend/Services/DatabaseHealthCheck.cs only inserts the row if it is
-- missing; it never re-promotes an existing user. This script restores the
-- Admin role for vivek.k.
--
-- RoleId 1 = Admin in dbo.RoleDefinition (see seed.sql). Both the
-- denormalised Users.Role string and the FK Users.RoleId are updated so
-- legacy paths and v2 RBAC stay consistent.
-- ============================================================================

UPDATE dbo.Users
SET    Role   = 'Admin',
       RoleId = 1
WHERE  Email = 'vivek.k@ali-sons.com';

-- Verify
SELECT u.UserID, u.Username, u.Email, u.Role, u.RoleId, r.RoleName, u.IsActive
FROM   dbo.Users u
LEFT   JOIN dbo.RoleDefinition r ON r.RoleId = u.RoleId
WHERE  u.Email = 'vivek.k@ali-sons.com';
