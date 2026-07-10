-- ============================================================================
-- Seed the RBAC grid (Permission catalog + RolePermission mappings) which was
-- never populated on this DB, so only Admin (bypass) could do gated actions.
-- Also adds a dedicated "Ticket Creator" role: can create tickets + view ALL
-- tickets / tasks / approvals, nothing else. Idempotent / re-runnable.
-- Permission ids are fixed (1-14) to match the canonical RolePermission mapping.
-- ============================================================================

-- 1) Permission catalog -------------------------------------------------------
SET IDENTITY_INSERT dbo.Permission ON;
IF NOT EXISTS (SELECT 1 FROM dbo.Permission WHERE PermissionId=1)  INSERT dbo.Permission (PermissionId,PermissionKey,Module,DisplayName,DisplayOrder) VALUES (1, N'tickets.create',N'Tickets',N'Create new tickets',1);
IF NOT EXISTS (SELECT 1 FROM dbo.Permission WHERE PermissionId=2)  INSERT dbo.Permission (PermissionId,PermissionKey,Module,DisplayName,DisplayOrder) VALUES (2, N'tickets.edit',N'Tickets',N'Edit ticket details',2);
IF NOT EXISTS (SELECT 1 FROM dbo.Permission WHERE PermissionId=3)  INSERT dbo.Permission (PermissionId,PermissionKey,Module,DisplayName,DisplayOrder) VALUES (3, N'tickets.change_status',N'Tickets',N'Change ticket status',3);
IF NOT EXISTS (SELECT 1 FROM dbo.Permission WHERE PermissionId=4)  INSERT dbo.Permission (PermissionId,PermissionKey,Module,DisplayName,DisplayOrder) VALUES (4, N'tickets.add_resolution',N'Tickets',N'Add resolution',4);
IF NOT EXISTS (SELECT 1 FROM dbo.Permission WHERE PermissionId=5)  INSERT dbo.Permission (PermissionId,PermissionKey,Module,DisplayName,DisplayOrder) VALUES (5, N'tickets.send_approval',N'Tickets',N'Send for approval',5);
IF NOT EXISTS (SELECT 1 FROM dbo.Permission WHERE PermissionId=6)  INSERT dbo.Permission (PermissionId,PermissionKey,Module,DisplayName,DisplayOrder) VALUES (6, N'sla.view',N'SLA Management',N'View SLA page',10);
IF NOT EXISTS (SELECT 1 FROM dbo.Permission WHERE PermissionId=7)  INSERT dbo.Permission (PermissionId,PermissionKey,Module,DisplayName,DisplayOrder) VALUES (7, N'sla.manage',N'SLA Management',N'Create/Edit/Delete SLA',11);
IF NOT EXISTS (SELECT 1 FROM dbo.Permission WHERE PermissionId=8)  INSERT dbo.Permission (PermissionId,PermissionKey,Module,DisplayName,DisplayOrder) VALUES (8, N'holidays.view',N'Holidays',N'View holidays page',20);
IF NOT EXISTS (SELECT 1 FROM dbo.Permission WHERE PermissionId=9)  INSERT dbo.Permission (PermissionId,PermissionKey,Module,DisplayName,DisplayOrder) VALUES (9, N'holidays.manage',N'Holidays',N'Create/Edit/Delete holidays',21);
IF NOT EXISTS (SELECT 1 FROM dbo.Permission WHERE PermissionId=10) INSERT dbo.Permission (PermissionId,PermissionKey,Module,DisplayName,DisplayOrder) VALUES (10,N'users.view',N'User Management',N'View users list',30);
IF NOT EXISTS (SELECT 1 FROM dbo.Permission WHERE PermissionId=11) INSERT dbo.Permission (PermissionId,PermissionKey,Module,DisplayName,DisplayOrder) VALUES (11,N'users.manage',N'User Management',N'Create/Edit/Activate users',31);
IF NOT EXISTS (SELECT 1 FROM dbo.Permission WHERE PermissionId=12) INSERT dbo.Permission (PermissionId,PermissionKey,Module,DisplayName,DisplayOrder) VALUES (12,N'users.reset_password',N'User Management',N'Reset user passwords',32);
IF NOT EXISTS (SELECT 1 FROM dbo.Permission WHERE PermissionId=13) INSERT dbo.Permission (PermissionId,PermissionKey,Module,DisplayName,DisplayOrder) VALUES (13,N'roles.view',N'User Management',N'View roles',33);
IF NOT EXISTS (SELECT 1 FROM dbo.Permission WHERE PermissionId=14) INSERT dbo.Permission (PermissionId,PermissionKey,Module,DisplayName,DisplayOrder) VALUES (14,N'roles.manage',N'User Management',N'Create/Edit/Delete roles',34);
SET IDENTITY_INSERT dbo.Permission OFF;
GO

-- 2) RolePermission mappings for the existing roles ---------------------------
--    Admin(1)=all | User(2)=create only | Manager(3)=tickets+sla | Assignee(4)=all tickets | BPO(5)=all tickets
;WITH map AS (
    SELECT * FROM (VALUES
        (1,1),(1,2),(1,3),(1,4),(1,5),(1,6),(1,7),(1,8),(1,9),(1,10),(1,11),(1,12),(1,13),(1,14),
        (2,1),
        (3,1),(3,2),(3,3),(3,4),(3,5),(3,6),(3,7),
        (4,1),(4,2),(4,3),(4,4),(4,5),
        (5,1),(5,2),(5,3),(5,4),(5,5)
    ) AS m(RoleId,PermissionId)
)
INSERT dbo.RolePermission (RoleId,PermissionId)
SELECT m.RoleId, m.PermissionId FROM map m
WHERE EXISTS (SELECT 1 FROM dbo.RoleDefinition r WHERE r.RoleId=m.RoleId)
  AND NOT EXISTS (SELECT 1 FROM dbo.RolePermission rp WHERE rp.RoleId=m.RoleId AND rp.PermissionId=m.PermissionId);
GO

-- 3) Dedicated "Ticket Creator" role: create tickets + see ALL tickets/tasks/approvals
IF NOT EXISTS (SELECT 1 FROM dbo.RoleDefinition WHERE RoleName=N'Ticket Creator')
    INSERT dbo.RoleDefinition (RoleName,Description,IsActive,CreatedDate,TicketScope)
    VALUES (N'Ticket Creator', N'Can create tickets and view all tickets, tasks and approvals. No admin access.', 1, GETDATE(), N'all');
GO
DECLARE @tc INT = (SELECT RoleId FROM dbo.RoleDefinition WHERE RoleName=N'Ticket Creator');
IF @tc IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.RolePermission WHERE RoleId=@tc AND PermissionId=1)
    INSERT dbo.RolePermission (RoleId,PermissionId) VALUES (@tc, 1);  -- tickets.create
GO
