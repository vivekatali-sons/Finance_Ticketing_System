-- =============================================================================
-- 2026-06-27-status-transition-matrix.sql
--
-- DB-driven status transition matrix. ONE table + TWO SPs become the single
-- source of truth for:
--   (a) which "Change Status" options the frontend shows for a ticket's CURRENT
--       status (and whether the option is Admin-only), and
--   (b) backend enforcement of a requested status change.
-- Editable on the fly -- INSERT a row / flip IsActive -- with no code redeploy.
-- This replaces the previously hard-coded literals (==3 Closed, ==602 Cancelled,
-- ==600 Unassigned) and the frontend string-matching (n.includes('clos') ...).
--
-- Also adds the `tickets.change_category` permission so Change Category is
-- permission-gated (flexible, attachable to any role from Roles & Permissions)
-- instead of being hard-coded to Admin -- and so it can be enforced on the
-- backend independently of the broad `tickets.edit`.
--
-- Statuses on V2: 1 In Progress | 2 Onhold | 3 Closed | 4 Completed
--                 600 Unassigned | 602 Cancelled
-- Closed(3) and Unassigned(600) are NEVER a target -> never manually selectable
-- (Closed = system auto-close after 2 days; Unassigned = system triage state).
-- Closed(3) is also fully TERMINAL (no outgoing transitions at all, so a Closed ticket
-- shows no Change Status option). Cancelled(602) is reopen-only and Admin-only.
-- =============================================================================
SET XACT_ABORT ON;
SET NOCOUNT ON;
GO

-------------------------------------------------------------------------------
-- 1. Transition matrix table
-------------------------------------------------------------------------------
IF OBJECT_ID('dbo.WorkOrderStatusTransition', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.WorkOrderStatusTransition (
        TransitionId  INT IDENTITY(1,1) NOT NULL,
        FromStatusId  BIGINT NOT NULL,
        ToStatusId    BIGINT NOT NULL,
        RequiresAdmin BIT    NOT NULL CONSTRAINT DF_WOST_ReqAdmin DEFAULT (0),
        IsActive      BIT    NOT NULL CONSTRAINT DF_WOST_Active   DEFAULT (1),
        SortOrder     INT    NOT NULL CONSTRAINT DF_WOST_Sort     DEFAULT (0),
        Notes         NVARCHAR(200) NULL,
        CONSTRAINT PK_WorkOrderStatusTransition PRIMARY KEY CLUSTERED (TransitionId),
        CONSTRAINT UQ_WOST_FromTo UNIQUE (FromStatusId, ToStatusId)
    );
END
GO

-------------------------------------------------------------------------------
-- 2. Seed (idempotent via MERGE) -- mirrors the prior hard-coded behavior 1:1.
--    Rows the admin adds later that are NOT in this seed are left untouched
--    (no WHEN NOT MATCHED BY SOURCE delete).
-------------------------------------------------------------------------------
;WITH seed (FromStatusId, ToStatusId, RequiresAdmin, SortOrder, Notes) AS (
    SELECT * FROM (VALUES
        (1,   2,   0, 1, N'In Progress -> Onhold'),
        (1,   4,   0, 2, N'In Progress -> Completed'),
        (1,   602, 0, 3, N'In Progress -> Cancelled'),
        (2,   1,   0, 1, N'Onhold -> In Progress'),
        (2,   602, 0, 2, N'Onhold -> Cancelled'),
        (4,   1,   0, 1, N'Completed -> In Progress (reopen)'),
        (4,   2,   0, 2, N'Completed -> Onhold'),
        (4,   602, 0, 3, N'Completed -> Cancelled'),
        -- Closed (3) is FULLY TERMINAL: no transitions for anyone (not even admin), so a
        -- Closed ticket shows no Change Status option at all. The system auto-closes
        -- Completed tickets after 2 days; reopening a closed ticket has no purpose.
        -- Cancelled (602) still allows an admin-only reopen to In Progress.
        (602, 1,   1, 1, N'Cancelled -> In Progress (admin reopen only)')
    ) v (FromStatusId, ToStatusId, RequiresAdmin, SortOrder, Notes)
)
MERGE dbo.WorkOrderStatusTransition AS t
USING seed AS s
   ON t.FromStatusId = s.FromStatusId AND t.ToStatusId = s.ToStatusId
WHEN MATCHED THEN
    UPDATE SET t.RequiresAdmin = s.RequiresAdmin, t.SortOrder = s.SortOrder,
               t.Notes = s.Notes, t.IsActive = 1
WHEN NOT MATCHED BY TARGET THEN
    INSERT (FromStatusId, ToStatusId, RequiresAdmin, IsActive, SortOrder, Notes)
    VALUES (s.FromStatusId, s.ToStatusId, s.RequiresAdmin, 1, s.SortOrder, s.Notes);
GO

-------------------------------------------------------------------------------
-- 3. usp_WorkOrder_AllowedStatusTransitions -- drives the Change Status dropdown.
--    Returns only the targets reachable from the ticket's current status,
--    already filtered by the actor's admin flag.
-------------------------------------------------------------------------------
CREATE OR ALTER PROCEDURE dbo.usp_WorkOrder_AllowedStatusTransitions
    @WorkOrderId BIGINT,
    @IsAdmin     BIT = 0
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @from BIGINT = (SELECT STATUSID FROM dbo.WorkOrder WHERE WORKORDERID = @WorkOrderId);

    SELECT s.STATUSID       AS StatusId,
           s.STATUSNAME     AS StatusName,
           t.RequiresAdmin  AS RequiresAdmin
    FROM dbo.WorkOrderStatusTransition t
    JOIN dbo.StatusDefinition s ON s.STATUSID = t.ToStatusId
    WHERE t.FromStatusId = @from
      AND t.IsActive = 1
      AND (t.RequiresAdmin = 0 OR @IsAdmin = 1)
      AND ISNULL(s.ISDELETED, 0) = 0
    ORDER BY t.SortOrder, s.STATUSNAME;
END
GO

-------------------------------------------------------------------------------
-- 4. usp_WorkOrder_ValidateStatusTransition -- backend enforcement (single source
--    of truth shared with the dropdown). Same-status is treated as an allowed
--    no-op so reason-only updates never break.
-------------------------------------------------------------------------------
CREATE OR ALTER PROCEDURE dbo.usp_WorkOrder_ValidateStatusTransition
    @WorkOrderId BIGINT,
    @ToStatusId  BIGINT,
    @IsAdmin     BIT = 0
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @from BIGINT = (SELECT STATUSID FROM dbo.WorkOrder WHERE WORKORDERID = @WorkOrderId);

    DECLARE @allowed BIT =
        CASE
            WHEN @from = @ToStatusId THEN 1   -- no-op
            WHEN EXISTS (
                SELECT 1 FROM dbo.WorkOrderStatusTransition t
                WHERE t.FromStatusId = @from AND t.ToStatusId = @ToStatusId
                  AND t.IsActive = 1 AND (t.RequiresAdmin = 0 OR @IsAdmin = 1)
            ) THEN 1
            ELSE 0
        END;

    -- A rule exists but is Admin-only and the actor is not admin -> clearer message.
    DECLARE @adminOnly BIT =
        CASE WHEN @allowed = 0 AND EXISTS (
                SELECT 1 FROM dbo.WorkOrderStatusTransition t
                WHERE t.FromStatusId = @from AND t.ToStatusId = @ToStatusId
                  AND t.IsActive = 1 AND t.RequiresAdmin = 1
            ) THEN 1 ELSE 0 END;

    SELECT @allowed   AS IsAllowed,
           @adminOnly AS RequiresAdmin,
           @from      AS FromStatusId,
           (SELECT STATUSNAME FROM dbo.StatusDefinition WHERE STATUSID = @from)        AS FromStatusName,
           (SELECT STATUSNAME FROM dbo.StatusDefinition WHERE STATUSID = @ToStatusId)  AS ToStatusName;
END
GO

-------------------------------------------------------------------------------
-- 5. tickets.change_category permission (PermissionId is IDENTITY -> no explicit id).
--    Granted to exactly the roles that already hold tickets.change_status
--    (Admin / Manager / Supervisor). Assignee / User / BPO get nothing, so they
--    cannot change category. Re-grant to other roles later from Roles & Permissions.
-------------------------------------------------------------------------------
IF NOT EXISTS (SELECT 1 FROM dbo.Permission WHERE PermissionKey = 'tickets.change_category')
BEGIN
    INSERT INTO dbo.Permission (PermissionKey, Module, DisplayName, DisplayOrder)
    VALUES ('tickets.change_category', 'Tickets', 'Change ticket category (re-categorize)', 20);
END
GO

INSERT INTO dbo.RolePermission (RoleId, PermissionId)
SELECT rp.RoleId, pc.PermissionId
FROM dbo.RolePermission rp
JOIN dbo.Permission ps ON ps.PermissionId = rp.PermissionId AND ps.PermissionKey = 'tickets.change_status'
CROSS JOIN dbo.Permission pc
WHERE pc.PermissionKey = 'tickets.change_category'
  AND NOT EXISTS (
        SELECT 1 FROM dbo.RolePermission x
        WHERE x.RoleId = rp.RoleId AND x.PermissionId = pc.PermissionId);
GO

PRINT 'Status transition matrix + tickets.change_category applied.';
GO
