CREATE OR ALTER PROCEDURE [dbo].[usp_FinanceTask_GetById] @TaskId BIGINT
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
    INNER JOIN dbo.Users ua ON t.AssignedToUserId=ua.UserId
    INNER JOIN dbo.Users uc ON t.CreatedByUserId=uc.UserId
    LEFT JOIN dbo.Users uap ON t.ApproverUserId=uap.UserId
    LEFT JOIN dbo.WorkOrder wo ON t.ParentWorkOrderId=wo.WORKORDERID
    WHERE t.TaskId=@TaskId;
END