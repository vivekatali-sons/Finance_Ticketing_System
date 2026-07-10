-- 2026-06-26  Fix: tasks vanish from a ticket when their assignee/creator user is stale.
-- usp_FinanceTask_ListByTicket INNER JOIN'd dbo.Users on BOTH AssignedToUserId and
-- CreatedByUserId, so a task assigned to a user id that no longer exists in Users
-- (e.g. a predefined-task assignee that was since removed) was dropped entirely and
-- the ticket showed "No tasks yet" even though the task rows exist. Switch those two
-- joins to LEFT JOIN so the task always shows (name renders blank / "Unassigned").
CREATE OR ALTER PROCEDURE [dbo].[usp_FinanceTask_ListByTicket] @WorkOrderId BIGINT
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
    LEFT JOIN dbo.WorkOrder wo ON t.ParentWorkOrderId=wo.WORKORDERID
    LEFT JOIN dbo.CategoryDefinition c ON t.CategoryId=c.CATEGORYID
    LEFT JOIN dbo.SubCategoryDefinition sc ON t.SubCategoryId=sc.SUBCATEGORYID
    LEFT JOIN dbo.ItemDefinition i ON t.ItemId=i.ITEMID
    LEFT JOIN dbo.Finance_Taxonomy ft ON t.FinanceTaxonomyId=ft.TaxonomyId
    WHERE t.ParentWorkOrderId=@WorkOrderId
    ORDER BY t.CreatedDate DESC;
END
