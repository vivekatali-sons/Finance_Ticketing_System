-- ============================================================================
-- Dedicated 'tickets.reassign' permission (id 15). Until now reassignment reused
-- 'tickets.edit'. Granted to every role that currently holds tickets.edit
-- (Manager/Assignee/BPO); Admin bypasses all checks. The assign endpoint
-- ([RequirePermission]) and the frontend reassign gate switch to this key.
-- Idempotent.
-- ============================================================================
SET IDENTITY_INSERT dbo.Permission ON;
IF NOT EXISTS (SELECT 1 FROM dbo.Permission WHERE PermissionId = 15)
    INSERT dbo.Permission (PermissionId, PermissionKey, Module, DisplayName, DisplayOrder)
    VALUES (15, N'tickets.reassign', N'Tickets', N'Reassign tickets to another consultant', 15);
SET IDENTITY_INSERT dbo.Permission OFF;
GO

-- Grant reassign to every role that already has tickets.edit (id 2).
INSERT dbo.RolePermission (RoleId, PermissionId)
SELECT rp.RoleId, 15
FROM dbo.RolePermission rp
WHERE rp.PermissionId = 2
  AND NOT EXISTS (SELECT 1 FROM dbo.RolePermission x WHERE x.RoleId = rp.RoleId AND x.PermissionId = 15);
GO
