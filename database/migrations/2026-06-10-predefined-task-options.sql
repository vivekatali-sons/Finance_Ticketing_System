-- Optional predefined tasks offered for one-click add on a ticket. Resolves the
-- ticket's taxonomy node, returns its optional (non-mandatory) predefined tasks
-- that have not already been added to the ticket (matched by title).
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

CREATE OR ALTER PROCEDURE dbo.usp_Finance_PredefinedTask_OptionsForTicket
    @WorkOrderId BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @TaxonomyId BIGINT = (SELECT FinanceTaxonomyId FROM dbo.WorkOrder WHERE WORKORDERID=@WorkOrderId);
    IF @TaxonomyId IS NULL RETURN;

    SELECT pt.PredefinedTaskId, pt.TaskName, pt.IsMandatory, pt.SlaText, pt.SlaDays, pt.Priority, pt.AttachmentsHint
    FROM dbo.Finance_PredefinedTask pt
    WHERE pt.TaxonomyId = @TaxonomyId
      AND pt.IsActive = 1
      AND pt.IsMandatory = 0
      AND NOT EXISTS (
          SELECT 1 FROM dbo.Finance_TicketTasks t
          WHERE t.ParentWorkOrderId = @WorkOrderId
            AND t.Title = pt.TaskName
            AND t.Status <> N'Cancelled')
    ORDER BY pt.SeqNo, pt.PredefinedTaskId;
END
GO
