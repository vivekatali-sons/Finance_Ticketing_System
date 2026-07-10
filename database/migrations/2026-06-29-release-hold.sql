/* =============================================================================
   2026-06-29  Release-Hold quick action  (punch-list #7)
   - usp_WorkOrder_ReleaseHold: validates the ticket is On Hold, then delegates to
     usp_WorkOrder_UpdateStatus (which closes the hold record + resumes SLA by
     extending DUEBYTIME by the hold's business minutes). No logic duplicated.
   - New permission tickets.release_hold (DECOUPLED from tickets.change_status) so an
     assignee can resume their held ticket without the Change Status tab.
     Granted to Admin(1), Manager(3), Assignee(4), Supervisor(7).
   Additive; nothing existing altered.
   ============================================================================= */
SET NOCOUNT ON;
GO
CREATE OR ALTER PROCEDURE dbo.usp_WorkOrder_ReleaseHold
    @WorkOrderId BIGINT,
    @ModifiedBy  BIGINT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @OnHoldStatusId    BIGINT = (SELECT TOP 1 STATUSID FROM dbo.StatusDefinition WHERE STATUSNAME LIKE '%Hold%');
    DECLARE @InProgressStatusId BIGINT = (SELECT TOP 1 STATUSID FROM dbo.StatusDefinition WHERE STATUSNAME LIKE '%Progress%');
    DECLARE @Cur BIGINT = (SELECT STATUSID FROM dbo.WorkOrder WHERE WORKORDERID = @WorkOrderId);

    IF @Cur IS NULL THROW 50042, 'Ticket not found.', 1;
    IF @Cur <> @OnHoldStatusId THROW 50041, 'Ticket is not on hold.', 1;

    EXEC dbo.usp_WorkOrder_UpdateStatus
         @WorkOrderId = @WorkOrderId,
         @StatusId    = @InProgressStatusId,
         @ModifiedBy  = @ModifiedBy;
END
GO

IF NOT EXISTS (SELECT 1 FROM dbo.Permission WHERE PermissionKey = 'tickets.release_hold')
    INSERT dbo.Permission (PermissionKey, Module, DisplayName, DisplayOrder)
    VALUES ('tickets.release_hold', 'Tickets', 'Release a ticket from On Hold', 20);

DECLARE @pid INT = (SELECT PermissionId FROM dbo.Permission WHERE PermissionKey = 'tickets.release_hold');
INSERT dbo.RolePermission (RoleId, PermissionId)
SELECT r.RoleId, @pid FROM (VALUES (1),(3),(4),(7)) r(RoleId)   -- Admin, Manager, Assignee, Supervisor
WHERE NOT EXISTS (SELECT 1 FROM dbo.RolePermission x WHERE x.RoleId = r.RoleId AND x.PermissionId = @pid);

SELECT ro.RoleName FROM dbo.RolePermission rp JOIN dbo.RoleDefinition ro ON ro.RoleId = rp.RoleId WHERE rp.PermissionId = @pid ORDER BY ro.RoleId;
GO
