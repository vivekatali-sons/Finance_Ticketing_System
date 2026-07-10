-- Split working-hours management out of holidays.manage into its own toggleable permission,
-- so a role (e.g. Manager) can add holidays WITHOUT being able to change working hours.
-- Adds workinghours.view + workinghours.manage to the Permission catalog (they show up in
-- Roles & Permissions automatically). Grants are seeded to PRESERVE current effective access
-- (view -> every role that has holidays.view; manage -> every role that has holidays.manage),
-- so nothing changes until you toggle. PermissionId is IDENTITY -> never insert it explicitly.
SET NOCOUNT ON;

IF NOT EXISTS (SELECT 1 FROM dbo.Permission WHERE PermissionKey='workinghours.view')
    INSERT dbo.Permission (PermissionKey, Module, DisplayName, DisplayOrder)
    VALUES ('workinghours.view', 'Working Hours', 'View working hours', 22);

IF NOT EXISTS (SELECT 1 FROM dbo.Permission WHERE PermissionKey='workinghours.manage')
    INSERT dbo.Permission (PermissionKey, Module, DisplayName, DisplayOrder)
    VALUES ('workinghours.manage', 'Working Hours', 'Edit working hours', 23);

DECLARE @whView INT = (SELECT PermissionId FROM dbo.Permission WHERE PermissionKey='workinghours.view');
DECLARE @whMng  INT = (SELECT PermissionId FROM dbo.Permission WHERE PermissionKey='workinghours.manage');
DECLARE @holView INT = (SELECT PermissionId FROM dbo.Permission WHERE PermissionKey='holidays.view');
DECLARE @holMng  INT = (SELECT PermissionId FROM dbo.Permission WHERE PermissionKey='holidays.manage');

-- preserve VIEW access: any role that can view holidays can view working hours
INSERT dbo.RolePermission (RoleId, PermissionId)
SELECT rp.RoleId, @whView FROM dbo.RolePermission rp
WHERE rp.PermissionId = @holView
  AND NOT EXISTS (SELECT 1 FROM dbo.RolePermission x WHERE x.RoleId=rp.RoleId AND x.PermissionId=@whView);

-- preserve MANAGE access: any role that currently manages holidays (which previously also
-- controlled working hours) keeps working-hours management until you revoke it
INSERT dbo.RolePermission (RoleId, PermissionId)
SELECT rp.RoleId, @whMng FROM dbo.RolePermission rp
WHERE rp.PermissionId = @holMng
  AND NOT EXISTS (SELECT 1 FROM dbo.RolePermission x WHERE x.RoleId=rp.RoleId AND x.PermissionId=@whMng);

SELECT p.PermissionKey, COUNT(rp.RoleId) AS RolesGranted
FROM dbo.Permission p LEFT JOIN dbo.RolePermission rp ON rp.PermissionId=p.PermissionId
WHERE p.PermissionKey IN ('workinghours.view','workinghours.manage')
GROUP BY p.PermissionKey;
GO
