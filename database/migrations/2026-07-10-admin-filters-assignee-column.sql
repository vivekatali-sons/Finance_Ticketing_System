-- =============================================================================
-- 2026-07-10 | Admin All Tasks / All Approvals: filters + "Assigned To" column
--
-- 1. usp_FinanceTask_ListByAssignee
--      @StatusFilter widened NVARCHAR(20) -> NVARCHAR(200) and matched with
--      STRING_SPLIT, so the UI can multi-select statuses.
--      NEW @AssigneeUserIds NVARCHAR(800) CSV filter (admin 'All Tasks' assignee
--      multi-select). Both predicates are applied to the COUNT block AND the page
--      block so @TotalCount always agrees with the rows returned.
--
-- 2. usp_Approval_ListPendingForUser
--      NEW column AssignedToName (the ticket's technician). 'Pending On' is the
--      approver; admins also need to see who the underlying work sits with, to
--      match FinanceTask.AssignedToName on task-level approvals.
--
-- APPLIED LIVE on FSS_ServiceDesk_V2 @ 10.171.1.2 on 2026-07-10.
-- Both changes are additive: existing callers pass neither new param and behave
-- exactly as before (single status string is a valid one-element CSV).
-- =============================================================================

CREATE OR ALTER PROCEDURE [dbo].[usp_FinanceTask_ListByAssignee]
    @UserId INT, @StatusFilter NVARCHAR(200)=NULL, @SearchTerm NVARCHAR(200)=NULL,
    @Page INT=1, @PageSize INT=20, @ScopeAll BIT=0, @AssigneeUserIds NVARCHAR(800)=NULL, @TotalCount INT OUTPUT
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
    LEFT JOIN dbo.ItemDefinition i ON t.ItemId=i.ITEMID
    LEFT JOIN dbo.Finance_Taxonomy ft ON t.FinanceTaxonomyId=ft.TaxonomyId
    WHERE (@ScopeAll=1 OR t.AssignedToUserId=@UserId)
      AND (@StatusFilter IS NULL OR t.Status IN (SELECT LTRIM(RTRIM(value)) FROM STRING_SPLIT(@StatusFilter, ',')))
      AND (@AssigneeUserIds IS NULL OR t.AssignedToUserId IN (SELECT CAST(value AS INT) FROM STRING_SPLIT(@AssigneeUserIds, ',')))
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
      AND (@S IS NULL OR t.Title LIKE @S OR ft.MainCatName LIKE @S OR ft.ItemName LIKE @S OR c.CATEGORYNAME LIKE @S OR i.NAME LIKE @S)
    ORDER BY CASE WHEN t.Status IN (N'Pending',N'In Progress',N'Awaiting Approval') THEN 0 ELSE 1 END, t.DueDate ASC, t.CreatedDate DESC
    OFFSET @Offset ROWS FETCH NEXT @PageSize ROWS ONLY;
END
GO

-- ============================================================================
-- Ticket-level "Send for Approval" lifecycle (WO_approvals):
--   * Approvers see pending ticket approvals in My Approvals (usp_Approval_ListPendingForUser).
--   * On send: ticket -> On Hold + its active task -> On Hold (SLA paused) + timeline.
--   * While the ticket is On Hold (awaiting approval) the held task does NOT auto-resume
--     (TR_FinTask_OneActive auto-promote is skipped when the parent ticket is On Hold).
--   * On approve/reject: timeline row. When ALL approved: ticket -> In Progress and the
--     held task resumes (SLA running again).
-- Idempotent.
-- ============================================================================

-- 1. Pending ticket approvals for a given approver (current stage only).
CREATE OR ALTER PROCEDURE dbo.usp_Approval_ListPendingForUser
    @UserId BIGINT, @ScopeAll BIT = 0
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @IsAdmin BIT = CASE WHEN EXISTS (SELECT 1 FROM dbo.Users u WHERE u.UserId=@UserId AND u.Role=N'Admin') THEN 1 ELSE 0 END;
    SELECT a.SLNO AS ApprovalId, a.WOID AS WorkOrderId, w.TITLE AS TicketTitle,
           a.Approval_stage AS Sequence, a.ApproverName, a.Approver_email AS ApproverEmail,
           a.CreatedOn, req.FullName AS RequesterName, w.DUEBYTIME AS DueDate,
           c.CATEGORYNAME AS CategoryName, tech.TECHNICIAN_NAME AS AssignedToName
    FROM dbo.WO_approvals a
    JOIN dbo.WorkOrder w ON w.WORKORDERID = a.WOID
    LEFT JOIN dbo.Users req ON req.UserId = w.REQUESTERID
    LEFT JOIN dbo.CategoryDefinition c ON c.CATEGORYID = w.CATEGORYID
    LEFT JOIN dbo.Technicians tech ON tech.TECHNICIANID = w.TECHNICIANID
    WHERE (@ScopeAll=1 OR a.ApproverID = @UserId) AND a.Status = 'Pending' AND ISNULL(a.IsActive, 1) = 1
      AND NOT EXISTS (SELECT 1 FROM dbo.WO_approvals a2
                      WHERE a2.WOID = a.WOID AND a2.Status = 'Pending' AND a2.Approval_stage < a.Approval_stage)
    ORDER BY a.CreatedOn DESC;
END
GO

