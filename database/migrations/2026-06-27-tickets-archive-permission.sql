-- Gate the Archive section behind a toggleable permission: only Admin / Manager / Supervisor.
-- (Unassigned is already gated by tickets.triage, granted to the same three roles.)
SET NOCOUNT ON;
IF NOT EXISTS (SELECT 1 FROM dbo.Permission WHERE PermissionKey='tickets.archive')
    INSERT dbo.Permission (PermissionKey, Module, DisplayName, DisplayOrder)
    VALUES ('tickets.archive', 'Tickets', 'Access ticket archive', 18);

DECLARE @pid INT = (SELECT PermissionId FROM dbo.Permission WHERE PermissionKey='tickets.archive');
-- grant to Admin(1), Manager(3), Supervisor(7) only
INSERT dbo.RolePermission (RoleId, PermissionId)
SELECT r.RoleId, @pid FROM (VALUES (1),(3),(7)) r(RoleId)
WHERE NOT EXISTS (SELECT 1 FROM dbo.RolePermission x WHERE x.RoleId=r.RoleId AND x.PermissionId=@pid);

SELECT ro.RoleName FROM dbo.RolePermission rp JOIN dbo.RoleDefinition ro ON ro.RoleId=rp.RoleId WHERE rp.PermissionId=@pid ORDER BY ro.RoleId;
GO
