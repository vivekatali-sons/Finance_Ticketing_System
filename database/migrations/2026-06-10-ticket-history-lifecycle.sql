-- ============================================================================
-- 2026-06-10  ·  Ticket history lifecycle (Timestamp / Action / By / Role)
-- ============================================================================
-- History stays in the WO_update_history table. The list SP now returns a
-- ready-to-display Action string + the actor's Role, so the UI just renders
-- 4 columns (Timestamp, Action, By, Role) without any client-side formatting.
--   * usp_TicketHistory_Add   — reusable insert helper (used to log "Created").
--   * usp_WorkOrder_GetUpdateHistory — adds Action (formatted) + ChangedByRole.
-- Status + Category changes already log here; "Created" is logged from the
-- service, "Task Added" from usp_FinanceTask_Create.
-- ============================================================================
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

CREATE OR ALTER PROCEDURE dbo.usp_TicketHistory_Add
    @WorkOrderId BIGINT,
    @FieldName   NVARCHAR(300),
    @Action      NVARCHAR(300),
    @ByUserId    BIGINT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO dbo.WO_update_history (WOID, Field_name, Field_desc, Old_value, New_nValue, Updated_by, Updated_on)
    VALUES (@WorkOrderId, @FieldName, @FieldName, NULL, LEFT(@Action, 300),
            CONVERT(VARCHAR(50), @ByUserId), GETDATE());
END
GO

CREATE OR ALTER PROCEDURE [dbo].[usp_WorkOrder_GetUpdateHistory]
    @WorkOrderId BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        h.SLNO  AS Id,
        h.WOID  AS WorkOrderId,
        h.Field_name AS FieldName,
        h.Old_value  AS OldValue,
        h.New_nValue AS NewValue,
        h.Updated_by AS ChangedByUserId,
        COALESCE(u.FullName, u.Username, h.Updated_by) AS ChangedByUserName,
        COALESCE(u.Email, N'') AS ChangedByEmail,
        COALESCE(u.Role, N'') AS ChangedByRole,
        h.Updated_on AS ChangedDateTime,
        -- Ready-to-display lifecycle action (formatted server-side).
        CASE
            WHEN h.Field_name = 'Created'    THEN N'Ticket created'
            WHEN h.Field_name = 'Task Added' THEN ISNULL(h.New_nValue, N'Task added')
            WHEN h.Field_name = 'Status'     THEN N'Status changed: '   + ISNULL(NULLIF(h.Old_value, N''), N'(new)') + N' → ' + ISNULL(h.New_nValue, N'')
            WHEN h.Field_name = 'Category'   THEN N'Category changed: ' + ISNULL(NULLIF(h.Old_value, N''), N'-')     + N' → ' + ISNULL(h.New_nValue, N'')
            WHEN h.Field_name = 'DueDate'    THEN N'Due date updated'    + ISNULL(N' to ' + h.New_nValue, N'')
            ELSE h.Field_name + ISNULL(N': ' + NULLIF(h.Old_value, N''), N'') + ISNULL(N' → ' + h.New_nValue, N'')
        END AS Action
    FROM dbo.WO_update_history h
    LEFT JOIN dbo.Users u ON TRY_CAST(h.Updated_by AS INT) = u.UserId
    WHERE h.WOID = @WorkOrderId
    ORDER BY h.Updated_on ASC;
END
GO
