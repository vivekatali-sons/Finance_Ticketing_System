-- 2026-06-27-archive-sp-repoints.sql
-- The 13 read SPs repointed from dbo.WorkOrder to dbo.vw_WorkOrder_All so archived
-- (closed) tickets remain openable/reportable. Run AFTER the archive view exists.
-- (Captured live from FSS_ServiceDesk_V2; already applied there.)
GO
CREATE     PROCEDURE [dbo].[Sp_get_attchment_list] (@Woid as bigint, @Con_Id as bigint = 0)    
as      
begin     
 if(@Con_Id <> 0)    
  begin    
   
   Select replace(Original_Path,convert(varchar(1000),@Woid)+'_','') as ATTACHMENTNAME,isnull(Attachment_Path,'') as ATTACHMENTPATH, '' ATTACHMENTSIZE    
   from WO_Conversation_Attachment c    
   where isnull(Attachment_Path,'')<>'' and c.Conversation_Id = @Con_Id     

  end    
 else    
  begin  
  
   Select EA.ATTACHMENTNAME,EA.ATTACHMENTPATH,Convert(varchar(1000),(isnull(EA.ATTACHMENTSIZE,0)/1024)) + ' KB' AS ATTACHMENTSIZE     
   from dbo.vw_WorkOrder_All W inner join EWS_received_emails E on (W.Email_requestid=SLNO)    
   Inner join SDeskAttachment EA on (EA.Email_id=E.SLNO)    
   where isnull(isInline,0)=0 and W.WORKORDERID=@Woid     
   
   Union all     
   Select replace(Original_Name,convert(varchar(1000),@Woid)+'_',''),'~/req_attachments/' + isnull(Attachment_Path,'') ,'' ATTACHMENTSIZE     
   from WO_Attachments     
   where isnull(Attachment_Path,'')<>'' and WOID=@Woid

   Union all
   Select replace(Original_Name,convert(varchar(1000),@Woid)+'_',''), isnull(Attachment_Path,''), '' ATTACHMENTSIZE
   from Legacy_WO_Attachments
   where isnull(Attachment_Path,'')<>'' and WOID=@Woid    
  
  end    
     
    
End
GO

CREATE     PROCEDURE [dbo].[usp_ContractTracking_List]
    @TechnicianId BIGINT = NULL,
    @ContractStatus NVARCHAR(50) = NULL,
    @SearchTerm NVARCHAR(200) = NULL,
    @CreatedDateFrom DATETIME = NULL,
    @CreatedDateTo DATETIME = NULL,
    @Page INT = 1,
    @PageSize INT = 50,
    @TotalCount INT = NULL OUTPUT,
    @InProgressCount INT = NULL OUTPUT,
    @OnHoldCount INT = NULL OUTPUT,
    @ResolvedCount INT = NULL OUTPUT,
    @OverdueCount INT = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Offset INT = (@Page - 1) * @PageSize;

    -- One pass for the paginated total + the KPI breakdown (same filter set).
    SELECT @TotalCount = COUNT(*),
        @InProgressCount = SUM(CASE WHEN s.STATUSNAME = 'In Progress' THEN 1 ELSE 0 END),
        @OnHoldCount     = SUM(CASE WHEN s.STATUSNAME IN ('On Hold','Onhold') THEN 1 ELSE 0 END),
        @ResolvedCount   = SUM(CASE WHEN s.STATUSNAME IN ('Resolved','Completed') THEN 1 ELSE 0 END),
        @OverdueCount    = SUM(CASE WHEN w.DUEBYTIME IS NOT NULL AND w.DUEBYTIME < GETDATE() AND s.ISPENDING = 1 THEN 1 ELSE 0 END)
    FROM dbo.vw_WorkOrder_All w
    INNER JOIN dbo.StatusDefinition s ON w.STATUSID = s.STATUSID
    WHERE (@TechnicianId IS NULL OR w.TECHNICIANID = @TechnicianId)
      AND (@ContractStatus IS NULL OR s.STATUSNAME = @ContractStatus)
      AND (@SearchTerm IS NULL OR w.TITLE LIKE '%' + @SearchTerm + '%' OR TRY_CAST(@SearchTerm AS BIGINT) = w.WORKORDERID)
      AND (@CreatedDateFrom IS NULL OR w.CREATEDTIME >= @CreatedDateFrom)
      AND (@CreatedDateTo IS NULL OR w.CREATEDTIME < DATEADD(DAY,1,@CreatedDateTo));

    SELECT
        w.WORKORDERID AS WorkOrderId,
        w.TITLE AS Title,
        ISNULL(r.Full_Name, '') AS RequesterName,
        w.CREATEDTIME AS CreatedDate,
        w.DUEBYTIME AS DueDate,
        s.STATUSNAME AS TicketStatus,
        ISNULL(p.PRIORITYNAME, '') AS Priority,
        ISNULL(c.CATEGORYNAME, '') AS Category,
        ISNULL(t.TECHNICIAN_NAME, '') AS TechnicianName,
        w.TECHNICIANID AS TechnicianId,
        (SELECT MIN(Created_On) FROM dbo.WO_Conversation WHERE WOID = w.WORKORDERID) AS FirstActionDate,
        CASE
            WHEN (SELECT MIN(Created_On) FROM dbo.WO_Conversation WHERE WOID = w.WORKORDERID) IS NOT NULL
            THEN CAST(DATEDIFF(HOUR, w.CREATEDTIME, (SELECT MIN(Created_On) FROM dbo.WO_Conversation WHERE WOID = w.WORKORDERID)) AS FLOAT) / 24.0
            ELSE NULL
        END AS ResponseTimeDays,
        (SELECT MAX(Created_On) FROM dbo.WO_Conversation WHERE WOID = w.WORKORDERID) AS LastActionDate,
        w.COMPLETEDTIME AS DateClosed,
        CASE
            WHEN w.COMPLETEDTIME IS NOT NULL
            THEN CAST(DATEDIFF(HOUR, w.CREATEDTIME, w.COMPLETEDTIME) AS FLOAT) / 24.0
            ELSE NULL
        END AS ResolutionTimeDays,
        w.RESOLUTION AS InternalNotes,
        CAST(NULL AS NVARCHAR(MAX)) AS ReviewComments,
        CASE WHEN w.DUEBYTIME IS NOT NULL AND w.DUEBYTIME < GETDATE() AND s.ISPENDING = 1 THEN 1 ELSE 0 END AS IsOverdue
    FROM dbo.vw_WorkOrder_All w
    INNER JOIN dbo.StatusDefinition s ON w.STATUSID = s.STATUSID
    LEFT JOIN dbo.Requester r ON w.REQUESTERID = r.RequesterId
    LEFT JOIN dbo.PriorityDefinition p ON w.PRIORITYID = p.PRIORITYID
    LEFT JOIN dbo.CategoryDefinition c ON w.CATEGORYID = c.CATEGORYID
    LEFT JOIN dbo.Technicians t ON w.TECHNICIANID = t.TECHNICIANID
    WHERE (@TechnicianId IS NULL OR w.TECHNICIANID = @TechnicianId)
      AND (@ContractStatus IS NULL OR s.STATUSNAME = @ContractStatus)
      AND (@SearchTerm IS NULL OR w.TITLE LIKE '%' + @SearchTerm + '%' OR TRY_CAST(@SearchTerm AS BIGINT) = w.WORKORDERID)
      AND (@CreatedDateFrom IS NULL OR w.CREATEDTIME >= @CreatedDateFrom)
      AND (@CreatedDateTo IS NULL OR w.CREATEDTIME < DATEADD(DAY,1,@CreatedDateTo))
    ORDER BY w.CREATEDTIME DESC
    OFFSET @Offset ROWS FETCH NEXT @PageSize ROWS ONLY;
END
GO
-- Dashboard 'SLA Breach Rate' now grouped by Finance section (AP/AR/BRS/FA)
-- instead of legacy category. Requires WorkOrder.SectionId backfill.
CREATE     PROCEDURE [dbo].[usp_Dashboard_Summary]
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
        FROM dbo.vw_WorkOrder_All w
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
        SUM(CASE WHEN w.DUEBYTIME IS NOT NULL AND w.DUEBYTIME < GETDATE() AND s.ISPENDING = 1 AND w.TaskSlaPausedSince IS NULL THEN 1 ELSE 0 END) AS OverdueTickets,
        SUM(CASE WHEN w.DUEBYTIME IS NOT NULL AND w.DUEBYTIME >= GETDATE() AND s.ISPENDING = 1 THEN 1 ELSE 0 END) AS WithinSLATickets,
        SUM(CASE WHEN w.PRIORITYID = 1 THEN 1 ELSE 0 END) AS HighPriorityTickets,
        SUM(CASE WHEN w.STATUSID IN (3, 4) AND w.DUEBYTIME IS NOT NULL AND w.COMPLETEDTIME IS NOT NULL AND w.COMPLETEDTIME <= w.DUEBYTIME THEN 1 ELSE 0 END) AS CompliantClosedTickets,
        SUM(CASE WHEN w.STATUSID IN (3, 4) AND w.DUEBYTIME IS NOT NULL AND w.COMPLETEDTIME IS NOT NULL AND w.COMPLETEDTIME >  w.DUEBYTIME THEN 1 ELSE 0 END) AS BreachedClosedTickets,
        SUM(CASE WHEN CAST(w.CREATEDTIME AS DATE) = CAST(GETDATE() AS DATE) THEN 1 ELSE 0 END) AS CreatedToday,
        SUM(CASE WHEN w.STATUSID = 3 AND CAST(w.COMPLETEDTIME AS DATE) = CAST(GETDATE() AS DATE) THEN 1 ELSE 0 END) AS ClosedToday,
        ISNULL(AVG(CASE WHEN w.STATUSID IN (3, 4) AND COALESCE(w.COMPLETEDTIME, w.RESOLVEDTIME) IS NOT NULL THEN DATEDIFF(HOUR, w.CREATEDTIME, COALESCE(w.COMPLETEDTIME, w.RESOLVEDTIME)) ELSE NULL END), 0) AS AvgResolutionHours,
        CASE
            WHEN COUNT(*) = 0 THEN 0
            ELSE CAST(ROUND(100.0 * SUM(CASE WHEN w.DUEBYTIME IS NOT NULL AND w.DUEBYTIME < GETDATE() AND s.ISPENDING = 1 AND w.TaskSlaPausedSince IS NULL THEN 1 ELSE 0 END) / COUNT(*), 0) AS INT)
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
    FROM dbo.vw_WorkOrder_All w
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
    FROM dbo.vw_WorkOrder_All w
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
            SUM(CASE WHEN w.DUEBYTIME IS NOT NULL AND w.DUEBYTIME < GETDATE() AND s.ISPENDING = 1 AND w.TaskSlaPausedSince IS NULL THEN 1 ELSE 0 END) AS OverdueTickets,
            SUM(CASE WHEN w.STATUSID = 3 THEN 1 ELSE 0 END) AS ClosedTickets,
            ISNULL(AVG(CASE WHEN w.STATUSID IN (3, 4) AND COALESCE(w.COMPLETEDTIME, w.RESOLVEDTIME) IS NOT NULL THEN DATEDIFF(HOUR, w.CREATEDTIME, COALESCE(w.COMPLETEDTIME, w.RESOLVEDTIME)) ELSE NULL END), 0) AS AvgResolutionHours,
            ISNULL(AVG(CASE WHEN sla.SLAID IS NOT NULL THEN (ISNULL(sla.DUEBYDAYS, 0) * 9) + ISNULL(sla.DUEBYHOURS, 0) ELSE NULL END), 0) AS AvgTargetHours,
            ISNULL(AVG(CASE WHEN w.STATUSID IN (3, 4) AND COALESCE(w.COMPLETEDTIME, w.RESOLVEDTIME) IS NOT NULL THEN DATEDIFF(HOUR, w.CREATEDTIME, COALESCE(w.COMPLETEDTIME, w.RESOLVEDTIME)) ELSE NULL END), 0) AS AvgActualHours,
            CASE WHEN COUNT(*) = 0 THEN 0
                 ELSE CAST(ROUND(100.0 * SUM(CASE WHEN w.DUEBYTIME IS NOT NULL AND w.DUEBYTIME < GETDATE() AND s.ISPENDING = 1 AND w.TaskSlaPausedSince IS NULL THEN 1 ELSE 0 END) / COUNT(*), 0) AS INT) END AS SlaBreachPercent,
            ISNULL((SELECT COUNT(*) FROM dbo.Finance_TicketTasks tt JOIN dbo.Users u ON u.UserId=tt.AssignedToUserId WHERE LOWER(u.Email)=LOWER(t.Emp_EmailID) AND tt.Status NOT IN (N'Completed',N'Cancelled')),0) AS OpenTasks,
            ISNULL((SELECT COUNT(*) FROM dbo.Finance_TicketTasks tt JOIN dbo.Users u ON u.UserId=tt.AssignedToUserId WHERE LOWER(u.Email)=LOWER(t.Emp_EmailID) AND tt.Status NOT IN (N'Completed',N'Cancelled') AND tt.DueDate IS NOT NULL AND tt.DueDate<GETDATE()),0) AS OverdueTasks,
            ISNULL((SELECT COUNT(*) FROM dbo.Finance_TicketTasks tt JOIN dbo.Users u ON u.UserId=tt.AssignedToUserId WHERE LOWER(u.Email)=LOWER(t.Emp_EmailID)),0) AS TotalTasks
        FROM dbo.vw_WorkOrder_All w
        INNER JOIN dbo.Technicians       t ON w.TECHNICIANID = t.TECHNICIANID
        INNER JOIN dbo.StatusDefinition  s ON w.STATUSID     = s.STATUSID
        LEFT  JOIN dbo.SLADefinition   sla ON w.SLAID        = sla.SLAID
        WHERE ISNULL(t.ISDELETED, 0) = 0
          AND YEAR(w.CREATEDTIME) = @Year
          AND (@TicketScope = 'all'
               OR (@TicketScope = 'assigned' AND w.TECHNICIANID = @CurrentUserId)
               OR (@TicketScope = 'own'      AND w.CREATEDBYID  = @CurrentUserId))
        GROUP BY t.TECHNICIANID, t.TECHNICIAN_NAME, t.Emp_EmailID
        ORDER BY OpenTickets DESC;
    END

    SELECT FORMAT(w.CREATEDTIME, 'yyyy-MM') AS Month, COUNT(*) AS Created,
        SUM(CASE WHEN w.STATUSID = 3 THEN 1 ELSE 0 END) AS Closed
    FROM dbo.vw_WorkOrder_All w
    WHERE YEAR(w.CREATEDTIME) = @Year
      AND (@TechnicianId IS NULL OR w.TECHNICIANID = @TechnicianId)
      AND (@TicketScope = 'all'
           OR (@TicketScope = 'assigned' AND w.TECHNICIANID = @CurrentUserId)
           OR (@TicketScope = 'own'      AND w.CREATEDBYID  = @CurrentUserId))
    GROUP BY FORMAT(w.CREATEDTIME, 'yyyy-MM')
    ORDER BY Month;

    SELECT TOP 10
        fs.Code + N' - ' + fs.Name AS CategoryName,
        fs.SectionId   AS CategoryId,
        COUNT(w.WORKORDERID)       AS TotalTickets,
        SUM(CASE WHEN w.DUEBYTIME IS NOT NULL AND ((w.STATUSID IN (3, 4) AND w.COMPLETEDTIME IS NOT NULL AND w.COMPLETEDTIME <= w.DUEBYTIME) OR (s.ISPENDING = 1 AND w.DUEBYTIME >= GETDATE())) THEN 1 ELSE 0 END) AS CompliantTickets,
        SUM(CASE WHEN w.DUEBYTIME IS NOT NULL AND ((w.STATUSID IN (3, 4) AND w.COMPLETEDTIME IS NOT NULL AND w.COMPLETEDTIME >  w.DUEBYTIME) OR (s.ISPENDING = 1 AND w.DUEBYTIME <  GETDATE() AND w.TaskSlaPausedSince IS NULL)) THEN 1 ELSE 0 END) AS BreachedTickets,
        CASE WHEN COUNT(w.WORKORDERID) = 0 THEN 0
             ELSE CAST(ROUND(100.0 * SUM(CASE WHEN w.DUEBYTIME IS NOT NULL AND ((w.STATUSID IN (3, 4) AND w.COMPLETEDTIME IS NOT NULL AND w.COMPLETEDTIME > w.DUEBYTIME) OR (s.ISPENDING = 1 AND w.DUEBYTIME < GETDATE())) THEN 1 ELSE 0 END) / COUNT(w.WORKORDERID), 0) AS INT) END AS SlaPercent
    FROM dbo.Finance_Section fs
    LEFT JOIN dbo.vw_WorkOrder_All w ON w.SectionId = fs.SectionId AND YEAR(w.CREATEDTIME) = @Year
    LEFT JOIN dbo.StatusDefinition s ON w.STATUSID = s.STATUSID
    WHERE (1 = 1)
      AND (@TechnicianId IS NULL OR w.TECHNICIANID = @TechnicianId)
      AND (@TicketScope = 'all'
           OR (@TicketScope = 'assigned' AND w.TECHNICIANID = @CurrentUserId)
           OR (@TicketScope = 'own'      AND w.CREATEDBYID  = @CurrentUserId))
    GROUP BY fs.SectionId, fs.Code, fs.Name
    ORDER BY TotalTickets DESC;
END
GO
-- ============================================================================
-- Approval history — one row per APPROVAL DECISION (Approved / Rejected) across
-- all tickets, newest first. Modelled on usp_FinanceTask_Report but filtered to
-- decided tasks and ordered by ApprovalDate; surfaces approver, decision, remarks
-- and decision date. Returns the FinanceTask wire shape (+ ApprovalDate) so the
-- frontend reuses its task type. Idempotent.
-- ============================================================================
CREATE     PROCEDURE dbo.usp_FinanceApproval_History
    @ApproverUserId  INT            = NULL,   -- filter by who decided
    @DecisionFilter  NVARCHAR(30)   = NULL,   -- 'Approved' | 'Rejected' | NULL (both)
    @SearchTerm      NVARCHAR(200)  = NULL,   -- task title / ticket id / category / item
    @CreatedDateFrom DATETIME       = NULL,   -- on ApprovalDate
    @CreatedDateTo   DATETIME       = NULL,
    @Page            INT            = 1,
    @PageSize        INT            = 50,
    @TotalCount      INT            OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    IF @Page < 1 SET @Page = 1;
    IF @PageSize < 1 SET @PageSize = 50;
    DECLARE @Offset INT = (@Page - 1) * @PageSize;
    DECLARE @S NVARCHAR(210) = CASE WHEN @SearchTerm IS NULL OR LTRIM(RTRIM(@SearchTerm))='' THEN NULL ELSE '%'+@SearchTerm+'%' END;
    DECLARE @SearchId BIGINT = TRY_CONVERT(BIGINT, @SearchTerm);

    SELECT @TotalCount = COUNT(*)
    FROM dbo.Finance_TicketTasks t
    LEFT JOIN dbo.Finance_Taxonomy ft ON t.FinanceTaxonomyId=ft.TaxonomyId
    WHERE t.ApprovalStatus IN (N'Approved', N'Rejected')
      AND (@ApproverUserId IS NULL OR t.ApprovedByUserId = @ApproverUserId)
      AND (@DecisionFilter IS NULL OR t.ApprovalStatus = @DecisionFilter)
      AND (@CreatedDateFrom IS NULL OR t.ApprovalDate >= @CreatedDateFrom)
      AND (@CreatedDateTo   IS NULL OR t.ApprovalDate <  DATEADD(DAY,1,@CreatedDateTo))
      AND (@S IS NULL OR t.Title LIKE @S OR ft.MainCatName LIKE @S OR ft.ItemName LIKE @S
           OR t.TaskId = @SearchId OR t.ParentWorkOrderId = @SearchId);

    SELECT t.TaskId, t.ParentWorkOrderId, wo.TITLE AS ParentTicketTitle, t.Title, t.Description,
        t.AssignedToUserId, ua.FullName AS AssignedToName, t.CreatedByUserId, uc.FullName AS CreatedByName,
        t.Status, t.DueDate, t.SlaText, t.CreatedDate, t.CompletedDate,
        COALESCE(c.CATEGORYNAME, ft.MainCatName) AS CategoryName, COALESCE(sc.NAME, ft.SubCatName) AS SubCategoryName, COALESCE(i.NAME, ft.ItemName) AS ItemName,
        bu.BusinessUnitName AS BusinessUnitName, bu.BUCode AS BuCode, sec.Name AS SectionName, sec.Code AS SectionCode,
        t.RequiresApproval, t.ApprovalStatus, t.ApprovedByUserId AS ApproverUserId, uap.FullName AS ApproverName,
        t.ApprovalRemarks, t.ApprovalDate, t.CompletionRemarks, t.IsMandatory,
        0 AS IsOverdue
    FROM dbo.Finance_TicketTasks t
    INNER JOIN dbo.Users ua ON t.AssignedToUserId=ua.UserId
    INNER JOIN dbo.Users uc ON t.CreatedByUserId=uc.UserId
    LEFT JOIN dbo.Users uap ON t.ApprovedByUserId=uap.UserId
    LEFT JOIN dbo.vw_WorkOrder_All wo ON t.ParentWorkOrderId=wo.WORKORDERID
    LEFT JOIN dbo.BusinessUnitDefinition bu ON wo.BusinessUnitId=bu.BusinessUnitId
    LEFT JOIN dbo.Finance_Section sec ON wo.SectionId=sec.SectionId
    LEFT JOIN dbo.CategoryDefinition c ON t.CategoryId=c.CATEGORYID
    LEFT JOIN dbo.SubCategoryDefinition sc ON t.SubCategoryId=sc.SUBCATEGORYID
    LEFT JOIN dbo.ItemDefinition i ON t.ItemId=i.ITEMID
    LEFT JOIN dbo.Finance_Taxonomy ft ON t.FinanceTaxonomyId=ft.TaxonomyId
    WHERE t.ApprovalStatus IN (N'Approved', N'Rejected')
      AND (@ApproverUserId IS NULL OR t.ApprovedByUserId = @ApproverUserId)
      AND (@DecisionFilter IS NULL OR t.ApprovalStatus = @DecisionFilter)
      AND (@CreatedDateFrom IS NULL OR t.ApprovalDate >= @CreatedDateFrom)
      AND (@CreatedDateTo   IS NULL OR t.ApprovalDate <  DATEADD(DAY,1,@CreatedDateTo))
      AND (@S IS NULL OR t.Title LIKE @S OR ft.MainCatName LIKE @S OR ft.ItemName LIKE @S
           OR t.TaskId = @SearchId OR t.ParentWorkOrderId = @SearchId)
    ORDER BY t.ApprovalDate DESC, t.TaskId DESC
    OFFSET @Offset ROWS FETCH NEXT @PageSize ROWS ONLY;
END
GO
-- ============================================================================
-- Tasks report — one row per task across ALL tickets, so reports can show
-- task ids + who solved which task + approval state. Generalises
-- usp_FinanceTask_ListByAssignee: assignee becomes an OPTIONAL filter and a
-- created-date range is added. Returns the same FinanceTask wire shape (column
-- aliases match the entity) so the frontend reuses its task type.
-- Idempotent (CREATE OR ALTER).
-- ============================================================================
CREATE     PROCEDURE dbo.usp_FinanceTask_Report
    @AssigneeUserId  INT            = NULL,   -- filter by who the task is assigned to (the solver)
    @StatusFilter    NVARCHAR(30)   = NULL,
    @SearchTerm      NVARCHAR(200)  = NULL,   -- matches task title / ticket id / category / item
    @CreatedDateFrom DATETIME       = NULL,
    @CreatedDateTo   DATETIME       = NULL,
    @Page            INT            = 1,
    @PageSize        INT            = 50,
    @TotalCount      INT            OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    IF @Page < 1 SET @Page = 1;
    IF @PageSize < 1 SET @PageSize = 50;
    DECLARE @Offset INT = (@Page - 1) * @PageSize;
    DECLARE @S NVARCHAR(210) = CASE WHEN @SearchTerm IS NULL OR LTRIM(RTRIM(@SearchTerm))='' THEN NULL ELSE '%'+@SearchTerm+'%' END;
    DECLARE @SearchId BIGINT = TRY_CONVERT(BIGINT, @SearchTerm);

    SELECT @TotalCount = COUNT(*)
    FROM dbo.Finance_TicketTasks t
    LEFT JOIN dbo.CategoryDefinition c ON t.CategoryId=c.CATEGORYID
    LEFT JOIN dbo.ItemDefinition i ON t.ItemId=i.ITEMID
    LEFT JOIN dbo.Finance_Taxonomy ft ON t.FinanceTaxonomyId=ft.TaxonomyId
    WHERE (@AssigneeUserId IS NULL OR t.AssignedToUserId = @AssigneeUserId)
      AND (@StatusFilter IS NULL OR t.Status = @StatusFilter)
      AND (@CreatedDateFrom IS NULL OR t.CreatedDate >= @CreatedDateFrom)
      AND (@CreatedDateTo   IS NULL OR t.CreatedDate <  DATEADD(DAY,1,@CreatedDateTo))
      AND (@S IS NULL OR t.Title LIKE @S OR ft.MainCatName LIKE @S OR ft.ItemName LIKE @S OR c.CATEGORYNAME LIKE @S OR i.NAME LIKE @S
           OR t.TaskId = @SearchId OR t.ParentWorkOrderId = @SearchId);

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
    WHERE (@AssigneeUserId IS NULL OR t.AssignedToUserId = @AssigneeUserId)
      AND (@StatusFilter IS NULL OR t.Status = @StatusFilter)
      AND (@CreatedDateFrom IS NULL OR t.CreatedDate >= @CreatedDateFrom)
      AND (@CreatedDateTo   IS NULL OR t.CreatedDate <  DATEADD(DAY,1,@CreatedDateTo))
      AND (@S IS NULL OR t.Title LIKE @S OR ft.MainCatName LIKE @S OR ft.ItemName LIKE @S OR c.CATEGORYNAME LIKE @S OR i.NAME LIKE @S
           OR t.TaskId = @SearchId OR t.ParentWorkOrderId = @SearchId)
    ORDER BY t.CreatedDate DESC, t.TaskId DESC
    OFFSET @Offset ROWS FETCH NEXT @PageSize ROWS ONLY;
END
GO
-- =============================================
-- Stored Procedure: usp_WorkOrder_GetById
-- Description: Gets detailed work order information by ID
-- =============================================
CREATE     PROCEDURE [dbo].[usp_WorkOrder_GetById]
    @WorkOrderId BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;

    SELECT
        w.WORKORDERID AS WorkOrderId,
        w.TITLE AS Title,
        w.DESCRIPTION AS Description,
        COALESCE(w.DESCRIPTION, (SELECT lo.DESCRIPTION FROM FSS_ServiceDesk.dbo.WorkOrder lo WHERE lo.WORKORDERID = w.WORKORDERID)) AS Description,
        COALESCE(w.RESOLUTION, (SELECT lo.Resolution FROM FSS_ServiceDesk.dbo.WorkOrder lo WHERE lo.WORKORDERID = w.WORKORDERID)) AS Resolution,
        w.OnHoldReason AS OnHoldReason,

        -- Requester Info
        w.REQUESTERID AS RequesterId,
        COALESCE(Cont.Emp_name, r.Full_Name) AS RequesterName,
        COALESCE(Cont.email, r.Email_Address) AS RequesterEmail,
        cnt.mobile_number AS RequesterPhone,
        COALESCE(cont.department, r.Department) AS RequesterDepartment,
        Cont.company_name AS RequesterLocation,

        -- Status & Priority
        w.STATUSID AS StatusId,
        s.STATUSNAME AS StatusName,
        w.PRIORITYID AS PriorityId,
        p.PRIORITYNAME AS PriorityName,

        -- Category Info
        w.CATEGORYID AS CategoryId,
        COALESCE(cat.CATEGORYNAME, ft.MainCatName) AS CategoryName,
        w.SUBCATEGORYID AS SubCategoryId,
        COALESCE(subcat.NAME, ft.SubCatName) AS SubCategoryName,

        w.SectionId AS SectionId,
        fsec.Code AS SectionCode,
        fsec.Name AS SectionName,
        w.FinanceTaxonomyId AS FinanceTaxonomyId,
        w.BusinessUnitId AS BusinessUnitId,
        bu.BUCode AS BUCode,
        bu.BusinessUnitName AS BusinessUnitName,

        -- Technician/Assignment
        w.TECHNICIANID AS TechnicianId,
        COALESCE(Temp.emp_name, Tec.[TECHNICIAN_NAME]) AS TechnicianName,
        COALESCE(Temp.email, Tec.[Emp_EmailID]) AS TechnicianEmail,
        w.TECHNICIANGROUPID AS TechnicianGroupId,
        tgd.TECHNICIANGROUPNAME AS TechnicianGroupName,

        -- Site & Location
        w.SITEID AS SiteId,
        sd.SITENAME AS SiteName,
        w.UsersupportlocationID AS UserSupportLocationId,
        usl.SITENAME AS UserSupportLocationName,

        -- SLA & Dates
        w.SLAID AS SLAId,
        -- SLA shown to users includes the time added by MANDATORY sub-tasks for
        -- this taxonomy node (e.g. Payments carries a mandatory Vendor Reconciliation /
        -- Invoice Booking task). The ticket due date already reflects this; the label now
        -- matches it instead of showing only the sub-category SLA.
        COALESCE(
            SLA.SLANAME,
            CASE WHEN w.FinanceTaxonomyId IS NOT NULL AND ISNULL(mt.TaskDays,0) > 0
                 THEN CONVERT(NVARCHAR(10), ISNULL(ft.SlaDays,0) + mt.TaskDays)
                      + N' Day' + CASE WHEN (ISNULL(ft.SlaDays,0) + mt.TaskDays) = 1 THEN N'' ELSE N's' END
                      + N' (incl. ' + CONVERT(NVARCHAR(10), mt.TaskDays) + N'd mandatory task'
                      + CASE WHEN mt.TaskCnt = 1 THEN N'' ELSE N's' END + N')'
                 ELSE ft.SlaText END
        ) AS SLAName,
        w.CREATEDTIME AS CreatedDate,
        w.DUEBYTIME AS DueDate,
        w.RESOLVEDTIME AS ResolvedDate,
        w.COMPLETEDTIME AS ClosedDate,
        w.RESPONDEDTIME AS FirstResponseDate,

        -- Other
        w.REQUESTTYPEID AS RequestTypeId,
        rtd.NAME AS RequestTypeName,
        w.MODEID AS ModeId,
        Md.MODENAME AS ModeName,
        w.ITEMID AS ItemId,
        COALESCE(Item.NAME, ft.ItemName) AS ItemName,
        w.ServiceCategoryID AS ServiceCategoryId,
        scat.ServiceCategory_name AS ServiceCategoryName,
         ISNULL(ft.AllowTaskCreation, 1) AS AllowTaskCreation

    FROM dbo.vw_WorkOrder_All w
    LEFT JOIN dbo.Requester AS r ON w.REQUESTERID = r.RequesterId
    LEFT OUTER JOIN dbo.StatusDefinition AS s ON w.STATUSID = s.STATUSID
    LEFT OUTER JOIN dbo.PriorityDefinition AS p ON w.PRIORITYID = p.PRIORITYID
    LEFT OUTER JOIN dbo.SiteDefinition AS sd ON w.SITEID = sd.SITEID
    LEFT OUTER JOIN dbo.TechnicianGroupDefinition AS tgd ON w.TECHNICIANGROUPID = tgd.TECHNICIANGROUPID
    LEFT OUTER JOIN dbo.SiteDefinition AS usl ON usl.SITEID = w.UsersupportlocationID
    LEFT OUTER JOIN dbo.RequestTypeDefinition AS rtd ON rtd.REQUESTTYPEID = w.REQUESTTYPEID
    LEFT OUTER JOIN dbo.ModeDefinition AS Md ON Md.MODEID = w.MODEID
    LEFT OUTER JOIN dbo.CategoryDefinition AS cat ON cat.CATEGORYID = w.CATEGORYID
    LEFT OUTER JOIN dbo.SubCategoryDefinition AS subcat ON subcat.SUBCATEGORYID = w.SUBCATEGORYID
    LEFT OUTER JOIN dbo.Technicians AS Tec ON Tec.TECHNICIANID = w.TECHNICIANID
    LEFT OUTER JOIN dbo.EMPLOYEE_LIST AS Temp ON Tec.TECHNICIAN_EMPID = Temp.emp_id
    LEFT OUTER JOIN dbo.ItemDefinition AS Item ON Item.ITEMID = w.ITEMID
    LEFT OUTER JOIN dbo.SLADefinition AS SLA ON w.SLAID = SLA.SLAID
    LEFT OUTER JOIN dbo.ServiceCategoryDefinition AS scat ON scat.ServiceCategoryID = w.ServiceCategoryID
    LEFT OUTER JOIN dbo.EMPLOYEE_LIST AS Cont ON r.Email_Address = Cont.email
    left outer join dbo.tbl_employee_contact_detail cnt on cont.emp_id=cnt.Emp_id
    LEFT OUTER JOIN dbo.Finance_Taxonomy AS ft ON ft.TaxonomyId = w.FinanceTaxonomyId
    OUTER APPLY (
        SELECT SUM(ISNULL(pt.SlaDays,0)) AS TaskDays, COUNT(*) AS TaskCnt
        FROM dbo.Finance_PredefinedTask pt
        WHERE pt.TaxonomyId = w.FinanceTaxonomyId AND pt.IsMandatory = 1 AND pt.IsActive = 1
    ) mt
    LEFT OUTER JOIN dbo.Finance_Section AS fsec ON fsec.SectionId = w.SectionId
    LEFT OUTER JOIN dbo.BusinessUnitDefinition AS bu ON bu.BusinessUnitId = w.BusinessUnitId
    WHERE w.WORKORDERID = @WorkOrderId;
END
GO
-- =============================================
-- Stored Procedure: usp_WorkOrder_GetRequesterEmail
-- Description: Gets requester email for a work order
-- =============================================
CREATE     PROCEDURE [dbo].[usp_WorkOrder_GetRequesterEmail]
    @WorkOrderId BIGINT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT r.Email_Address
    FROM dbo.vw_WorkOrder_All w
    INNER JOIN dbo.Requester r ON w.REQUESTERID = r.RequesterId
    WHERE w.WORKORDERID = @WorkOrderId;
END
GO
-- ── The ingest heart: thread an inbound reply onto its ticket ────────────────
CREATE     PROCEDURE dbo.usp_FinanceEmail_IngestReply
    @messageId      NVARCHAR(255),
    @conversationId NVARCHAR(255) = NULL,
    @subject        NVARCHAR(1000) = NULL,
    @fromEmail      NVARCHAR(320) = NULL,
    @fromName       NVARCHAR(320) = NULL,
    @bodyText       NVARCHAR(MAX) = NULL,
    @bodyHtml       NVARCHAR(MAX) = NULL,
    @ccRecipients   NVARCHAR(MAX) = NULL,
    @toRecipients   NVARCHAR(MAX) = NULL,
    @receivedAt     DATETIMEOFFSET = NULL,
    @createOnly     BIT = 0          -- accepted for signature parity; dedup makes re-runs idempotent
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    -- 1. Dedup on Graph message id (idempotent across live + reconcile runs).
    IF EXISTS (SELECT 1 FROM dbo.WO_Conversation WHERE ExternalMessageId = @messageId)
    BEGIN
        SELECT 'Duplicate' AS result, CAST(NULL AS BIGINT) AS workOrderId, CAST(NULL AS BIGINT) AS conversationId;
        RETURN;
    END

    DECLARE @WOID BIGINT = NULL;

    -- 2a. Correlate via the [FIN-{id}] subject token (most reliable — we stamp it on every outbound).
    DECLARE @pos INT = CHARINDEX('[FIN-', @subject);
    IF @pos > 0
    BEGIN
        DECLARE @rest NVARCHAR(100) = SUBSTRING(@subject, @pos + 5, 60);
        DECLARE @close INT = CHARINDEX(']', @rest);
        IF @close > 1
        BEGIN
            DECLARE @num NVARCHAR(50) = LEFT(@rest, @close - 1);
            IF LEN(@num) > 0 AND @num NOT LIKE '%[^0-9]%'
                SET @WOID = TRY_CONVERT(BIGINT, @num);
        END
    END

    -- Validate the ticket actually exists.
    IF @WOID IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.vw_WorkOrder_All WHERE WORKORDERID = @WOID)
        SET @WOID = NULL;

    -- 2b. Fallback: Graph conversationId → ticket (populated on prior threading).
    IF @WOID IS NULL AND @conversationId IS NOT NULL AND LEN(@conversationId) > 0
        SELECT @WOID = workOrderId FROM dbo.Finance_EmailThread WHERE graphConversationId = @conversationId;

    -- 3. No correlation — thread-only means we drop it (logged by the poller).
    IF @WOID IS NULL
    BEGIN
        SELECT 'NoMatch' AS result, CAST(NULL AS BIGINT) AS workOrderId, CAST(NULL AS BIGINT) AS conversationId;
        RETURN;
    END

    -- 4. Append the reply to the ticket's conversation thread.
    DECLARE @body  NVARCHAR(MAX) = COALESCE(NULLIF(@bodyHtml, N''), @bodyText, N'');
    DECLARE @title VARCHAR(1000) = LEFT(ISNULL(@subject, '(no subject)'), 1000);
    DECLARE @by    VARCHAR(50)   = LEFT(ISNULL(@fromEmail, 'email'), 50);
    DECLARE @when  DATETIME      = ISNULL(CONVERT(DATETIME, SWITCHOFFSET(@receivedAt, DATEPART(TZOFFSET, SYSDATETIMEOFFSET()))), GETDATE());

    BEGIN TRAN;

    INSERT INTO dbo.WO_Conversation (WOID, Conv_To, Conv_CC, Conv_Title, [Description], Created_By, Created_On, ExternalMessageId)
    VALUES (@WOID, LEFT(ISNULL(@toRecipients, ''), 1000), LEFT(ISNULL(@ccRecipients, ''), 1000), @title, @body, @by, @when, @messageId);

    DECLARE @newId BIGINT = SCOPE_IDENTITY();

    -- recieved_emailid drives the IsIncoming flag in usp_Conversation_ListByWorkOrderId
    -- (non-null & non-zero => incoming). Stamp it with the row's own id.
    UPDATE dbo.WO_Conversation SET recieved_emailid = @newId WHERE Id = @newId;

    -- Remember the Graph conversation → ticket mapping for replies that later lose the token.
    IF @conversationId IS NOT NULL AND LEN(@conversationId) > 0
        MERGE dbo.Finance_EmailThread AS t
        USING (SELECT @conversationId AS cid, @WOID AS wo) AS s ON t.graphConversationId = s.cid
        WHEN MATCHED THEN UPDATE SET workOrderId = s.wo, updatedAt = SYSUTCDATETIME()
        WHEN NOT MATCHED THEN INSERT (graphConversationId, workOrderId) VALUES (s.cid, s.wo);

    -- A reply just came back → resume the SLA clock if this ticket was paused
    -- awaiting one, crediting the awaited time back to the due date. No-op when
    -- the ticket wasn't paused.
    EXEC dbo.usp_FinanceSla_ResumeFromReply @WorkOrderId = @WOID, @ByEmail = @fromEmail;

    COMMIT TRAN;

    SELECT 'Threaded' AS result, @WOID AS workOrderId, @newId AS conversationId;
END
GO
CREATE     PROCEDURE dbo.usp_Finance_PredefinedTask_AllForTicket @WorkOrderId BIGINT
AS BEGIN
    SET NOCOUNT ON;
    DECLARE @TaxonomyId BIGINT = (SELECT FinanceTaxonomyId FROM dbo.vw_WorkOrder_All WHERE WORKORDERID=@WorkOrderId);
    IF @TaxonomyId IS NULL RETURN;
    SELECT pt.PredefinedTaskId, pt.TaskName, pt.IsMandatory, pt.SlaText, pt.SlaDays, pt.Priority, pt.AttachmentsHint
    FROM dbo.Finance_PredefinedTask pt
    WHERE pt.TaxonomyId=@TaxonomyId AND pt.IsActive=1
    ORDER BY pt.SeqNo, pt.PredefinedTaskId;
END
GO
CREATE     PROCEDURE [dbo].[usp_FinanceTask_GetById] @TaskId BIGINT
AS BEGIN
    SET NOCOUNT ON;
    SELECT TOP 1 t.TaskId, t.ParentWorkOrderId, wo.TITLE AS ParentTicketTitle, t.Title, t.Description,
        t.CategoryId, COALESCE(c.CATEGORYNAME, ft.MainCatName) AS CategoryName,
        t.SubCategoryId, COALESCE(sc.NAME, ft.SubCatName) AS SubCategoryName,
        t.ItemId, COALESCE(i.NAME, ft.ItemName) AS ItemName, t.FinanceTaxonomyId,
        t.AssignedToUserId, ua.FullName AS AssignedToName, ua.Role AS AssignedToRole, ua.Email AS AssignedToEmail,
        t.CreatedByUserId, uc.FullName AS CreatedByName,
        t.Status, t.DueDate, t.SlaText, t.CreatedDate, t.ModifiedDate, t.CompletedDate,
        t.RequiresApproval, t.ApprovalStatus, t.ApproverUserId, uap.FullName AS ApproverName, uap.Role AS ApproverRole, t.ApprovalRemarks, t.ApprovalDate,
        t.CompletionRemarks, t.IsMandatory,
        CASE WHEN t.Status IN (N'Pending',N'In Progress') AND t.DueDate IS NOT NULL AND t.DueDate < GETDATE() THEN 1 ELSE 0 END AS IsOverdue
    FROM dbo.Finance_TicketTasks t
    LEFT JOIN dbo.CategoryDefinition c ON t.CategoryId=c.CATEGORYID
    LEFT JOIN dbo.SubCategoryDefinition sc ON t.SubCategoryId=sc.SUBCATEGORYID
    LEFT JOIN dbo.ItemDefinition i ON t.ItemId=i.ITEMID
    LEFT JOIN dbo.Finance_Taxonomy ft ON t.FinanceTaxonomyId=ft.TaxonomyId
    LEFT JOIN dbo.Users ua ON t.AssignedToUserId=ua.UserId
    LEFT JOIN dbo.Users uc ON t.CreatedByUserId=uc.UserId
    LEFT JOIN dbo.Users uap ON t.ApproverUserId=uap.UserId
    LEFT JOIN dbo.vw_WorkOrder_All wo ON t.ParentWorkOrderId=wo.WORKORDERID
    WHERE t.TaskId=@TaskId;
END
GO
CREATE     PROCEDURE [dbo].[usp_FinanceTask_ListByAssignee]
    @UserId INT, @StatusFilter NVARCHAR(20)=NULL, @SearchTerm NVARCHAR(200)=NULL,
    @Page INT=1, @PageSize INT=20, @TotalCount INT OUTPUT
AS BEGIN
    SET NOCOUNT ON;
    IF @Page < 1 SET @Page = 1;
    IF @PageSize < 1 SET @PageSize = 20;
    DECLARE @Offset INT = (@Page - 1) * @PageSize;
    DECLARE @S NVARCHAR(210) = CASE WHEN @SearchTerm IS NULL OR LTRIM(RTRIM(@SearchTerm))='' THEN NULL ELSE '%'+@SearchTerm+'%' END;

    SELECT @TotalCount = COUNT(*)
    FROM dbo.Finance_TicketTasks t
    LEFT JOIN dbo.vw_WorkOrder_All wo ON t.ParentWorkOrderId=wo.WORKORDERID
    LEFT JOIN dbo.CategoryDefinition c ON t.CategoryId=c.CATEGORYID
    LEFT JOIN dbo.ItemDefinition i ON t.ItemId=i.ITEMID
    LEFT JOIN dbo.Finance_Taxonomy ft ON t.FinanceTaxonomyId=ft.TaxonomyId
    WHERE t.AssignedToUserId=@UserId
      AND (@StatusFilter IS NULL OR t.Status=@StatusFilter)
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
    WHERE t.AssignedToUserId=@UserId
      AND (@StatusFilter IS NULL OR t.Status=@StatusFilter)
      AND (@S IS NULL OR t.Title LIKE @S OR ft.MainCatName LIKE @S OR ft.ItemName LIKE @S OR c.CATEGORYNAME LIKE @S OR i.NAME LIKE @S)
    ORDER BY CASE WHEN t.Status IN (N'Pending',N'In Progress',N'Awaiting Approval') THEN 0 ELSE 1 END, t.DueDate ASC, t.CreatedDate DESC
    OFFSET @Offset ROWS FETCH NEXT @PageSize ROWS ONLY;
END
GO
CREATE     PROCEDURE [dbo].[usp_FinanceTask_ListByCreator]
    @UserId INT, @StatusFilter NVARCHAR(20)=NULL, @SearchTerm NVARCHAR(200)=NULL,
    @Page INT=1, @PageSize INT=20, @TotalCount INT OUTPUT
AS BEGIN
    SET NOCOUNT ON;
    IF @Page < 1 SET @Page = 1;
    IF @PageSize < 1 SET @PageSize = 20;
    DECLARE @Offset INT = (@Page - 1) * @PageSize;
    DECLARE @S NVARCHAR(210) = CASE WHEN @SearchTerm IS NULL OR LTRIM(RTRIM(@SearchTerm))='' THEN NULL ELSE '%'+@SearchTerm+'%' END;

    SELECT @TotalCount = COUNT(*)
    FROM dbo.Finance_TicketTasks t
    LEFT JOIN dbo.vw_WorkOrder_All wo ON t.ParentWorkOrderId=wo.WORKORDERID
    LEFT JOIN dbo.CategoryDefinition c ON t.CategoryId=c.CATEGORYID
    LEFT JOIN dbo.ItemDefinition i ON t.ItemId=i.ITEMID
    LEFT JOIN dbo.Finance_Taxonomy ft ON t.FinanceTaxonomyId=ft.TaxonomyId
    WHERE t.CreatedByUserId=@UserId
      AND (@StatusFilter IS NULL OR t.Status=@StatusFilter)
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
    WHERE t.CreatedByUserId=@UserId
      AND (@StatusFilter IS NULL OR t.Status=@StatusFilter)
      AND (@S IS NULL OR t.Title LIKE @S OR ft.MainCatName LIKE @S OR ft.ItemName LIKE @S OR c.CATEGORYNAME LIKE @S OR i.NAME LIKE @S)
    ORDER BY CASE WHEN t.Status IN (N'Pending',N'In Progress',N'Awaiting Approval') THEN 0 ELSE 1 END, t.DueDate ASC, t.CreatedDate DESC
    OFFSET @Offset ROWS FETCH NEXT @PageSize ROWS ONLY;
END
GO
-- 2026-06-26  Fix: tasks vanish from a ticket when their assignee/creator user is stale.
-- usp_FinanceTask_ListByTicket INNER JOIN'd dbo.Users on BOTH AssignedToUserId and
-- CreatedByUserId, so a task assigned to a user id that no longer exists in Users
-- (e.g. a predefined-task assignee that was since removed) was dropped entirely and
-- the ticket showed "No tasks yet" even though the task rows exist. Switch those two
-- joins to LEFT JOIN so the task always shows (name renders blank / "Unassigned").
CREATE     PROCEDURE [dbo].[usp_FinanceTask_ListByTicket] @WorkOrderId BIGINT
AS BEGIN
    SET NOCOUNT ON;
    SELECT t.TaskId, t.ParentWorkOrderId, wo.TITLE AS ParentTicketTitle, t.Title, t.Description,
        t.AssignedToUserId, ua.FullName AS AssignedToName, t.CreatedByUserId, uc.FullName AS CreatedByName,
        t.Status, t.DueDate, t.SlaText, t.CreatedDate, t.CompletedDate,
        COALESCE(c.CATEGORYNAME, ft.MainCatName) AS CategoryName, COALESCE(sc.NAME, ft.SubCatName) AS SubCategoryName, COALESCE(i.NAME, ft.ItemName) AS ItemName,
        t.RequiresApproval, t.ApprovalStatus, t.ApproverUserId, uap.FullName AS ApproverName, t.ApprovalRemarks, t.CompletionRemarks, t.IsMandatory,
        CASE WHEN t.Status IN (N'Pending',N'In Progress') AND t.DueDate IS NOT NULL AND t.DueDate < GETDATE() THEN 1 ELSE 0 END AS IsOverdue
    FROM dbo.Finance_TicketTasks t
    LEFT JOIN dbo.Users ua ON t.AssignedToUserId=ua.UserId
    LEFT JOIN dbo.Users uc ON t.CreatedByUserId=uc.UserId
    LEFT JOIN dbo.Users uap ON t.ApproverUserId=uap.UserId
    LEFT JOIN dbo.vw_WorkOrder_All wo ON t.ParentWorkOrderId=wo.WORKORDERID
    LEFT JOIN dbo.CategoryDefinition c ON t.CategoryId=c.CATEGORYID
    LEFT JOIN dbo.SubCategoryDefinition sc ON t.SubCategoryId=sc.SUBCATEGORYID
    LEFT JOIN dbo.ItemDefinition i ON t.ItemId=i.ITEMID
    LEFT JOIN dbo.Finance_Taxonomy ft ON t.FinanceTaxonomyId=ft.TaxonomyId
    WHERE t.ParentWorkOrderId=@WorkOrderId
    ORDER BY t.CreatedDate DESC;
END
GO
