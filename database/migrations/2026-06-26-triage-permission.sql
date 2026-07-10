-- 2026-06-26  New permission 'tickets.triage' gating the Unassigned vendor-email
-- triage section (sidebar + backend endpoints). Role-controllable via Users & Roles.
-- Granted by default to the roles that already hold tickets.reassign. Idempotent.
-- PermissionId is an IDENTITY column; let it auto-assign.
IF NOT EXISTS (SELECT 1 FROM dbo.Permission WHERE PermissionKey = 'tickets.triage')
    INSERT INTO dbo.Permission (PermissionKey, Module, DisplayName, DisplayOrder)
    VALUES ('tickets.triage', 'Tickets', 'Triage & assign unassigned vendor tickets', 19);

INSERT INTO dbo.RolePermission (RoleId, PermissionId)
SELECT rp.RoleId, p2.PermissionId
FROM dbo.RolePermission rp
JOIN dbo.Permission p1 ON p1.PermissionId = rp.PermissionId AND p1.PermissionKey = 'tickets.reassign'
CROSS JOIN dbo.Permission p2
WHERE p2.PermissionKey = 'tickets.triage'
  AND NOT EXISTS (SELECT 1 FROM dbo.RolePermission x WHERE x.RoleId = rp.RoleId AND x.PermissionId = p2.PermissionId);
