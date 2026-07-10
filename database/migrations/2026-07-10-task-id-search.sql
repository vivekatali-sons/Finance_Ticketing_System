-- =============================================================================
-- 2026-07-10 | Task lists searchable by Task ID and Ticket ID
--
-- The search predicate only matched Title / category / item names, so typing an id
-- into the All Tasks / My Tasks search box found nothing. Users type ids as '134',
-- '#134', '124027' or the display form '2026-000403', while the columns hold the raw
-- numbers, so the term is normalised (strip # - and spaces) into @sNum, which is NULL
-- unless the remainder is purely digits | a junk term like '#' can never degenerate
-- into LIKE '%%' and match everything (verified: '#', '-', gibberish all return 0).
-- Applied to BOTH the COUNT and page blocks of both SPs. APPLIED LIVE 2026-07-10.
-- E2E: '134' / '#134' / '124027' / '2026-000403' / '2026000403' each -> the right row;
-- text search unchanged (478 rows for 'Vendor Reconciliation').
-- =============================================================================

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
    DECLARE @numOnly NVARCHAR(210) = REPLACE(REPLACE(REPLACE(ISNULL(@SearchTerm,''),'#',''),'-',''),' ','');
    DECLARE @sNum NVARCHAR(210) = CASE WHEN @numOnly <> '' AND @numOnly NOT LIKE '%[^0-9]%' THEN '%'+@numOnly+'%' ELSE NULL END;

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
      AND (@S IS NULL OR t.Title LIKE @S OR ft.MainCatName LIKE @S OR ft.ItemName LIKE @S OR c.CATEGORYNAME LIKE @S OR i.NAME LIKE @S
           OR (@sNum IS NOT NULL AND (CAST(t.TaskId AS VARCHAR(20)) LIKE @sNum OR CAST(t.ParentWorkOrderId AS VARCHAR(20)) LIKE @sNum)));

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
      AND (@S IS NULL OR t.Title LIKE @S OR ft.MainCatName LIKE @S OR ft.ItemName LIKE @S OR c.CATEGORYNAME LIKE @S OR i.NAME LIKE @S
           OR (@sNum IS NOT NULL AND (CAST(t.TaskId AS VARCHAR(20)) LIKE @sNum OR CAST(t.ParentWorkOrderId AS VARCHAR(20)) LIKE @sNum)))
    ORDER BY CASE WHEN t.Status IN (N'Pending',N'In Progress',N'Awaiting Approval') THEN 0 ELSE 1 END, t.DueDate ASC, t.CreatedDate DESC
    OFFSET @Offset ROWS FETCH NEXT @PageSize ROWS ONLY;
END
GO

CREATE OR ALTER PROCEDURE [dbo].[usp_FinanceTask_ListByCreator]
    @UserId INT, @StatusFilter NVARCHAR(20)=NULL, @SearchTerm NVARCHAR(200)=NULL,
    @Page INT=1, @PageSize INT=20, @TotalCount INT OUTPUT
AS BEGIN
    SET NOCOUNT ON;
    IF @Page < 1 SET @Page = 1;
    IF @PageSize < 1 SET @PageSize = 20;
    DECLARE @Offset INT = (@Page - 1) * @PageSize;
    DECLARE @S NVARCHAR(210) = CASE WHEN @SearchTerm IS NULL OR LTRIM(RTRIM(@SearchTerm))='' THEN NULL ELSE '%'+@SearchTerm+'%' END;
    DECLARE @numOnly NVARCHAR(210) = REPLACE(REPLACE(REPLACE(ISNULL(@SearchTerm,''),'#',''),'-',''),' ','');
    DECLARE @sNum NVARCHAR(210) = CASE WHEN @numOnly <> '' AND @numOnly NOT LIKE '%[^0-9]%' THEN '%'+@numOnly+'%' ELSE NULL END;

    SELECT @TotalCount = COUNT(*)
    FROM dbo.Finance_TicketTasks t
    LEFT JOIN dbo.vw_WorkOrder_All wo ON t.ParentWorkOrderId=wo.WORKORDERID
    LEFT JOIN dbo.CategoryDefinition c ON t.CategoryId=c.CATEGORYID
    LEFT JOIN dbo.ItemDefinition i ON t.ItemId=i.ITEMID
    LEFT JOIN dbo.Finance_Taxonomy ft ON t.FinanceTaxonomyId=ft.TaxonomyId
    WHERE t.CreatedByUserId=@UserId
      AND (@StatusFilter IS NULL OR t.Status=@StatusFilter)
      AND (@S IS NULL OR t.Title LIKE @S OR ft.MainCatName LIKE @S OR ft.ItemName LIKE @S OR c.CATEGORYNAME LIKE @S OR i.NAME LIKE @S
           OR (@sNum IS NOT NULL AND (CAST(t.TaskId AS VARCHAR(20)) LIKE @sNum OR CAST(t.ParentWorkOrderId AS VARCHAR(20)) LIKE @sNum)));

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
      AND (@S IS NULL OR t.Title LIKE @S OR ft.MainCatName LIKE @S OR ft.ItemName LIKE @S OR c.CATEGORYNAME LIKE @S OR i.NAME LIKE @S
           OR (@sNum IS NOT NULL AND (CAST(t.TaskId AS VARCHAR(20)) LIKE @sNum OR CAST(t.ParentWorkOrderId AS VARCHAR(20)) LIKE @sNum)))
    ORDER BY CASE WHEN t.Status IN (N'Pending',N'In Progress',N'Awaiting Approval') THEN 0 ELSE 1 END, t.DueDate ASC, t.CreatedDate DESC
    OFFSET @Offset ROWS FETCH NEXT @PageSize ROWS ONLY;
END
GO

