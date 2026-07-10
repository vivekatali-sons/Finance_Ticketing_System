/* =============================================================================
   2026-07-01  Batch maps for the Roles list (kill the N+1)
   -----------------------------------------------------------------------------
   RoleService.GetAll was doing 3 SP calls per role (permission keys + permission
   ids + BU ids). With 25 roles that is 75 sequential round-trips to the remote
   prod DB (~4.5s). These two SPs return the full role->permission and role->BU
   maps in ONE call each, so GetAll drops to 3 total queries (~sub-second).
   ============================================================================= */
CREATE OR ALTER PROCEDURE dbo.usp_RolePermission_GetAllMap AS
BEGIN
    SET NOCOUNT ON;
    SELECT rp.RoleId, rp.PermissionId, p.PermissionKey
    FROM dbo.RolePermission rp
    JOIN dbo.Permission p ON p.PermissionId = rp.PermissionId;
END
GO

CREATE OR ALTER PROCEDURE dbo.usp_RoleBusinessUnit_GetAll AS
BEGIN
    SET NOCOUNT ON;
    SELECT RoleId, BusinessUnitId FROM dbo.RoleBusinessUnit;
END
GO
