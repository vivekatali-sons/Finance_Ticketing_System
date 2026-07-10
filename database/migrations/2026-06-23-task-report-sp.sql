-- ============================================================================
-- Tasks report — one row per task across ALL tickets, so reports can show
-- task ids + who solved which task + approval state. Generalises
-- usp_FinanceTask_ListByAssignee: assignee becomes an OPTIONAL filter and a
-- created-date range is added. Returns the same FinanceTask wire shape (column
-- aliases match the entity) so the frontend reuses its task type.
-- Idempotent (CREATE OR ALTER).
-- ============================================================================
CREATE OR ALTER PROCEDURE dbo.usp_FinanceTask_Report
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
    LEFT JOIN dbo.WorkOrder wo ON t.ParentWorkOrderId=wo.WORKORDERID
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
