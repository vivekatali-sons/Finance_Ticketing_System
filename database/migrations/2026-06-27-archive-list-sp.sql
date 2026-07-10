-- PHASE 3: usp_WorkOrder_ListArchive  (browse archived/closed tickets, year + search + filters)
-- Reads vw_WorkOrder_All filtered to STATUSID=3 (archived) + optional created-year + the
-- same filter set as the All-Tickets list (Section / Business Unit / Assignee / Category /
-- created-date range). Output columns mirror usp_WorkOrder_List so the frontend reuses the
-- same row type. Run in FSS_ServiceDesk_V2 context.
CREATE OR ALTER PROCEDURE dbo.usp_WorkOrder_ListArchive
    @Year INT = NULL,                       -- NULL = all archived years
    @SearchTerm NVARCHAR(200) = NULL,
    @SectionIds NVARCHAR(400) = NULL,
    @BusinessUnitIds NVARCHAR(400) = NULL,
    @TechnicianIds NVARCHAR(400) = NULL,
    @CategoryIds NVARCHAR(400) = NULL,
    @CreatedDateFrom DATETIME = NULL,
    @CreatedDateTo DATETIME = NULL,
    @Page INT = 1,
    @PageSize INT = 20,
    @SortBy NVARCHAR(50) = 'CreatedDate',
    @SortDirection NVARCHAR(4) = 'DESC',
    @TotalCount INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Offset INT = (@Page - 1) * @PageSize;
    DECLARE @From DATETIME = CASE WHEN @Year IS NULL THEN NULL ELSE DATEFROMPARTS(@Year,1,1) END;
    DECLARE @To   DATETIME = CASE WHEN @Year IS NULL THEN NULL ELSE DATEFROMPARTS(@Year+1,1,1) END;
    DECLARE @Search BIGINT = TRY_CAST(REPLACE(REPLACE(ISNULL(@SearchTerm,''), '-', ''), ' ', '') AS BIGINT);

    SELECT @TotalCount = COUNT(*)
    FROM dbo.vw_WorkOrder_All w
    WHERE w.STATUSID = 3
      AND (@From IS NULL OR (w.CREATEDTIME >= @From AND w.CREATEDTIME < @To))
      AND (@SearchTerm IS NULL OR w.TITLE LIKE '%' + @SearchTerm + '%' OR @Search = w.WORKORDERID)
      AND (@SectionIds IS NULL OR w.SectionId IN (SELECT CAST(value AS INT) FROM STRING_SPLIT(@SectionIds, ',')))
      AND (@BusinessUnitIds IS NULL OR w.BusinessUnitId IN (SELECT CAST(value AS BIGINT) FROM STRING_SPLIT(@BusinessUnitIds, ',')))
      AND (@TechnicianIds IS NULL OR w.TECHNICIANID IN (SELECT CAST(value AS BIGINT) FROM STRING_SPLIT(@TechnicianIds, ',')))
      AND (@CategoryIds IS NULL OR w.CATEGORYID IN (SELECT CAST(value AS BIGINT) FROM STRING_SPLIT(@CategoryIds, ',')))
      AND (@CreatedDateFrom IS NULL OR w.CREATEDTIME >= @CreatedDateFrom)
      AND (@CreatedDateTo IS NULL OR w.CREATEDTIME < DATEADD(DAY, 1, @CreatedDateTo));

    ;WITH Paged AS (
        SELECT w.WORKORDERID, w.CREATEDTIME
        FROM dbo.vw_WorkOrder_All w
        WHERE w.STATUSID = 3
          AND (@From IS NULL OR (w.CREATEDTIME >= @From AND w.CREATEDTIME < @To))
          AND (@SearchTerm IS NULL OR w.TITLE LIKE '%' + @SearchTerm + '%' OR @Search = w.WORKORDERID)
          AND (@SectionIds IS NULL OR w.SectionId IN (SELECT CAST(value AS INT) FROM STRING_SPLIT(@SectionIds, ',')))
          AND (@BusinessUnitIds IS NULL OR w.BusinessUnitId IN (SELECT CAST(value AS BIGINT) FROM STRING_SPLIT(@BusinessUnitIds, ',')))
          AND (@TechnicianIds IS NULL OR w.TECHNICIANID IN (SELECT CAST(value AS BIGINT) FROM STRING_SPLIT(@TechnicianIds, ',')))
          AND (@CategoryIds IS NULL OR w.CATEGORYID IN (SELECT CAST(value AS BIGINT) FROM STRING_SPLIT(@CategoryIds, ',')))
          AND (@CreatedDateFrom IS NULL OR w.CREATEDTIME >= @CreatedDateFrom)
          AND (@CreatedDateTo IS NULL OR w.CREATEDTIME < DATEADD(DAY, 1, @CreatedDateTo))
        ORDER BY
            CASE WHEN @SortBy = 'CreatedDate' AND @SortDirection = 'ASC'  THEN w.CREATEDTIME END ASC,
            CASE WHEN @SortBy = 'CreatedDate' AND @SortDirection = 'DESC' THEN w.CREATEDTIME END DESC,
            CASE WHEN @SortBy = 'Title' AND @SortDirection = 'ASC'  THEN LTRIM(w.TITLE) END ASC,
            CASE WHEN @SortBy = 'Title' AND @SortDirection = 'DESC' THEN LTRIM(w.TITLE) END DESC,
            w.CREATEDTIME DESC
        OFFSET @Offset ROWS FETCH NEXT @PageSize ROWS ONLY
    )
    SELECT
        w.WORKORDERID AS WorkOrderId,
        w.TITLE AS Title,
        ISNULL(r.Full_Name, '') AS RequesterName,
        ISNULL(r.Email_Address, '') AS RequesterEmail,
        s.STATUSNAME AS StatusName,
        w.STATUSID AS StatusId,
        ISNULL(p.PRIORITYNAME, '') AS PriorityName,
        ISNULL(w.PRIORITYID, 0) AS PriorityId,
        ISNULL(c.CATEGORYNAME, '') AS CategoryName,
        sc.CATEGORYNAME AS SubCategoryName,
        t.TECHNICIAN_NAME AS TechnicianName,
        site.SITENAME AS SiteName,
        COALESCE(uc.FullName, r.Full_Name) AS CreatedByName,
        w.CREATEDTIME AS CreatedDate,
        w.COMPLETEDTIME AS DueDate,
        bu.BusinessUnitName AS BusinessUnitName, bu.BUCode AS BuCode, sec.Name AS SectionName, sec.Code AS SectionCode,
        0 AS IsOverdue
    FROM Paged pg
    INNER JOIN dbo.vw_WorkOrder_All w ON w.WORKORDERID = pg.WORKORDERID
    INNER JOIN dbo.StatusDefinition s ON w.STATUSID = s.STATUSID
    LEFT JOIN dbo.Requester r ON w.REQUESTERID = r.RequesterId
    LEFT JOIN dbo.PriorityDefinition p ON w.PRIORITYID = p.PRIORITYID
    LEFT JOIN dbo.CategoryDefinition c ON w.CATEGORYID = c.CATEGORYID
    LEFT JOIN dbo.CategoryDefinition sc ON w.SUBCATEGORYID = sc.CATEGORYID
    LEFT JOIN dbo.Technicians t ON w.TECHNICIANID = t.TECHNICIANID
    LEFT JOIN dbo.SiteDefinition site ON w.SITEID = site.SITEID
    LEFT JOIN dbo.BusinessUnitDefinition bu ON w.BusinessUnitId = bu.BusinessUnitId
    LEFT JOIN dbo.Finance_Section sec ON w.SectionId = sec.SectionId
    LEFT JOIN dbo.Users uc ON TRY_CONVERT(BIGINT, w.CREATEDBYID) = uc.UserId
    ORDER BY
        CASE WHEN @SortBy = 'CreatedDate' AND @SortDirection = 'ASC'  THEN w.CREATEDTIME END ASC,
        CASE WHEN @SortBy = 'CreatedDate' AND @SortDirection = 'DESC' THEN w.CREATEDTIME END DESC,
        CASE WHEN @SortBy = 'Title' AND @SortDirection = 'ASC'  THEN LTRIM(w.TITLE) END ASC,
        CASE WHEN @SortBy = 'Title' AND @SortDirection = 'DESC' THEN LTRIM(w.TITLE) END DESC,
        w.CREATEDTIME DESC
    OPTION (RECOMPILE);
END
GO
-- year counts for the Archive page tabs
CREATE OR ALTER PROCEDURE dbo.usp_WorkOrder_ArchiveYears
AS
BEGIN
    SET NOCOUNT ON;
    SELECT YEAR(CREATEDTIME) AS [Year], COUNT(*) AS Cnt
    FROM dbo.vw_WorkOrder_All
    WHERE STATUSID = 3
    GROUP BY YEAR(CREATEDTIME)
    ORDER BY [Year] DESC;
END
GO
