/* =============================================================================
   2026-07-01  Dashboard KPI card drill-down (accurate, new-system only)
   Returns EXACTLY the tickets behind a KPI card: new-system (WORKORDERID>=2026000000),
   scoped to @Year, matching @StatusIds (CSV, NULL = all) and/or @Overdue, paginated,
   plus a Section bifurcation over the full matching set (not just the page).
   3 result sets: (1) section bifurcation, (2) total count, (3) page of tickets.
   ============================================================================= */
CREATE OR ALTER PROCEDURE dbo.usp_Dashboard_TicketDrilldown
    @Year          INT = NULL,
    @StatusIds     NVARCHAR(100) = NULL,   -- e.g. '3,4'; NULL = all statuses
    @Overdue       BIT = 0,
    @SectionId     INT = NULL,
    @BusinessUnitId BIGINT = NULL,
    @TechnicianId  BIGINT = NULL,
    @SearchTerm    NVARCHAR(200) = NULL,   -- matches ticket title / id / assignee name
    @Page          INT = 1,
    @PageSize      INT = 10
AS
BEGIN
    SET NOCOUNT ON;
    IF @Year IS NULL SET @Year = YEAR(GETDATE());
    IF @Page < 1 SET @Page = 1;
    IF @PageSize < 1 SET @PageSize = 10;

    -- Matching set into a temp table so all 3 result sets can reuse it (a CTE would
    -- only scope to the first statement).
    SELECT w.WORKORDERID, w.TITLE, w.SectionId, w.BusinessUnitId, w.STATUSID,
           w.TECHNICIANID, w.CREATEDTIME, w.DUEBYTIME
    INTO #m
    FROM dbo.vw_WorkOrder_All w
    JOIN dbo.StatusDefinition sd ON sd.STATUSID = w.STATUSID
    WHERE w.WORKORDERID >= 2026000000
      AND YEAR(w.CREATEDTIME) = @Year
      AND (@StatusIds IS NULL
           OR w.STATUSID IN (SELECT TRY_CONVERT(BIGINT, LTRIM(RTRIM(value))) FROM STRING_SPLIT(@StatusIds, ',')))
      AND (@Overdue = 0
           OR (w.DUEBYTIME IS NOT NULL AND w.DUEBYTIME < GETDATE() AND sd.ISPENDING = 1 AND w.TaskSlaPausedSince IS NULL))
      AND (@SectionId IS NULL OR w.SectionId = @SectionId)
      AND (@BusinessUnitId IS NULL OR w.BusinessUnitId = @BusinessUnitId)
      AND (@TechnicianId IS NULL OR w.TECHNICIANID = @TechnicianId)
      AND (@SearchTerm IS NULL OR LTRIM(RTRIM(@SearchTerm)) = ''
           OR w.TITLE LIKE '%' + @SearchTerm + '%'
           OR CAST(w.WORKORDERID AS NVARCHAR(50)) LIKE '%' + @SearchTerm + '%'
           OR w.TECHNICIANID IN (SELECT TECHNICIANID FROM dbo.Technicians WHERE TECHNICIAN_NAME LIKE '%' + @SearchTerm + '%'));

    -- (1) section bifurcation over the FULL matching set
    SELECT ISNULL(fs.Code, '(none)') AS SectionCode, COUNT(*) AS Count
    FROM #m m LEFT JOIN dbo.Finance_Section fs ON fs.SectionId = m.SectionId
    GROUP BY ISNULL(fs.Code, '(none)')
    ORDER BY COUNT(*) DESC, SectionCode;

    -- (2) total
    SELECT COUNT(*) AS Total FROM #m;

    -- (3) page of tickets
    SELECT m.WORKORDERID AS WorkOrderId,
           m.TITLE       AS Title,
           ISNULL(fs.Code, '(none)') AS SectionCode,
           ISNULL(bu.BUCode, ISNULL(bu.BusinessUnitName, '-')) AS BusinessUnit,
           st.STATUSNAME AS StatusName,
           ISNULL(tech.TECHNICIAN_NAME, 'Unassigned') AS Assignee,
           m.CREATEDTIME AS CreatedDate,
           m.DUEBYTIME   AS DueDate
    FROM #m m
    LEFT JOIN dbo.Finance_Section fs        ON fs.SectionId = m.SectionId
    LEFT JOIN dbo.BusinessUnitDefinition bu ON bu.BusinessUnitId = m.BusinessUnitId
    LEFT JOIN dbo.StatusDefinition st       ON st.STATUSID = m.STATUSID
    LEFT JOIN dbo.Technicians tech          ON tech.TECHNICIANID = m.TECHNICIANID
    ORDER BY m.CREATEDTIME DESC, m.WORKORDERID DESC
    OFFSET (@Page - 1) * @PageSize ROWS FETCH NEXT @PageSize ROWS ONLY;

    DROP TABLE #m;
END
