/* =============================================================================
   2026-07-01  Permission: conversations.send_email
   -----------------------------------------------------------------------------
   Gates the ticket-detail "Send Email" (compose) + in-app "Reply" actions.
   Granted to Admin/Manager/Assignee/BPO/Supervisor. NOT to the User role (2):
   a User cannot initiate/send emails from the app; they reply from their own
   inbox and the Graph poller maps it back via the [FIN-<id>] subject token.
   Idempotent.
   ============================================================================= */
IF NOT EXISTS (SELECT 1 FROM dbo.Permission WHERE PermissionKey = 'conversations.send_email')
    INSERT dbo.Permission (PermissionKey, Module, DisplayName, DisplayOrder)
    VALUES ('conversations.send_email', 'Conversations', 'Send / reply to ticket emails', 21);

-- Grant to every role EXCEPT User (RoleId 2).
INSERT dbo.RolePermission (RoleId, PermissionId)
SELECT r.RoleId, p.PermissionId
FROM (VALUES (1),(3),(4),(5),(7)) r(RoleId)
CROSS JOIN dbo.Permission p
WHERE p.PermissionKey = 'conversations.send_email'
  AND NOT EXISTS (SELECT 1 FROM dbo.RolePermission x WHERE x.RoleId = r.RoleId AND x.PermissionId = p.PermissionId);

SELECT p.PermissionId, p.PermissionKey,
       (SELECT COUNT(*) FROM dbo.RolePermission rp WHERE rp.PermissionId = p.PermissionId) AS RolesGranted
FROM dbo.Permission p WHERE p.PermissionKey = 'conversations.send_email';
GO
