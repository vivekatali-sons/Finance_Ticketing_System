-- ============================================================================
-- 2026-04-29  ·  usp_Dashboard_Summary — unassigned KPI fields
-- ============================================================================
-- Adds 4 new fields to Result Set 1 so the Unassigned Tickets page can drive
-- its KPI cards from the SP (single source of truth, no frontend math):
--   UnassignedHighPriorityTickets   — unassigned + priority 1 (High)
--   UnassignedNewToday              — unassigned created today
--   UnassignedThisWeek              — unassigned created in last 7 days
--   UnassignedOlderThan24h          — unassigned older than 24 hours
-- All of these are derived from the same scoped CTE used for existing fields,
-- so the year + technician filter applies consistently.
-- ============================================================================

SET QUOTED_IDENTIFIER ON;
GO

CREATE OR ALTER PROCEDURE [dbo].[usp_Dashboard_Summary]
    @TechnicianId BIGINT = NULL,
    @TicketScope NVARCHAR(20) = 'all',
    @CurrentUserId BIGINT = NULL,
    @Year INT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF @Year IS NULL
        SET @Year = YEAR(GETDATE());

    ;WITH scoped AS (
        SELECT w.*
        FROM dbo.WorkOrder w
        INNER JOIN dbo.StatusDefinition s ON w.STATUSID = s.STATUSID
        WHERE YEAR(w.CREATEDTIME) = @Year
          AND (@TechnicianId IS NULL OR w.TECHNICIANID = @TechnicianId)
          AND (@TicketScope = 'all'
               OR (@TicketScope = 'assigned' AND w.TECHNICIANID = @CurrentUserId)
               OR (@TicketScope = 'own'      AND w.CREATEDBYID  = @CurrentUserId))
    )
    SELECT
        COUNT(*) AS TotalTickets,
        SUM(CASE WHEN s.ISPENDING = 1 THEN 1 ELSE 0 END) AS OpenTickets,
        SUM(CASE WHEN w.STATUSID = 301 THEN 1 ELSE 0 END) AS AssignedTickets,
        SUM(CASE WHEN w.STATUSID = 1   THEN 1 ELSE 0 END) AS InProgressTickets,
        SUM(CASE WHEN w.STATUSID = 2   THEN 1 ELSE 0 END) AS OnHoldTickets,
        SUM(CASE WHEN w.STATUSID = 4   THEN 1 ELSE 0 END) AS ResolvedTickets,
        SUM(CASE WHEN w.STATUSID = 3   THEN 1 ELSE 0 END) AS ClosedTickets,
        SUM(CASE WHEN w.STATUSID = 602 THEN 1 ELSE 0 END) AS CancelledTickets,
        SUM(CASE WHEN w.TECHNICIANID IS NULL AND s.ISPENDING = 1 THEN 1 ELSE 0 END) AS UnassignedTickets,
        SUM(CASE WHEN w.DUEBYTIME IS NOT NULL AND w.DUEBYTIME < GETDATE() AND s.ISPENDING = 1 THEN 1 ELSE 0 END) AS OverdueTickets,
        SUM(CASE WHEN w.DUEBYTIME IS NOT NULL AND w.DUEBYTIME >= GETDATE() AND s.ISPENDING = 1 THEN 1 ELSE 0 END) AS WithinSLATickets,
        SUM(CASE WHEN s.ISPENDING = 1 AND w.PRIORITYID = 1 THEN 1 ELSE 0 END) AS HighPriorityTickets,
        SUM(CASE WHEN w.STATUSID IN (3, 4) AND w.DUEBYTIME IS NOT NULL AND w.COMPLETEDTIME IS NOT NULL AND w.COMPLETEDTIME <= w.DUEBYTIME THEN 1 ELSE 0 END) AS CompliantClosedTickets,
        SUM(CASE WHEN w.STATUSID IN (3, 4) AND w.DUEBYTIME IS NOT NULL AND w.COMPLETEDTIME IS NOT NULL AND w.COMPLETEDTIME >  w.DUEBYTIME THEN 1 ELSE 0 END) AS BreachedClosedTickets,
        SUM(CASE WHEN CAST(w.CREATEDTIME AS DATE) = CAST(GETDATE() AS DATE) THEN 1 ELSE 0 END) AS CreatedToday,
        SUM(CASE WHEN w.STATUSID = 3 AND CAST(w.COMPLETEDTIME AS DATE) = CAST(GETDATE() AS DATE) THEN 1 ELSE 0 END) AS ClosedToday,
        ISNULL(AVG(CASE WHEN w.STATUSID IN (3, 4) AND w.COMPLETEDTIME IS NOT NULL THEN DATEDIFF(HOUR, w.CREATEDTIME, w.COMPLETEDTIME) ELSE NULL END), 0) AS AvgResolutionHours,
        CASE
            WHEN COUNT(*) = 0 THEN 0
            ELSE CAST(ROUND(100.0 * SUM(CASE WHEN w.DUEBYTIME IS NOT NULL AND w.DUEBYTIME < GETDATE() AND s.ISPENDING = 1 THEN 1 ELSE 0 END) / COUNT(*), 0) AS INT)
        END AS SlaBreachPercent,
        -- Unassigned-specific KPI fields (Unassigned Tickets page)
        SUM(CASE WHEN w.TECHNICIANID IS NULL AND s.ISPENDING = 1 AND w.PRIORITYID = 1 THEN 1 ELSE 0 END) AS UnassignedHighPriorityTickets,
        SUM(CASE WHEN w.TECHNICIANID IS NULL AND s.ISPENDING = 1 AND CAST(w.CREATEDTIME AS DATE) = CAST(GETDATE() AS DATE) THEN 1 ELSE 0 END) AS UnassignedNewToday,
        SUM(CASE WHEN w.TECHNICIANID IS NULL AND s.ISPENDING = 1 AND w.CREATEDTIME >= DATEADD(DAY, -7, GETDATE()) THEN 1 ELSE 0 END) AS UnassignedThisWeek,
        SUM(CASE WHEN w.TECHNICIANID IS NULL AND s.ISPENDING = 1 AND w.CREATEDTIME <  DATEADD(HOUR, -24, GETDATE()) THEN 1 ELSE 0 END) AS UnassignedOlderThan24h
    FROM scoped w
    INNER JOIN dbo.StatusDefinition s ON w.STATUSID = s.STATUSID;

    -- Result Set 2..6 unchanged from fixes_apr29_dashboard.sql
    SELECT p.PRIORITYNAME AS PriorityName, p.PRIORITYID AS PriorityId, COUNT(*) AS TicketCount
    FROM dbo.WorkOrder w
    INNER JOIN dbo.PriorityDefinition p ON w.PRIORITYID = p.PRIORITYID
    INNER JOIN dbo.StatusDefinition   s ON w.STATUSID   = s.STATUSID
    WHERE s.ISPENDING = 1
      AND YEAR(w.CREATEDTIME) = @Year
      AND (@TechnicianId IS NULL OR w.TECHNICIANID = @TechnicianId)
      AND (@TicketScope = 'all'
           OR (@TicketScope = 'assigned' AND w.TECHNICIANID = @CurrentUserId)
           OR (@TicketScope = 'own'      AND w.CREATEDBYID  = @CurrentUserId))
    GROUP BY p.PRIORITYNAME, p.PRIORITYID
    ORDER BY p.PRIORITYID;

    SELECT TOP 10 c.CATEGORYNAME AS CategoryName, c.CATEGORYID AS CategoryId, COUNT(*) AS TicketCount
    FROM dbo.WorkOrder w
    INNER JOIN dbo.CategoryDefinition c ON w.CATEGORYID = c.CATEGORYID
    INNER JOIN dbo.StatusDefinition   s ON w.STATUSID   = s.STATUSID
    WHERE s.ISPENDING = 1
      AND YEAR(w.CREATEDTIME) = @Year
      AND (@TechnicianId IS NULL OR w.TECHNICIANID = @TechnicianId)
      AND (@TicketScope = 'all'
           OR (@TicketScope = 'assigned' AND w.TECHNICIANID = @CurrentUserId)
           OR (@TicketScope = 'own'      AND w.CREATEDBYID  = @CurrentUserId))
    GROUP BY c.CATEGORYNAME, c.CATEGORYID
    ORDER BY COUNT(*) DESC;

    IF @TechnicianId IS NULL
    BEGIN
        SELECT
            t.TECHNICIANID    AS TechnicianId,
            t.TECHNICIAN_NAME AS TechnicianName,
            COUNT(*)          AS TotalAssigned,
            SUM(CASE WHEN s.ISPENDING = 1 THEN 1 ELSE 0 END) AS OpenTickets,
            SUM(CASE WHEN w.DUEBYTIME IS NOT NULL AND w.DUEBYTIME < GETDATE() AND s.ISPENDING = 1 THEN 1 ELSE 0 END) AS OverdueTickets,
            SUM(CASE WHEN w.STATUSID = 3 THEN 1 ELSE 0 END) AS ClosedTickets,
            ISNULL(AVG(CASE WHEN w.STATUSID IN (3, 4) AND w.COMPLETEDTIME IS NOT NULL THEN DATEDIFF(HOUR, w.CREATEDTIME, w.COMPLETEDTIME) ELSE NULL END), 0) AS AvgResolutionHours,
            ISNULL(AVG(CASE WHEN sla.SLAID IS NOT NULL THEN (ISNULL(sla.DUEBYDAYS, 0) * 9) + ISNULL(sla.DUEBYHOURS, 0) ELSE NULL END), 0) AS AvgTargetHours,
            ISNULL(AVG(CASE WHEN w.STATUSID IN (3, 4) AND w.COMPLETEDTIME IS NOT NULL THEN DATEDIFF(HOUR, w.CREATEDTIME, w.COMPLETEDTIME) ELSE NULL END), 0) AS AvgActualHours,
            CASE WHEN COUNT(*) = 0 THEN 0
                 ELSE CAST(ROUND(100.0 * SUM(CASE WHEN w.DUEBYTIME IS NOT NULL AND w.DUEBYTIME < GETDATE() AND s.ISPENDING = 1 THEN 1 ELSE 0 END) / COUNT(*), 0) AS INT) END AS SlaBreachPercent
        FROM dbo.WorkOrder w
        INNER JOIN dbo.Technicians       t ON w.TECHNICIANID = t.TECHNICIANID
        INNER JOIN dbo.StatusDefinition  s ON w.STATUSID     = s.STATUSID
        LEFT  JOIN dbo.SLADefinition   sla ON w.SLAID        = sla.SLAID
        WHERE ISNULL(t.ISDELETED, 0) = 0
          AND YEAR(w.CREATEDTIME) = @Year
          AND (@TicketScope = 'all'
               OR (@TicketScope = 'assigned' AND w.TECHNICIANID = @CurrentUserId)
               OR (@TicketScope = 'own'      AND w.CREATEDBYID  = @CurrentUserId))
        GROUP BY t.TECHNICIANID, t.TECHNICIAN_NAME
        ORDER BY OpenTickets DESC;
    END

    SELECT FORMAT(w.CREATEDTIME, 'yyyy-MM') AS Month, COUNT(*) AS Created,
        SUM(CASE WHEN w.STATUSID = 3 THEN 1 ELSE 0 END) AS Closed
    FROM dbo.WorkOrder w
    WHERE YEAR(w.CREATEDTIME) = @Year
      AND (@TechnicianId IS NULL OR w.TECHNICIANID = @TechnicianId)
      AND (@TicketScope = 'all'
           OR (@TicketScope = 'assigned' AND w.TECHNICIANID = @CurrentUserId)
           OR (@TicketScope = 'own'      AND w.CREATEDBYID  = @CurrentUserId))
    GROUP BY FORMAT(w.CREATEDTIME, 'yyyy-MM')
    ORDER BY Month;

    SELECT TOP 10
        c.CATEGORYNAME AS CategoryName,
        c.CATEGORYID   AS CategoryId,
        COUNT(*)       AS TotalTickets,
        SUM(CASE WHEN w.DUEBYTIME IS NOT NULL AND ((w.STATUSID IN (3, 4) AND w.COMPLETEDTIME IS NOT NULL AND w.COMPLETEDTIME <= w.DUEBYTIME) OR (s.ISPENDING = 1 AND w.DUEBYTIME >= GETDATE())) THEN 1 ELSE 0 END) AS CompliantTickets,
        SUM(CASE WHEN w.DUEBYTIME IS NOT NULL AND ((w.STATUSID IN (3, 4) AND w.COMPLETEDTIME IS NOT NULL AND w.COMPLETEDTIME >  w.DUEBYTIME) OR (s.ISPENDING = 1 AND w.DUEBYTIME <  GETDATE())) THEN 1 ELSE 0 END) AS BreachedTickets,
        CASE WHEN COUNT(*) = 0 THEN 0
             ELSE CAST(ROUND(100.0 * SUM(CASE WHEN w.DUEBYTIME IS NOT NULL AND ((w.STATUSID IN (3, 4) AND w.COMPLETEDTIME IS NOT NULL AND w.COMPLETEDTIME > w.DUEBYTIME) OR (s.ISPENDING = 1 AND w.DUEBYTIME < GETDATE())) THEN 1 ELSE 0 END) / COUNT(*), 0) AS INT) END AS SlaPercent
    FROM dbo.WorkOrder w
    INNER JOIN dbo.CategoryDefinition c ON w.CATEGORYID = c.CATEGORYID
    INNER JOIN dbo.StatusDefinition   s ON w.STATUSID   = s.STATUSID
    WHERE YEAR(w.CREATEDTIME) = @Year
      AND (@TechnicianId IS NULL OR w.TECHNICIANID = @TechnicianId)
      AND (@TicketScope = 'all'
           OR (@TicketScope = 'assigned' AND w.TECHNICIANID = @CurrentUserId)
           OR (@TicketScope = 'own'      AND w.CREATEDBYID  = @CurrentUserId))
    GROUP BY c.CATEGORYNAME, c.CATEGORYID
    ORDER BY TotalTickets DESC;
END
GO
