/* =============================================================================
   2026-06-29  Dashboard | Open Tickets by Business Unit  (punch-list #1)
   Current snapshot of OPEN tickets (In Progress + On Hold) grouped by BU, for a
   full-width bar chart on the Dashboard. Read-only; additive (new SP).
   (Closed tickets live in the archive tables, so the live WorkOrder table is the
   current set; we count active statuses only.)
   ============================================================================= */
CREATE OR ALTER PROCEDURE dbo.usp_Dashboard_TicketsByBusinessUnit
AS
BEGIN
    SET NOCOUNT ON;
    -- LEFT JOIN from the BU master so ALL active BUs appear (0 for those with no open
    -- tickets), with their code. Counts open (In Progress + On Hold) new-system tickets.
    SELECT bu.BusinessUnitName AS BusinessUnitName,
           bu.BUCode           AS BusinessUnitCode,
           COUNT(w.WORKORDERID) AS Count
    FROM dbo.BusinessUnitDefinition bu
    LEFT JOIN dbo.WorkOrder w
           ON w.BusinessUnitId = bu.BusinessUnitId
          AND w.STATUSID IN (1, 2)
          AND w.WORKORDERID >= 2026000000
    WHERE bu.IsActive = 1
    GROUP BY bu.BusinessUnitName, bu.BUCode
    ORDER BY COUNT(w.WORKORDERID) DESC, bu.BusinessUnitName;
END
