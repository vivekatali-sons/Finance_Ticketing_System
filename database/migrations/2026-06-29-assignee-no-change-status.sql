/* =============================================================================
   2026-06-29  Lock the Change Status tab away from Assignee  (punch-list #6, part 2)
   Requirement: assignees enter resolution via Quick Actions but have NO Change Status.
   Safe now that resolution (tickets.add_resolution -> /resolve) and release-hold
   (tickets.release_hold -> /release-hold) are decoupled from tickets.change_status.

   Revoke tickets.change_status from the Assignee role (RoleId 4) only. Admin(1),
   Manager(3), Supervisor(7) keep it. Reversible from Roles & Permissions (re-grant).
   Assignees must re-login to drop the permission claim from their token (the backend
   already enforces live per-request).
   ============================================================================= */
SET NOCOUNT ON;

DECLARE @pid INT = (SELECT PermissionId FROM dbo.Permission WHERE PermissionKey = 'tickets.change_status');

DELETE FROM dbo.RolePermission
WHERE RoleId = 4 AND PermissionId = @pid;

PRINT CONCAT('Removed tickets.change_status from Assignee (rows: ', @@ROWCOUNT, ').');

-- Confirm who still holds it
SELECT ro.RoleId, ro.RoleName
FROM dbo.RolePermission rp JOIN dbo.RoleDefinition ro ON ro.RoleId = rp.RoleId
WHERE rp.PermissionId = @pid ORDER BY ro.RoleId;
