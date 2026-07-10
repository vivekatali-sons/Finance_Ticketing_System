-- =============================================================================
-- 2026-06-27-reports-view-all.sql
--
-- Reports scope: everyone with reports.view can open the Reports page, but only
-- those with reports.view_all see ALL assignees' data. Without it (e.g. the
-- Assignee role) the task report is forced to the caller's own assigned tasks
-- ("only their own reports where they are the assignee").
--
-- Granted to the roles that already hold dashboard.view (Admin / Manager /
-- Supervisor / BPO). The Assignee role keeps reports.view (own) but NOT view_all.
-- =============================================================================
SET XACT_ABORT ON;
SET NOCOUNT ON;
GO

IF NOT EXISTS (SELECT 1 FROM dbo.Permission WHERE PermissionKey = 'reports.view_all')
    INSERT INTO dbo.Permission (PermissionKey, Module, DisplayName, DisplayOrder)
    VALUES ('reports.view_all', 'Reports', 'View all assignees'' reports (not just own)', 41);
GO

INSERT INTO dbo.RolePermission (RoleId, PermissionId)
SELECT rp.RoleId, pv.PermissionId
FROM dbo.RolePermission rp
JOIN dbo.Permission pd ON pd.PermissionId = rp.PermissionId AND pd.PermissionKey = 'dashboard.view'
CROSS JOIN dbo.Permission pv
WHERE pv.PermissionKey = 'reports.view_all'
  AND NOT EXISTS (SELECT 1 FROM dbo.RolePermission x WHERE x.RoleId = rp.RoleId AND x.PermissionId = pv.PermissionId);
GO

PRINT 'reports.view_all applied.';
GO
