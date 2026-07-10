/* =============================================================================
   2026-06-29  Dashboard | Tickets by Status (DYNAMIC)  (status-breakdown donut)
   True GROUP BY STATUSNAME so the donut shows EVERY status present (In Progress,
   On Hold, Completed, Closed, Cancelled, Unassigned, ...) and auto-includes any
   new status added to StatusDefinition — no hardcoded status list.
   New-system tickets only (WORKORDERID >= 2026000000), scoped to @Year.
   ============================================================================= */
CREATE OR ALTER PROCEDURE dbo.usp_Dashboard_TicketsByStatus
    @Year INT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF @Year IS NULL SET @Year = YEAR(GETDATE());

    SELECT s.STATUSNAME AS StatusName,
           s.STATUSID   AS StatusId,
           COUNT(*)     AS Count
    FROM dbo.vw_WorkOrder_All w
    INNER JOIN dbo.StatusDefinition s ON s.STATUSID = w.STATUSID
    WHERE YEAR(w.CREATEDTIME) = @Year
      AND w.WORKORDERID >= 2026000000
    GROUP BY s.STATUSNAME, s.STATUSID
    ORDER BY COUNT(*) DESC;
END
