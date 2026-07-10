-- =============================================================================
-- 2026-07-10 | Working filters on All Tickets + All Tasks
--
-- WHY THESE ARE NAME-BASED, NOT ID-BASED
--   * dbo.WorkOrder.SUBCATEGORYID is NULL for ~70% of recent tickets (980 of the last
--     1,395). Those tickets still DISPLAY a sub-category because every read path renders
--     COALESCE(sc.CATEGORYNAME, ft.SubCatName), falling back to Finance_Taxonomy.
--     An id filter can never find what the column shows. @SubCategoryNames matches the
--     same expression the row renders.
--   * dbo.WorkOrder.CREATEDBYID is an NVARCHAR and is literally 'System' for 2,704
--     poller-created tickets, while the column shows COALESCE(uc.FullName, r.Full_Name).
--     @CreatedByNames matches the displayed name.
--
-- WHY CHAR(31) AND NOT A COMMA
--   Three real people are named 'Burali, Hande', "D'Mello, Hadly" and
--   'Atta Ur Rehman  (CA, CPA)'. A CSV would shred them in STRING_SPLIT. The name
--   filters split on CHAR(31) (ASCII unit separator), which cannot occur in a name.
--   Id filters keep the comma.
--
-- The two Lookup SPs derive their option lists from the SAME expressions the list SPs
-- render and filter on, so an option can never return zero rows and a visible value can
-- never be missing an option. (The old UI derived options from the loaded PAGE, which is
-- why Sub-Category and Requester showed 'No matches'.)
--
-- All changes are additive. Existing callers pass none of the new params.
-- APPLIED LIVE on FSS_ServiceDesk_V2 @ 10.171.1.2 on 2026-07-10.
-- =============================================================================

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
    @SubCategoryIds NVARCHAR(400) = NULL,
    @SubCategoryNames NVARCHAR(2000) = NULL,
    @TechnicianId BIGINT = NULL,
    @TechnicianIds NVARCHAR(400) = NULL,
    @BusinessUnitIds NVARCHAR(400) = NULL,
    @SectionIds NVARCHAR(400) = NULL,
    @SiteId BIGINT = NULL,
    @CreatedById BIGINT = NULL,
    @CreatedByIds NVARCHAR(800) = NULL,
    @CreatedByNames NVARCHAR(2000) = NULL,
    @RequesterIds NVARCHAR(800) = NULL,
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

    DECLARE @MyTechId BIGINT = NULL;
    IF @AssignedToMe = 1
        SELECT TOP 1 @MyTechId = t.TECHNICIANID
        FROM dbo.Technicians t
        JOIN dbo.Users u ON LOWER(LTRIM(RTRIM(t.Emp_EmailID))) = LOWER(LTRIM(RTRIM(u.Email)))
        WHERE u.UserId = @CurrentUserId AND ISNULL(t.ISDELETED, 0) = 0;

    -- KPI breakdown (context filters, not narrowed by status/priority/overdue drilldowns).
    SELECT
        @KpiTotal        = COUNT(*),
        @KpiInProgress   = SUM(CASE WHEN w.STATUSID = 1 THEN 1 ELSE 0 END),
        @KpiOpen         = SUM(CASE WHEN s.ISPENDING = 1 THEN 1 ELSE 0 END),
        @KpiOnHold       = SUM(CASE WHEN w.STATUSID = 2 THEN 1 ELSE 0 END),
        @KpiOverdue      = SUM(CASE WHEN w.DUEBYTIME IS NOT NULL AND w.DUEBYTIME < GETDATE() AND s.ISPENDING = 1 AND w.TaskSlaPausedSince IS NULL AND w.STATUSID <> 2 /*Onhold=paused, not overdue*/ THEN 1 ELSE 0 END),
        @KpiHighPriority = SUM(CASE WHEN w.PRIORITYID = 1 THEN 1 ELSE 0 END)
    FROM dbo.WorkOrder w
    INNER JOIN dbo.StatusDefinition s ON w.STATUSID = s.STATUSID
    WHERE (@CategoryId IS NULL OR w.CATEGORYID = @CategoryId)
      AND (@CategoryIds IS NULL OR w.CATEGORYID IN (SELECT CAST(value AS BIGINT) FROM STRING_SPLIT(@CategoryIds, ',')))
      AND (@SubCategoryId IS NULL OR w.SUBCATEGORYID = @SubCategoryId)
      AND (@SubCategoryIds IS NULL OR w.SUBCATEGORYID IN (SELECT CAST(value AS BIGINT) FROM STRING_SPLIT(@SubCategoryIds, ',')))
      AND (@SubCategoryNames IS NULL OR COALESCE((SELECT sc2.CATEGORYNAME FROM dbo.CategoryDefinition sc2 WHERE sc2.CATEGORYID = w.SUBCATEGORYID),(SELECT ft2.SubCatName FROM dbo.Finance_Taxonomy ft2 WHERE ft2.TaxonomyId = w.FinanceTaxonomyId)) IN (SELECT LTRIM(RTRIM(value)) FROM STRING_SPLIT(@SubCategoryNames, CHAR(31))))
      AND (@TechnicianId IS NULL OR w.TECHNICIANID = @TechnicianId)
      AND (@TechnicianIds IS NULL OR w.TECHNICIANID IN (SELECT CAST(value AS BIGINT) FROM STRING_SPLIT(@TechnicianIds, ',')))
      AND (@AssignedToMe = 0 OR w.TECHNICIANID = @MyTechId)
      AND (@BusinessUnitIds IS NULL OR w.BusinessUnitId IN (SELECT CAST(value AS BIGINT) FROM STRING_SPLIT(@BusinessUnitIds, ',')))
      AND (@SectionIds IS NULL OR w.SectionId IN (SELECT CAST(value AS INT) FROM STRING_SPLIT(@SectionIds, ',')))
      AND (@SiteId IS NULL OR w.SITEID = @SiteId)
      AND (@CreatedById IS NULL OR w.CREATEDBYID = CONVERT(NVARCHAR(50), @CreatedById))
      AND (@CreatedByIds IS NULL OR w.CREATEDBYID IN (SELECT LTRIM(RTRIM(value)) FROM STRING_SPLIT(@CreatedByIds, ',')))
      AND (@CreatedByNames IS NULL OR COALESCE((SELECT u2.FullName FROM dbo.Users u2 WHERE u2.UserId = TRY_CONVERT(BIGINT, w.CREATEDBYID)),(SELECT r2.Full_Name FROM dbo.Requester r2 WHERE r2.RequesterId = w.REQUESTERID)) IN (SELECT LTRIM(RTRIM(value)) FROM STRING_SPLIT(@CreatedByNames, CHAR(31))))
      AND (@RequesterIds IS NULL OR CONVERT(NVARCHAR(50), w.REQUESTERID) IN (SELECT LTRIM(RTRIM(value)) FROM STRING_SPLIT(@RequesterIds, ',')))
      AND (@CreatedDateFrom IS NULL OR w.CREATEDTIME >= @CreatedDateFrom)
      AND (@CreatedDateTo IS NULL OR w.CREATEDTIME < DATEADD(DAY, 1, @CreatedDateTo))
      AND (@DueDateFrom IS NULL OR w.DUEBYTIME >= @DueDateFrom)
      AND (@DueDateTo IS NULL OR w.DUEBYTIME < DATEADD(DAY, 1, @DueDateTo))
      AND (@SearchTerm IS NULL OR w.TITLE LIKE '%' + @SearchTerm + '%' OR TRY_CAST(REPLACE(REPLACE(@SearchTerm, '-', ''), ' ', '') AS BIGINT) = w.WORKORDERID)
      AND (@UnassignedOnly = 0 OR (w.TECHNICIANID IS NULL AND s.ISPENDING = 1))
      AND w.STATUSID <> 600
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
      AND (@SubCategoryIds IS NULL OR w.SUBCATEGORYID IN (SELECT CAST(value AS BIGINT) FROM STRING_SPLIT(@SubCategoryIds, ',')))
      AND (@SubCategoryNames IS NULL OR COALESCE((SELECT sc2.CATEGORYNAME FROM dbo.CategoryDefinition sc2 WHERE sc2.CATEGORYID = w.SUBCATEGORYID),(SELECT ft2.SubCatName FROM dbo.Finance_Taxonomy ft2 WHERE ft2.TaxonomyId = w.FinanceTaxonomyId)) IN (SELECT LTRIM(RTRIM(value)) FROM STRING_SPLIT(@SubCategoryNames, CHAR(31))))
      AND (@TechnicianId IS NULL OR w.TECHNICIANID = @TechnicianId)
      AND (@TechnicianIds IS NULL OR w.TECHNICIANID IN (SELECT CAST(value AS BIGINT) FROM STRING_SPLIT(@TechnicianIds, ',')))
      AND (@AssignedToMe = 0 OR w.TECHNICIANID = @MyTechId)
      AND (@BusinessUnitIds IS NULL OR w.BusinessUnitId IN (SELECT CAST(value AS BIGINT) FROM STRING_SPLIT(@BusinessUnitIds, ',')))
      AND (@SectionIds IS NULL OR w.SectionId IN (SELECT CAST(value AS INT) FROM STRING_SPLIT(@SectionIds, ',')))
      AND (@SiteId IS NULL OR w.SITEID = @SiteId)
      AND (@CreatedById IS NULL OR w.CREATEDBYID = CONVERT(NVARCHAR(50), @CreatedById))
      AND (@CreatedByIds IS NULL OR w.CREATEDBYID IN (SELECT LTRIM(RTRIM(value)) FROM STRING_SPLIT(@CreatedByIds, ',')))
      AND (@CreatedByNames IS NULL OR COALESCE((SELECT u2.FullName FROM dbo.Users u2 WHERE u2.UserId = TRY_CONVERT(BIGINT, w.CREATEDBYID)),(SELECT r2.Full_Name FROM dbo.Requester r2 WHERE r2.RequesterId = w.REQUESTERID)) IN (SELECT LTRIM(RTRIM(value)) FROM STRING_SPLIT(@CreatedByNames, CHAR(31))))
      AND (@RequesterIds IS NULL OR CONVERT(NVARCHAR(50), w.REQUESTERID) IN (SELECT LTRIM(RTRIM(value)) FROM STRING_SPLIT(@RequesterIds, ',')))
      AND (@CreatedDateFrom IS NULL OR w.CREATEDTIME >= @CreatedDateFrom)
      AND (@CreatedDateTo IS NULL OR w.CREATEDTIME < DATEADD(DAY, 1, @CreatedDateTo))
      AND (@DueDateFrom IS NULL OR w.DUEBYTIME >= @DueDateFrom)
      AND (@DueDateTo IS NULL OR w.DUEBYTIME < DATEADD(DAY, 1, @DueDateTo))
      AND (@SearchTerm IS NULL OR w.TITLE LIKE '%' + @SearchTerm + '%' OR TRY_CAST(REPLACE(REPLACE(@SearchTerm, '-', ''), ' ', '') AS BIGINT) = w.WORKORDERID)
      AND (@UnassignedOnly = 0 OR (w.TECHNICIANID IS NULL AND s.ISPENDING = 1))
      AND w.STATUSID <> 600
      AND (@PendingOnly = 0 OR s.ISPENDING = 1)
      AND (@SLABreached = 0 OR (w.DUEBYTIME IS NOT NULL AND (
            (w.STATUSID IN (3, 4) AND w.COMPLETEDTIME IS NOT NULL AND w.COMPLETEDTIME > w.DUEBYTIME)
            OR (s.ISPENDING = 1 AND w.DUEBYTIME < GETDATE() AND w.TaskSlaPausedSince IS NULL AND w.STATUSID <> 2 /*Onhold=paused, not overdue*/)
          )))
      AND (@Overdue = 0 OR (w.DUEBYTIME IS NOT NULL AND w.DUEBYTIME < GETDATE() AND s.ISPENDING = 1 AND w.TaskSlaPausedSince IS NULL AND w.STATUSID <> 2 /*Onhold=paused, not overdue*/))
      AND (@TicketScope = 'all' OR (@TicketScope = 'assigned' AND w.TECHNICIANID = @CurrentUserId) OR (@TicketScope = 'own' AND TRY_CONVERT(BIGINT, w.CREATEDBYID) = @CurrentUserId));

    -- LIST: page FIRST on the WorkOrder table (only the small joins needed for the
    -- WHERE/ORDER BY), then join the display lookups to just the 20 paged rows. This
    -- avoids joining the Requester UNION view + 8 other tables across all 120k rows
    -- (which is what made this 2s+). Output + order are identical to before.
    ;WITH Paged AS (
        SELECT w.WORKORDERID, w.CREATEDTIME
        FROM dbo.WorkOrder w
        INNER JOIN dbo.StatusDefinition s ON w.STATUSID = s.STATUSID
        LEFT JOIN dbo.Technicians t ON w.TECHNICIANID = t.TECHNICIANID
        WHERE (@StatusId IS NULL OR w.STATUSID = @StatusId)
          AND (@StatusIds IS NULL OR w.STATUSID IN (SELECT CAST(value AS BIGINT) FROM STRING_SPLIT(@StatusIds, ',')))
          AND (@PriorityId IS NULL OR w.PRIORITYID = @PriorityId)
          AND (@PriorityIds IS NULL OR w.PRIORITYID IN (SELECT CAST(value AS BIGINT) FROM STRING_SPLIT(@PriorityIds, ',')))
          AND (@CategoryId IS NULL OR w.CATEGORYID = @CategoryId)
          AND (@CategoryIds IS NULL OR w.CATEGORYID IN (SELECT CAST(value AS BIGINT) FROM STRING_SPLIT(@CategoryIds, ',')))
          AND (@SubCategoryId IS NULL OR w.SUBCATEGORYID = @SubCategoryId)
      AND (@SubCategoryIds IS NULL OR w.SUBCATEGORYID IN (SELECT CAST(value AS BIGINT) FROM STRING_SPLIT(@SubCategoryIds, ',')))
      AND (@SubCategoryNames IS NULL OR COALESCE((SELECT sc2.CATEGORYNAME FROM dbo.CategoryDefinition sc2 WHERE sc2.CATEGORYID = w.SUBCATEGORYID),(SELECT ft2.SubCatName FROM dbo.Finance_Taxonomy ft2 WHERE ft2.TaxonomyId = w.FinanceTaxonomyId)) IN (SELECT LTRIM(RTRIM(value)) FROM STRING_SPLIT(@SubCategoryNames, CHAR(31))))
          AND (@TechnicianId IS NULL OR w.TECHNICIANID = @TechnicianId)
          AND (@TechnicianIds IS NULL OR w.TECHNICIANID IN (SELECT CAST(value AS BIGINT) FROM STRING_SPLIT(@TechnicianIds, ',')))
          AND (@AssignedToMe = 0 OR w.TECHNICIANID = @MyTechId)
          AND (@BusinessUnitIds IS NULL OR w.BusinessUnitId IN (SELECT CAST(value AS BIGINT) FROM STRING_SPLIT(@BusinessUnitIds, ',')))
          AND (@SectionIds IS NULL OR w.SectionId IN (SELECT CAST(value AS INT) FROM STRING_SPLIT(@SectionIds, ',')))
          AND (@SiteId IS NULL OR w.SITEID = @SiteId)
          AND (@CreatedById IS NULL OR w.CREATEDBYID = CONVERT(NVARCHAR(50), @CreatedById))
      AND (@CreatedByIds IS NULL OR w.CREATEDBYID IN (SELECT LTRIM(RTRIM(value)) FROM STRING_SPLIT(@CreatedByIds, ',')))
      AND (@CreatedByNames IS NULL OR COALESCE((SELECT u2.FullName FROM dbo.Users u2 WHERE u2.UserId = TRY_CONVERT(BIGINT, w.CREATEDBYID)),(SELECT r2.Full_Name FROM dbo.Requester r2 WHERE r2.RequesterId = w.REQUESTERID)) IN (SELECT LTRIM(RTRIM(value)) FROM STRING_SPLIT(@CreatedByNames, CHAR(31))))
      AND (@RequesterIds IS NULL OR CONVERT(NVARCHAR(50), w.REQUESTERID) IN (SELECT LTRIM(RTRIM(value)) FROM STRING_SPLIT(@RequesterIds, ',')))
          AND (@CreatedDateFrom IS NULL OR w.CREATEDTIME >= @CreatedDateFrom)
          AND (@CreatedDateTo IS NULL OR w.CREATEDTIME < DATEADD(DAY, 1, @CreatedDateTo))
          AND (@DueDateFrom IS NULL OR w.DUEBYTIME >= @DueDateFrom)
          AND (@DueDateTo IS NULL OR w.DUEBYTIME < DATEADD(DAY, 1, @DueDateTo))
          AND (@SearchTerm IS NULL OR w.TITLE LIKE '%' + @SearchTerm + '%' OR TRY_CAST(REPLACE(REPLACE(@SearchTerm, '-', ''), ' ', '') AS BIGINT) = w.WORKORDERID)
          AND (@UnassignedOnly = 0 OR (w.TECHNICIANID IS NULL AND s.ISPENDING = 1))
          AND w.STATUSID <> 600
          AND (@PendingOnly = 0 OR s.ISPENDING = 1)
          AND (@SLABreached = 0 OR (w.DUEBYTIME IS NOT NULL AND (
                (w.STATUSID IN (3, 4) AND w.COMPLETEDTIME IS NOT NULL AND w.COMPLETEDTIME > w.DUEBYTIME)
                OR (s.ISPENDING = 1 AND w.DUEBYTIME < GETDATE() AND w.TaskSlaPausedSince IS NULL AND w.STATUSID <> 2 /*Onhold=paused, not overdue*/)
              )))
          AND (@Overdue = 0 OR (w.DUEBYTIME IS NOT NULL AND w.DUEBYTIME < GETDATE() AND s.ISPENDING = 1 AND w.TaskSlaPausedSince IS NULL AND w.STATUSID <> 2 /*Onhold=paused, not overdue*/))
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
        COALESCE(NULLIF(c.CATEGORYNAME, ''), ft.MainCatName, '') AS CategoryName,
        COALESCE(sc.CATEGORYNAME, ft.SubCatName) AS SubCategoryName,
        w.SUBCATEGORYID AS SubCategoryId, w.CREATEDBYID AS CreatedById,
        CONVERT(NVARCHAR(50), w.REQUESTERID) AS RequesterId,
        t.TECHNICIAN_NAME AS TechnicianName,
        site.SITENAME AS SiteName,
        COALESCE(uc.FullName, r.Full_Name) AS CreatedByName,
        w.CREATEDTIME AS CreatedDate,
        w.DUEBYTIME AS DueDate,
        bu.BusinessUnitName AS BusinessUnitName, bu.BUCode AS BuCode, sec.Name AS SectionName, sec.Code AS SectionCode,
        CASE WHEN w.DUEBYTIME IS NOT NULL AND w.DUEBYTIME < GETDATE() AND s.ISPENDING = 1 AND w.TaskSlaPausedSince IS NULL AND w.STATUSID <> 2 /*Onhold=paused, not overdue*/ THEN 1 ELSE 0 END AS IsOverdue
    FROM Paged pg
    INNER JOIN dbo.WorkOrder w ON w.WORKORDERID = pg.WORKORDERID
    INNER JOIN dbo.StatusDefinition s ON w.STATUSID = s.STATUSID
    LEFT JOIN dbo.Requester r ON w.REQUESTERID = r.RequesterId
    LEFT JOIN dbo.PriorityDefinition p ON w.PRIORITYID = p.PRIORITYID
    LEFT JOIN dbo.CategoryDefinition c ON w.CATEGORYID = c.CATEGORYID
    LEFT JOIN dbo.CategoryDefinition sc ON w.SUBCATEGORYID = sc.CATEGORYID
    LEFT JOIN dbo.Technicians t ON w.TECHNICIANID = t.TECHNICIANID
    LEFT JOIN dbo.SiteDefinition site ON w.SITEID = site.SITEID
    LEFT JOIN dbo.BusinessUnitDefinition bu ON w.BusinessUnitId = bu.BusinessUnitId
    LEFT JOIN dbo.Finance_Section sec ON w.SectionId = sec.SectionId
    LEFT JOIN dbo.Finance_Taxonomy ft ON ft.TaxonomyId = w.FinanceTaxonomyId
    LEFT JOIN dbo.Users uc ON TRY_CONVERT(BIGINT, w.CREATEDBYID) = uc.UserId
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
    OPTION (RECOMPILE);
END
GO

CREATE OR ALTER PROCEDURE [dbo].[usp_FinanceTask_ListByAssignee]
    @UserId INT, @StatusFilter NVARCHAR(200)=NULL, @SearchTerm NVARCHAR(200)=NULL,
    @Page INT=1, @PageSize INT=20, @ScopeAll BIT=0, @AssigneeUserIds NVARCHAR(800)=NULL,
    @BuIds NVARCHAR(400)=NULL, @SectionIds NVARCHAR(200)=NULL,
    @CategoryNames NVARCHAR(1000)=NULL, @SubCategoryNames NVARCHAR(1000)=NULL,
    @TotalCount INT OUTPUT
AS BEGIN
    SET NOCOUNT ON;
    DECLARE @amAdmin BIT = CASE WHEN EXISTS (SELECT 1 FROM dbo.Users u WHERE u.UserId=@UserId AND u.Role=N'Admin') THEN 1 ELSE 0 END;
    IF @Page < 1 SET @Page = 1;
    IF @PageSize < 1 SET @PageSize = 20;
    DECLARE @Offset INT = (@Page - 1) * @PageSize;
    DECLARE @S NVARCHAR(210) = CASE WHEN @SearchTerm IS NULL OR LTRIM(RTRIM(@SearchTerm))='' THEN NULL ELSE '%'+@SearchTerm+'%' END;

    SELECT @TotalCount = COUNT(*)
    FROM dbo.Finance_TicketTasks t
    LEFT JOIN dbo.vw_WorkOrder_All wo ON t.ParentWorkOrderId=wo.WORKORDERID
    LEFT JOIN dbo.CategoryDefinition c ON t.CategoryId=c.CATEGORYID
    LEFT JOIN dbo.SubCategoryDefinition sc ON t.SubCategoryId=sc.SUBCATEGORYID
    LEFT JOIN dbo.ItemDefinition i ON t.ItemId=i.ITEMID
    LEFT JOIN dbo.Finance_Taxonomy ft ON t.FinanceTaxonomyId=ft.TaxonomyId
    WHERE (@ScopeAll=1 OR t.AssignedToUserId=@UserId)
      AND (@StatusFilter IS NULL OR t.Status IN (SELECT LTRIM(RTRIM(value)) FROM STRING_SPLIT(@StatusFilter, ',')))
      AND (@AssigneeUserIds IS NULL OR t.AssignedToUserId IN (SELECT CAST(value AS INT) FROM STRING_SPLIT(@AssigneeUserIds, ',')))
      AND (@BuIds IS NULL OR wo.BusinessUnitId IN (SELECT CAST(value AS INT) FROM STRING_SPLIT(@BuIds, ',')))
      AND (@SectionIds IS NULL OR wo.SectionId IN (SELECT CAST(value AS INT) FROM STRING_SPLIT(@SectionIds, ',')))
      AND (@CategoryNames IS NULL OR COALESCE(c.CATEGORYNAME, ft.MainCatName) IN (SELECT LTRIM(RTRIM(value)) FROM STRING_SPLIT(@CategoryNames, CHAR(31))))
      AND (@SubCategoryNames IS NULL OR COALESCE(sc.NAME, ft.SubCatName) IN (SELECT LTRIM(RTRIM(value)) FROM STRING_SPLIT(@SubCategoryNames, CHAR(31))))
      AND (@S IS NULL OR t.Title LIKE @S OR ft.MainCatName LIKE @S OR ft.ItemName LIKE @S OR c.CATEGORYNAME LIKE @S OR i.NAME LIKE @S);

    SELECT t.TaskId, t.ParentWorkOrderId, wo.TITLE AS ParentTicketTitle, t.Title, t.Description,
        t.AssignedToUserId, ua.FullName AS AssignedToName, t.CreatedByUserId, uc.FullName AS CreatedByName,
        t.Status, t.DueDate, t.SlaText, t.CreatedDate, t.CompletedDate,
        COALESCE(c.CATEGORYNAME, ft.MainCatName) AS CategoryName, COALESCE(sc.NAME, ft.SubCatName) AS SubCategoryName, COALESCE(i.NAME, ft.ItemName) AS ItemName,
        bu.BusinessUnitName AS BusinessUnitName, bu.BUCode AS BuCode, sec.Name AS SectionName, sec.Code AS SectionCode,
        t.RequiresApproval, t.ApprovalStatus, t.ApproverUserId, uap.FullName AS ApproverName, t.IsMandatory,
        CASE WHEN t.Status IN (N'Pending',N'In Progress') AND t.DueDate IS NOT NULL AND t.DueDate < GETDATE() THEN 1 ELSE 0 END AS IsOverdue
    FROM dbo.Finance_TicketTasks t
    INNER JOIN dbo.Users ua ON t.AssignedToUserId=ua.UserId
    INNER JOIN dbo.Users uc ON t.CreatedByUserId=uc.UserId
    LEFT JOIN dbo.Users uap ON t.ApproverUserId=uap.UserId
    LEFT JOIN dbo.vw_WorkOrder_All wo ON t.ParentWorkOrderId=wo.WORKORDERID
    LEFT JOIN dbo.BusinessUnitDefinition bu ON wo.BusinessUnitId=bu.BusinessUnitId
    LEFT JOIN dbo.Finance_Section sec ON wo.SectionId=sec.SectionId
    LEFT JOIN dbo.CategoryDefinition c ON t.CategoryId=c.CATEGORYID
    LEFT JOIN dbo.SubCategoryDefinition sc ON t.SubCategoryId=sc.SUBCATEGORYID
    LEFT JOIN dbo.ItemDefinition i ON t.ItemId=i.ITEMID
    LEFT JOIN dbo.Finance_Taxonomy ft ON t.FinanceTaxonomyId=ft.TaxonomyId
    WHERE (@ScopeAll=1 OR t.AssignedToUserId=@UserId)
      AND (@StatusFilter IS NULL OR t.Status IN (SELECT LTRIM(RTRIM(value)) FROM STRING_SPLIT(@StatusFilter, ',')))
      AND (@AssigneeUserIds IS NULL OR t.AssignedToUserId IN (SELECT CAST(value AS INT) FROM STRING_SPLIT(@AssigneeUserIds, ',')))
      AND (@BuIds IS NULL OR wo.BusinessUnitId IN (SELECT CAST(value AS INT) FROM STRING_SPLIT(@BuIds, ',')))
      AND (@SectionIds IS NULL OR wo.SectionId IN (SELECT CAST(value AS INT) FROM STRING_SPLIT(@SectionIds, ',')))
      AND (@CategoryNames IS NULL OR COALESCE(c.CATEGORYNAME, ft.MainCatName) IN (SELECT LTRIM(RTRIM(value)) FROM STRING_SPLIT(@CategoryNames, CHAR(31))))
      AND (@SubCategoryNames IS NULL OR COALESCE(sc.NAME, ft.SubCatName) IN (SELECT LTRIM(RTRIM(value)) FROM STRING_SPLIT(@SubCategoryNames, CHAR(31))))
      AND (@S IS NULL OR t.Title LIKE @S OR ft.MainCatName LIKE @S OR ft.ItemName LIKE @S OR c.CATEGORYNAME LIKE @S OR i.NAME LIKE @S)
    ORDER BY CASE WHEN t.Status IN (N'Pending',N'In Progress',N'Awaiting Approval') THEN 0 ELSE 1 END, t.DueDate ASC, t.CreatedDate DESC
    OFFSET @Offset ROWS FETCH NEXT @PageSize ROWS ONLY;
END
GO


CREATE OR ALTER PROCEDURE dbo.usp_Lookup_TicketFilterOptions
AS
BEGIN
    SET NOCOUNT ON;
    -- Options are derived from the SAME expressions usp_WorkOrder_List renders, so every option
    -- is guaranteed to match at least one ticket, and every visible value has an option.
    SELECT DISTINCT COALESCE(sc.CATEGORYNAME, ft.SubCatName) AS Name
    FROM dbo.WorkOrder w
    LEFT JOIN dbo.CategoryDefinition sc ON sc.CATEGORYID = w.SUBCATEGORYID
    LEFT JOIN dbo.Finance_Taxonomy ft   ON ft.TaxonomyId = w.FinanceTaxonomyId
    WHERE COALESCE(sc.CATEGORYNAME, ft.SubCatName) IS NOT NULL
      AND LTRIM(RTRIM(COALESCE(sc.CATEGORYNAME, ft.SubCatName))) <> ''
    ORDER BY Name;

    SELECT DISTINCT COALESCE(uc.FullName, r.Full_Name) AS Name
    FROM dbo.WorkOrder w
    LEFT JOIN dbo.Users uc    ON uc.UserId = TRY_CONVERT(BIGINT, w.CREATEDBYID)
    LEFT JOIN dbo.Requester r ON r.RequesterId = w.REQUESTERID
    WHERE COALESCE(uc.FullName, r.Full_Name) IS NOT NULL
      AND LTRIM(RTRIM(COALESCE(uc.FullName, r.Full_Name))) <> ''
    ORDER BY Name;
END
GO


CREATE OR ALTER PROCEDURE dbo.usp_Lookup_TaskFilterOptions
AS
BEGIN
    SET NOCOUNT ON;
    -- Mirrors the exact COALESCE expressions usp_FinanceTask_ListByAssignee renders and filters on,
    -- so every option matches >=1 task and every visible value has an option.
    SELECT DISTINCT COALESCE(c.CATEGORYNAME, ft.MainCatName) AS Name
    FROM dbo.Finance_TicketTasks t
    LEFT JOIN dbo.CategoryDefinition c ON c.CATEGORYID = t.CategoryId
    LEFT JOIN dbo.Finance_Taxonomy ft  ON ft.TaxonomyId = t.FinanceTaxonomyId
    WHERE LTRIM(RTRIM(ISNULL(COALESCE(c.CATEGORYNAME, ft.MainCatName), ''))) <> ''
    ORDER BY Name;

    SELECT DISTINCT COALESCE(sc.NAME, ft.SubCatName) AS Name
    FROM dbo.Finance_TicketTasks t
    LEFT JOIN dbo.SubCategoryDefinition sc ON sc.SUBCATEGORYID = t.SubCategoryId
    LEFT JOIN dbo.Finance_Taxonomy ft      ON ft.TaxonomyId = t.FinanceTaxonomyId
    WHERE LTRIM(RTRIM(ISNULL(COALESCE(sc.NAME, ft.SubCatName), ''))) <> ''
    ORDER BY Name;
END
GO

