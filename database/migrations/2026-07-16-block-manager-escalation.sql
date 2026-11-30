-- 2026-07-16 | Prevent privilege escalation: Manager role can no longer manage users/roles.
-- FINDING: the Manager role held users.manage + roles.manage, and the user-update endpoint sets
-- RoleId straight from the request with no guard, so a Manager could POST RoleId=Admin and promote
-- anyone (incl. themselves) to Admin. Supervisor/BPO/Business-Partner roles were already read-only
-- (users.view/roles.view) and could not escalate.
-- FIX (pure data, no schema/SP/deploy; effective immediately since permissions resolve live):
-- remove users.manage + roles.manage from the Manager role. Admin retains them.
-- NOTE: currently ZERO users hold the Manager role (RoleId 3) - people acting as managers are
-- assigned the ADMIN role, which has full access by design. Restricting an actual Admin requires
-- the per-user block (Finance_UserPermissionBlock) or a role downgrade, not this change.
-- Reversible: re-insert RolePermission (RoleId=3, PermissionId in 11=users.manage,14=roles.manage).
-- APPLIED LIVE on FSS_ServiceDesk_V2 @ 10.171.1.2, 2026-07-16.

DELETE rp FROM dbo.RolePermission rp
JOIN dbo.Permission p ON p.PermissionId = rp.PermissionId
JOIN dbo.RoleDefinition rd ON rd.RoleId = rp.RoleId
WHERE rd.RoleName = 'Manager' AND p.PermissionKey IN ('users.manage','roles.manage');
GO
