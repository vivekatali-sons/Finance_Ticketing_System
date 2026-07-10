/* =============================================================================
   2026-07-01  Business Partner (per-BU) roles + dynamic Role->BusinessUnit scoping
   -----------------------------------------------------------------------------
   Model: RoleBusinessUnit(RoleId, BusinessUnitId) many-to-many.
     * A role WITH rows  -> its users see ONLY those BUs' tickets/reports.
     * A role WITH NO rows -> unrestricted (all BUs)  [Admin/Manager/etc. default].
   Business Partner roles: one per active BU, VIEW-ONLY (tickets.view_all +
   reports.view), no tasks / no dashboard / no create / no status change.
   Flexible: the same table supports multiple BUs per role later.
   Idempotent.
   ============================================================================= */
SET NOCOUNT ON;

-- 1) mapping table -----------------------------------------------------------
IF OBJECT_ID('dbo.RoleBusinessUnit') IS NULL
    CREATE TABLE dbo.RoleBusinessUnit (
        RoleId         INT    NOT NULL,
        BusinessUnitId BIGINT NOT NULL,
        CONSTRAINT PK_RoleBusinessUnit PRIMARY KEY (RoleId, BusinessUnitId)
    );
GO

-- 2) SPs ---------------------------------------------------------------------
CREATE OR ALTER PROCEDURE dbo.usp_RoleBusinessUnit_GetByRoleId @RoleId INT AS
BEGIN SET NOCOUNT ON;
    SELECT BusinessUnitId FROM dbo.RoleBusinessUnit WHERE RoleId = @RoleId;
END
GO
-- Save (CSV). Empty/NULL clears the mapping => role becomes unrestricted (all BUs).
CREATE OR ALTER PROCEDURE dbo.usp_RoleBusinessUnit_Save @RoleId INT, @BusinessUnitIds NVARCHAR(MAX) = NULL AS
BEGIN SET NOCOUNT ON;
    BEGIN TRAN;
    DELETE FROM dbo.RoleBusinessUnit WHERE RoleId = @RoleId;
    IF @BusinessUnitIds IS NOT NULL AND LEN(LTRIM(RTRIM(@BusinessUnitIds))) > 0
        INSERT dbo.RoleBusinessUnit (RoleId, BusinessUnitId)
        SELECT DISTINCT @RoleId, TRY_CONVERT(BIGINT, LTRIM(RTRIM(value)))
        FROM STRING_SPLIT(@BusinessUnitIds, ',')
        WHERE TRY_CONVERT(BIGINT, LTRIM(RTRIM(value))) IS NOT NULL;
    COMMIT TRAN;
END
GO
-- The BU restriction for a user (via their role). Rows => restricted to these BUs;
-- no rows => unrestricted (all BUs).
CREATE OR ALTER PROCEDURE dbo.usp_RoleBusinessUnit_GetByUserId @UserId BIGINT AS
BEGIN SET NOCOUNT ON;
    SELECT rbu.BusinessUnitId
    FROM dbo.Users u
    JOIN dbo.RoleBusinessUnit rbu ON rbu.RoleId = u.RoleId
    WHERE u.UserId = @UserId;
END
GO

-- 3) seed 19 Business Partner roles (one per active BU) ----------------------
INSERT dbo.RoleDefinition (RoleName, Description, IsActive, CreatedDate, TicketScope)
SELECT 'Business Partner (' + bu.BUCode + ')',
       'Read-only view of ' + bu.BusinessUnitName + ' tickets + reports',
       1, GETDATE(), 'all'
FROM dbo.BusinessUnitDefinition bu
WHERE bu.IsActive = 1
  AND NOT EXISTS (SELECT 1 FROM dbo.RoleDefinition r WHERE r.RoleName = 'Business Partner (' + bu.BUCode + ')');
PRINT CONCAT('BP roles inserted: ', @@ROWCOUNT);

-- 4) map each BP role -> its single BU --------------------------------------
INSERT dbo.RoleBusinessUnit (RoleId, BusinessUnitId)
SELECT r.RoleId, bu.BusinessUnitId
FROM dbo.RoleDefinition r
JOIN dbo.BusinessUnitDefinition bu ON r.RoleName = 'Business Partner (' + bu.BUCode + ')'
WHERE bu.IsActive = 1
  AND NOT EXISTS (SELECT 1 FROM dbo.RoleBusinessUnit x WHERE x.RoleId = r.RoleId AND x.BusinessUnitId = bu.BusinessUnitId);
PRINT CONCAT('BP role->BU mappings inserted: ', @@ROWCOUNT);

-- 5) grant VIEW-ONLY perms (tickets.view_all + reports.view) to each BP role --
INSERT dbo.RolePermission (RoleId, PermissionId)
SELECT r.RoleId, p.PermissionId
FROM dbo.RoleDefinition r
CROSS JOIN dbo.Permission p
WHERE r.RoleName LIKE 'Business Partner (%)'
  AND p.PermissionKey IN ('tickets.view_all', 'reports.view')
  AND NOT EXISTS (SELECT 1 FROM dbo.RolePermission x WHERE x.RoleId = r.RoleId AND x.PermissionId = p.PermissionId);
PRINT CONCAT('BP role permission grants inserted: ', @@ROWCOUNT);
GO
