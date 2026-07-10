/* =============================================================================
   2026-07-02  Permission: tickets.bulk_create
   -----------------------------------------------------------------------------
   Splits "Bulk Create" (CSV upload) off from tickets.create so the User role can
   still create single tickets ("New Ticket") but NOT bulk-create. Granted to
   Admin/Manager/Assignee/BPO/Supervisor; NOT to the User role (2). Dynamic:
   toggle per role in Roles & Permissions. Idempotent.
   ============================================================================= */
IF NOT EXISTS (SELECT 1 FROM dbo.Permission WHERE PermissionKey = 'tickets.bulk_create')
    INSERT dbo.Permission (PermissionKey, Module, DisplayName, DisplayOrder)
    VALUES ('tickets.bulk_create', 'Tickets', 'Bulk-create tickets from CSV', 22);

INSERT dbo.RolePermission (RoleId, PermissionId)
SELECT r.RoleId, p.PermissionId
FROM (VALUES (1),(3),(4),(5),(7)) r(RoleId)
CROSS JOIN dbo.Permission p
WHERE p.PermissionKey = 'tickets.bulk_create'
  AND NOT EXISTS (SELECT 1 FROM dbo.RolePermission x WHERE x.RoleId = r.RoleId AND x.PermissionId = p.PermissionId);

SELECT p.PermissionId, p.PermissionKey,
       (SELECT COUNT(*) FROM dbo.RolePermission rp WHERE rp.PermissionId = p.PermissionId) AS RolesGranted
FROM dbo.Permission p WHERE p.PermissionKey = 'tickets.bulk_create';
GO
