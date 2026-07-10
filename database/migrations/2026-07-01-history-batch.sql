/* =============================================================================
   2026-07-01  Batch timeline/history for the Reports export
   -----------------------------------------------------------------------------
   Returns EVERY WO_update_history event (ticket lifecycle + task events:
   Task Added/Completed/Approved/Rejected/On Hold/...) for a CSV set of ticket ids,
   with the actor resolved to a full name + role, chronologically per ticket.
   One round-trip for the whole filtered report scope.
   ============================================================================= */
CREATE OR ALTER PROCEDURE dbo.usp_WorkOrder_GetHistoryBatch
    @WorkOrderIds NVARCHAR(MAX)
AS
BEGIN
    SET NOCOUNT ON;
    ;WITH ids AS (
        SELECT DISTINCT TRY_CONVERT(BIGINT, LTRIM(RTRIM(value))) AS WOID
        FROM STRING_SPLIT(@WorkOrderIds, ',')
        WHERE TRY_CONVERT(BIGINT, LTRIM(RTRIM(value))) IS NOT NULL
    )
    SELECT
        h.WOID AS WorkOrderId,
        ROW_NUMBER() OVER (PARTITION BY h.WOID ORDER BY h.Updated_on ASC, h.SLNO ASC) AS EventSeq,
        h.Field_name AS EventType,
        ISNULL(h.Field_desc, N'') AS EventDescription,
        ISNULL(h.Old_value, N'') AS OldValue,
        ISNULL(NULLIF(h.New_nValue, N''), ISNULL(h.Field_desc, h.Field_name)) AS Details,
        COALESCE(u.FullName, u.Username, NULLIF(LTRIM(RTRIM(h.Updated_by)), N''), N'System') AS DoneBy,
        ISNULL(u.[Role], N'') AS DoneByRole,
        h.Updated_on AS DoneOn
    FROM dbo.WO_update_history h
    INNER JOIN ids ON ids.WOID = h.WOID
    LEFT JOIN dbo.Users u ON TRY_CONVERT(BIGINT, h.Updated_by) = u.UserId
    ORDER BY h.WOID, h.Updated_on ASC, h.SLNO ASC;
END
GO
