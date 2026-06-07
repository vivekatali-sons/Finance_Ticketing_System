-- ============================================================================
-- 2026-04-29  ·  usp_Dashboard_Summary — breach-percent rewrite
-- ============================================================================
-- Mirrors the lgl_usp_Dashboard_Summary fix shipped on Legal Desk 2026-04-28
-- (see legal-desk tracker LD5).
--
-- Problem
--   Result Set 1 (summary) returned no SlaBreachPercent and no AssignedTickets,
--   forcing the frontend to derive numbers from partial fields. The breach %
--   that the dashboard surfaced was historic only (BreachedClosed/TotalClosed)
--   so a project with 12 open-overdue tickets and 0 closed showed 0%.
--
--   Result Set 4 (workload) returned SlaCompliancePercent which the WHEN clause
--   sets to 100 when the consultant has no closed tickets yet — making the
--   frontend "100 - compliance" inversion display 0% breach for a consultant
--   whose every open ticket is overdue.
--
-- Fix
--   • Result Set 1 — add AssignedTickets (statusid 301), HighPriorityTickets
--     (priority 1 within the pending set), and SlaBreachPercent computed live
--     as Overdue / Total × 100. Backwards-compatible: existing fields kept.
--   • Result Set 4 — replace SlaCompliancePercent with SlaBreachPercent
--     (Overdue / TotalAssigned × 100). High = bad (matches the frontend
--     red colour scale).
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

    -- ─────────────────────────────────────────────────────────────────────────
    -- Result Set 1: Status summary counts (YTD)
    --   * AssignedTickets  — STATUSID = 301
    --   * HighPriorityTickets — PRIORITYID = 1 within pending
    --   * SlaBreachPercent — live: overdue ÷ total × 100 (matches frontend KPI)
    -- ─────────────────────────────────────────────────────────────────────────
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
        -- Live breach %: overdue / total × 100. Headline KPI source of truth.
        CASE
            WHEN COUNT(*) = 0 THEN 0
            ELSE CAST(ROUND(100.0 * SUM(CASE WHEN w.DUEBYTIME IS NOT NULL AND w.DUEBYTIME < GETDATE() AND s.ISPENDING = 1 THEN 1 ELSE 0 END) / COUNT(*), 0) AS INT)
        END AS SlaBreachPercent
    FROM scoped w
    INNER JOIN dbo.StatusDefinition s ON w.STATUSID = s.STATUSID;

    -- ─────────────────────────────────────────────────────────────────────────
    -- Result Set 2: Tickets by Priority (pending only)
    -- ─────────────────────────────────────────────────────────────────────────
    SELECT
        p.PRIORITYNAME AS PriorityName,
        p.PRIORITYID   AS PriorityId,
        COUNT(*)       AS TicketCount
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

    -- ─────────────────────────────────────────────────────────────────────────
    -- Result Set 3: Tickets by Category (top 10 open)
    -- ─────────────────────────────────────────────────────────────────────────
    SELECT TOP 10
        c.CATEGORYNAME AS CategoryName,
        c.CATEGORYID   AS CategoryId,
        COUNT(*)       AS TicketCount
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

    -- ─────────────────────────────────────────────────────────────────────────
    -- Result Set 4: Technician workload with breach %
    --   SlaBreachPercent now = Overdue / TotalAssigned × 100. Replaces
    --   SlaCompliancePercent which silently returned 100 for consultants
    --   with no closed tickets yet, masking heavy open-overdue loads.
    -- ─────────────────────────────────────────────────────────────────────────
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
            CASE
                WHEN COUNT(*) = 0 THEN 0
                ELSE CAST(ROUND(100.0 * SUM(CASE WHEN w.DUEBYTIME IS NOT NULL AND w.DUEBYTIME < GETDATE() AND s.ISPENDING = 1 THEN 1 ELSE 0 END) / COUNT(*), 0) AS INT)
            END AS SlaBreachPercent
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

    -- ─────────────────────────────────────────────────────────────────────────
    -- Result Set 5: Monthly trend
    -- ─────────────────────────────────────────────────────────────────────────
    SELECT
        FORMAT(w.CREATEDTIME, 'yyyy-MM') AS Month,
        COUNT(*) AS Created,
        SUM(CASE WHEN w.STATUSID = 3 THEN 1 ELSE 0 END) AS Closed
    FROM dbo.WorkOrder w
    WHERE YEAR(w.CREATEDTIME) = @Year
      AND (@TechnicianId IS NULL OR w.TECHNICIANID = @TechnicianId)
      AND (@TicketScope = 'all'
           OR (@TicketScope = 'assigned' AND w.TECHNICIANID = @CurrentUserId)
           OR (@TicketScope = 'own'      AND w.CREATEDBYID  = @CurrentUserId))
    GROUP BY FORMAT(w.CREATEDTIME, 'yyyy-MM')
    ORDER BY Month;

    -- ─────────────────────────────────────────────────────────────────────────
    -- Result Set 6: Breach Rate by Category (top 10)
    --   SlaPercent here = Breached / Total × 100. Frontend renders red on high.
    -- ─────────────────────────────────────────────────────────────────────────
    SELECT TOP 10
        c.CATEGORYNAME AS CategoryName,
        c.CATEGORYID   AS CategoryId,
        COUNT(*)       AS TotalTickets,
        SUM(CASE WHEN w.DUEBYTIME IS NOT NULL AND ((w.STATUSID IN (3, 4) AND w.COMPLETEDTIME IS NOT NULL AND w.COMPLETEDTIME <= w.DUEBYTIME) OR (s.ISPENDING = 1 AND w.DUEBYTIME >= GETDATE())) THEN 1 ELSE 0 END) AS CompliantTickets,
        SUM(CASE WHEN w.DUEBYTIME IS NOT NULL AND ((w.STATUSID IN (3, 4) AND w.COMPLETEDTIME IS NOT NULL AND w.COMPLETEDTIME >  w.DUEBYTIME) OR (s.ISPENDING = 1 AND w.DUEBYTIME <  GETDATE())) THEN 1 ELSE 0 END) AS BreachedTickets,
        CASE
            WHEN COUNT(*) = 0 THEN 0
            ELSE CAST(ROUND(100.0 * SUM(CASE WHEN w.DUEBYTIME IS NOT NULL AND ((w.STATUSID IN (3, 4) AND w.COMPLETEDTIME IS NOT NULL AND w.COMPLETEDTIME > w.DUEBYTIME) OR (s.ISPENDING = 1 AND w.DUEBYTIME < GETDATE())) THEN 1 ELSE 0 END) / COUNT(*), 0) AS INT)
        END AS SlaPercent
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
