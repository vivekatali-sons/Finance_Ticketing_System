-- Lightweight notification-bell feed: returns ONLY the active tickets that are
-- overdue or due-soon (next 48h), top 25, instead of the client downloading 100
-- full ticket rows to filter. Reads the LIVE table (alerts are about active work).
CREATE OR ALTER PROCEDURE dbo.usp_WorkOrder_Alerts
    @TechnicianId BIGINT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SELECT TOP (25)
        w.WORKORDERID AS WorkOrderId,
        w.TITLE       AS Title,
        w.DUEBYTIME   AS DueDate,
        CASE WHEN w.DUEBYTIME < GETDATE() THEN 1 ELSE 0 END AS IsOverdue,
        CASE WHEN @TechnicianId IS NOT NULL AND w.TECHNICIANID = @TechnicianId THEN 1 ELSE 0 END AS IsMine
    FROM dbo.WorkOrder w
    INNER JOIN dbo.StatusDefinition s ON s.STATUSID = w.STATUSID
    WHERE s.ISPENDING = 1
      AND w.TaskSlaPausedSince IS NULL
      AND w.DUEBYTIME IS NOT NULL
      AND w.DUEBYTIME < DATEADD(HOUR, 48, GETDATE())   -- overdue OR due within 48h
    ORDER BY w.DUEBYTIME ASC;
END
GO
