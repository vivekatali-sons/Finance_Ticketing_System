-- 2026-06-26  Hide status-600 'Unassigned' (inbound vendor-email, pre-triage) tickets from the
-- main ticket list + KPIs (usp_WorkOrder_List). They appear only in the dedicated Unassigned
-- triage view (usp_WorkOrder_ListUnassigned). Idempotent (CREATE OR ALTER).

CREATE OR ALTER PROCEDURE [dbo].[usp_WorkOrder_List]
    @Page INT = 1,
    @PageSize INT = 20,
    @StatusId BIGINT = NULL,
    @StatusIds NVARCHAR(400) = NULL,
    @PriorityId BIGINT = NULL,
    @PriorityIds NVARCHAR(400) = NULL,
    @CategoryId BIGINT = NULL,
    @CategoryIds NVARCHAR(400) = NULL,
    @SubCategoryId BIGINT = NULL,
    @TechnicianId BIGINT = NULL,
    @TechnicianIds NVARCHAR(400) = NULL,
    @BusinessUnitIds NVARCHAR(400) = NULL,
    @SectionIds NVARCHAR(400) = NULL,
    @SiteId BIGINT = NULL,
    @CreatedById BIGINT = NULL,
    @CreatedDateFrom DATETIME = NULL,
    @CreatedDateTo DATETIME = NULL,
    @DueDateFrom DATETIME = NULL,
    @DueDateTo DATETIME = NULL,
    @SearchTerm NVARCHAR(200) = NULL,
    @SortBy NVARCHAR(50) = 'CreatedDate',
    @SortDirection NVARCHAR(4) = 'DESC',
    @TicketScope NVARCHAR(20) = 'all',
    @CurrentUserId BIGINT = NULL,
    @UnassignedOnly BIT = 0,
    @AssignedToMe BIT = 0,
    @PendingOnly BIT = 0,
    @SLABreached BIT = 0,
    @Overdue BIT = 0,
    @TotalCount INT OUTPUT,
    @KpiTotal INT OUTPUT,
    @KpiInProgress INT OUTPUT,
    @KpiOpen INT OUTPUT,
    @KpiOnHold INT OUTPUT,
    @KpiOverdue INT OUTPUT,
    @KpiHighPriority INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Offset INT = (@Page - 1) * @PageSize;

    -- "Assigned to me": map the logged-in USER to their TECHNICIAN id by email
    -- (Users.Email = Technicians.Emp_EmailID). NULL if the user is not an assignee.
    DECLARE @MyTechId BIGINT = NULL;
    IF @AssignedToMe = 1
        SELECT TOP 1 @MyTechId = t.TECHNICIANID
        FROM dbo.Technicians t
        JOIN dbo.Users u ON LOWER(LTRIM(RTRIM(t.Emp_EmailID))) = LOWER(LTRIM(RTRIM(u.Email)))
        WHERE u.UserId = @CurrentUserId AND ISNULL(t.ISDELETED, 0) = 0;

    -- KPI breakdown computed SERVER-SIDE over the CONTEXT filters
    -- (date/section/BU/category/assignee/search/scope/unassigned) but NOT narrowed by
    -- the status/priority/overdue card drilldowns, so the cards stay a stable, clickable
    -- breakdown that always reflects the same context as the list (single source of truth).
    SELECT
        @KpiTotal        = COUNT(*),
        @KpiInProgress   = SUM(CASE WHEN w.STATUSID = 1 THEN 1 ELSE 0 END),
        @KpiOpen         = SUM(CASE WHEN s.ISPENDING = 1 THEN 1 ELSE 0 END),
        @KpiOnHold       = SUM(CASE WHEN w.STATUSID = 2 THEN 1 ELSE 0 END),
        @KpiOverdue      = SUM(CASE WHEN w.DUEBYTIME IS NOT NULL AND w.DUEBYTIME < GETDATE() AND s.ISPENDING = 1 AND w.TaskSlaPausedSince IS NULL THEN 1 ELSE 0 END),
        @KpiHighPriority = SUM(CASE WHEN w.PRIORITYID = 1 THEN 1 ELSE 0 END)
    FROM dbo.WorkOrder w
    INNER JOIN dbo.StatusDefinition s ON w.STATUSID = s.STATUSID
    WHERE (@CategoryId IS NULL OR w.CATEGORYID = @CategoryId)
      AND (@CategoryIds IS NULL OR w.CATEGORYID IN (SELECT CAST(value AS BIGINT) FROM STRING_SPLIT(@CategoryIds, ',')))
      AND (@SubCategoryId IS NULL OR w.SUBCATEGORYID = @SubCategoryId)
      AND (@TechnicianId IS NULL OR w.TECHNICIANID = @TechnicianId)
      AND (@TechnicianIds IS NULL OR w.TECHNICIANID IN (SELECT CAST(value AS BIGINT) FROM STRING_SPLIT(@TechnicianIds, ',')))
      AND (@AssignedToMe = 0 OR w.TECHNICIANID = @MyTechId)
      AND (@BusinessUnitIds IS NULL OR w.BusinessUnitId IN (SELECT CAST(value AS BIGINT) FROM STRING_SPLIT(@BusinessUnitIds, ',')))
      AND (@SectionIds IS NULL OR w.SectionId IN (SELECT CAST(value AS INT) FROM STRING_SPLIT(@SectionIds, ',')))
      AND (@SiteId IS NULL OR w.SITEID = @SiteId)
      AND (@CreatedById IS NULL OR w.CREATEDBYID = CONVERT(NVARCHAR(50), @CreatedById))
      AND (@CreatedDateFrom IS NULL OR w.CREATEDTIME >= @CreatedDateFrom)
      AND (@CreatedDateTo IS NULL OR w.CREATEDTIME < DATEADD(DAY, 1, @CreatedDateTo))
      AND (@DueDateFrom IS NULL OR w.DUEBYTIME >= @DueDateFrom)
      AND (@DueDateTo IS NULL OR w.DUEBYTIME < DATEADD(DAY, 1, @DueDateTo))
      AND (@SearchTerm IS NULL OR w.TITLE LIKE '%' + @SearchTerm + '%' OR TRY_CAST(REPLACE(REPLACE(@SearchTerm, '-', ''), ' ', '') AS BIGINT) = w.WORKORDERID)
      AND (@UnassignedOnly = 0 OR (w.TECHNICIANID IS NULL AND s.ISPENDING = 1))
      AND w.STATUSID <> 600  -- vendor-email tickets awaiting triage live only in the Unassigned view
      AND (@TicketScope = 'all' OR (@TicketScope = 'assigned' AND w.TECHNICIANID = @CurrentUserId) OR (@TicketScope = 'own' AND TRY_CONVERT(BIGINT, w.CREATEDBYID) = @CurrentUserId));

    SELECT @TotalCount = COUNT(*)
    FROM dbo.WorkOrder w
    INNER JOIN dbo.StatusDefinition s ON w.STATUSID = s.STATUSID
    WHERE (@StatusId IS NULL OR w.STATUSID = @StatusId)
      AND (@StatusIds IS NULL OR w.STATUSID IN (SELECT CAST(value AS BIGINT) FROM STRING_SPLIT(@StatusIds, ',')))
      AND (@PriorityId IS NULL OR w.PRIORITYID = @PriorityId)
      AND (@PriorityIds IS NULL OR w.PRIORITYID IN (SELECT CAST(value AS BIGINT) FROM STRING_SPLIT(@PriorityIds, ',')))
      AND (@CategoryId IS NULL OR w.CATEGORYID = @CategoryId)
      AND (@CategoryIds IS NULL OR w.CATEGORYID IN (SELECT CAST(value AS BIGINT) FROM STRING_SPLIT(@CategoryIds, ',')))
      AND (@SubCategoryId IS NULL OR w.SUBCATEGORYID = @SubCategoryId)
      AND (@TechnicianId IS NULL OR w.TECHNICIANID = @TechnicianId)
      AND (@TechnicianIds IS NULL OR w.TECHNICIANID IN (SELECT CAST(value AS BIGINT) FROM STRING_SPLIT(@TechnicianIds, ',')))
      AND (@AssignedToMe = 0 OR w.TECHNICIANID = @MyTechId)
      AND (@BusinessUnitIds IS NULL OR w.BusinessUnitId IN (SELECT CAST(value AS BIGINT) FROM STRING_SPLIT(@BusinessUnitIds, ',')))
      AND (@SectionIds IS NULL OR w.SectionId IN (SELECT CAST(value AS INT) FROM STRING_SPLIT(@SectionIds, ',')))
      AND (@SiteId IS NULL OR w.SITEID = @SiteId)
      AND (@CreatedById IS NULL OR w.CREATEDBYID = CONVERT(NVARCHAR(50), @CreatedById))
      AND (@CreatedDateFrom IS NULL OR w.CREATEDTIME >= @CreatedDateFrom)
      AND (@CreatedDateTo IS NULL OR w.CREATEDTIME < DATEADD(DAY, 1, @CreatedDateTo))
      AND (@DueDateFrom IS NULL OR w.DUEBYTIME >= @DueDateFrom)
      AND (@DueDateTo IS NULL OR w.DUEBYTIME < DATEADD(DAY, 1, @DueDateTo))
      AND (@SearchTerm IS NULL OR w.TITLE LIKE '%' + @SearchTerm + '%' OR TRY_CAST(REPLACE(REPLACE(@SearchTerm, '-', ''), ' ', '') AS BIGINT) = w.WORKORDERID)
      AND (@UnassignedOnly = 0 OR (w.TECHNICIANID IS NULL AND s.ISPENDING = 1))
      AND w.STATUSID <> 600  -- vendor-email tickets awaiting triage live only in the Unassigned view
      AND (@PendingOnly = 0 OR s.ISPENDING = 1)
      AND (@SLABreached = 0 OR (w.DUEBYTIME IS NOT NULL AND (
            (w.STATUSID IN (3, 4) AND w.COMPLETEDTIME IS NOT NULL AND w.COMPLETEDTIME > w.DUEBYTIME)
            OR (s.ISPENDING = 1 AND w.DUEBYTIME < GETDATE() AND w.TaskSlaPausedSince IS NULL)
          )))
      AND (@Overdue = 0 OR (w.DUEBYTIME IS NOT NULL AND w.DUEBYTIME < GETDATE() AND s.ISPENDING = 1 AND w.TaskSlaPausedSince IS NULL))
      AND (@TicketScope = 'all' OR (@TicketScope = 'assigned' AND w.TECHNICIANID = @CurrentUserId) OR (@TicketScope = 'own' AND TRY_CONVERT(BIGINT, w.CREATEDBYID) = @CurrentUserId));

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
        w.DUEBYTIME AS DueDate,
        bu.BusinessUnitName AS BusinessUnitName, bu.BUCode AS BuCode, sec.Name AS SectionName, sec.Code AS SectionCode,
        CASE WHEN w.DUEBYTIME IS NOT NULL AND w.DUEBYTIME < GETDATE() AND s.ISPENDING = 1 AND w.TaskSlaPausedSince IS NULL THEN 1 ELSE 0 END AS IsOverdue
    FROM dbo.WorkOrder w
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
    WHERE (@StatusId IS NULL OR w.STATUSID = @StatusId)
      AND (@StatusIds IS NULL OR w.STATUSID IN (SELECT CAST(value AS BIGINT) FROM STRING_SPLIT(@StatusIds, ',')))
      AND (@PriorityId IS NULL OR w.PRIORITYID = @PriorityId)
      AND (@PriorityIds IS NULL OR w.PRIORITYID IN (SELECT CAST(value AS BIGINT) FROM STRING_SPLIT(@PriorityIds, ',')))
      AND (@CategoryId IS NULL OR w.CATEGORYID = @CategoryId)
      AND (@CategoryIds IS NULL OR w.CATEGORYID IN (SELECT CAST(value AS BIGINT) FROM STRING_SPLIT(@CategoryIds, ',')))
      AND (@SubCategoryId IS NULL OR w.SUBCATEGORYID = @SubCategoryId)
      AND (@TechnicianId IS NULL OR w.TECHNICIANID = @TechnicianId)
      AND (@TechnicianIds IS NULL OR w.TECHNICIANID IN (SELECT CAST(value AS BIGINT) FROM STRING_SPLIT(@TechnicianIds, ',')))
      AND (@AssignedToMe = 0 OR w.TECHNICIANID = @MyTechId)
      AND (@BusinessUnitIds IS NULL OR w.BusinessUnitId IN (SELECT CAST(value AS BIGINT) FROM STRING_SPLIT(@BusinessUnitIds, ',')))
      AND (@SectionIds IS NULL OR w.SectionId IN (SELECT CAST(value AS INT) FROM STRING_SPLIT(@SectionIds, ',')))
      AND (@SiteId IS NULL OR w.SITEID = @SiteId)
      AND (@CreatedById IS NULL OR w.CREATEDBYID = CONVERT(NVARCHAR(50), @CreatedById))
      AND (@CreatedDateFrom IS NULL OR w.CREATEDTIME >= @CreatedDateFrom)
      AND (@CreatedDateTo IS NULL OR w.CREATEDTIME < DATEADD(DAY, 1, @CreatedDateTo))
      AND (@DueDateFrom IS NULL OR w.DUEBYTIME >= @DueDateFrom)
      AND (@DueDateTo IS NULL OR w.DUEBYTIME < DATEADD(DAY, 1, @DueDateTo))
      AND (@SearchTerm IS NULL OR w.TITLE LIKE '%' + @SearchTerm + '%' OR TRY_CAST(REPLACE(REPLACE(@SearchTerm, '-', ''), ' ', '') AS BIGINT) = w.WORKORDERID)
      AND (@UnassignedOnly = 0 OR (w.TECHNICIANID IS NULL AND s.ISPENDING = 1))
      AND w.STATUSID <> 600  -- vendor-email tickets awaiting triage live only in the Unassigned view
      AND (@PendingOnly = 0 OR s.ISPENDING = 1)
      AND (@SLABreached = 0 OR (w.DUEBYTIME IS NOT NULL AND (
            (w.STATUSID IN (3, 4) AND w.COMPLETEDTIME IS NOT NULL AND w.COMPLETEDTIME > w.DUEBYTIME)
            OR (s.ISPENDING = 1 AND w.DUEBYTIME < GETDATE() AND w.TaskSlaPausedSince IS NULL)
          )))
      AND (@Overdue = 0 OR (w.DUEBYTIME IS NOT NULL AND w.DUEBYTIME < GETDATE() AND s.ISPENDING = 1 AND w.TaskSlaPausedSince IS NULL))
      AND (@TicketScope = 'all' OR (@TicketScope = 'assigned' AND w.TECHNICIANID = @CurrentUserId) OR (@TicketScope = 'own' AND TRY_CONVERT(BIGINT, w.CREATEDBYID) = @CurrentUserId))
    ORDER BY
        CASE WHEN @SortBy = 'CreatedDate' AND @SortDirection = 'ASC' THEN w.CREATEDTIME END ASC,
        CASE WHEN @SortBy = 'CreatedDate' AND @SortDirection = 'DESC' THEN w.CREATEDTIME END DESC,
        CASE WHEN @SortBy = 'DueDate' AND @SortDirection = 'ASC' THEN w.DUEBYTIME END ASC,
        CASE WHEN @SortBy = 'DueDate' AND @SortDirection = 'DESC' THEN w.DUEBYTIME END DESC,
        CASE WHEN @SortBy = 'Priority' AND @SortDirection = 'ASC' THEN w.PRIORITYID END ASC,
        CASE WHEN @SortBy = 'Priority' AND @SortDirection = 'DESC' THEN w.PRIORITYID END DESC,
        CASE WHEN @SortBy = 'Title' AND @SortDirection = 'ASC' THEN LTRIM(w.TITLE) END ASC,
        CASE WHEN @SortBy = 'Title' AND @SortDirection = 'DESC' THEN LTRIM(w.TITLE) END DESC,
        CASE WHEN @SortBy = 'Status' AND @SortDirection = 'ASC' THEN s.STATUSNAME END ASC,
        CASE WHEN @SortBy = 'Status' AND @SortDirection = 'DESC' THEN s.STATUSNAME END DESC,
        CASE WHEN @SortBy = 'Technician' AND @SortDirection = 'ASC' THEN t.TECHNICIAN_NAME END ASC,
        CASE WHEN @SortBy = 'Technician' AND @SortDirection = 'DESC' THEN t.TECHNICIAN_NAME END DESC,
        w.CREATEDTIME DESC
    OFFSET @Offset ROWS FETCH NEXT @PageSize ROWS ONLY;
END
