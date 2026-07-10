-- ============================================================================
-- The "Add Task" modal lists EVERY task configured for the ticket's item (so you
-- can add a configured task even if one of that type is already on the ticket -- e.g.
-- a second "Regular Supplier Invoice Booking" for another invoice). This differs from
-- usp_Finance_PredefinedTask_OptionsForTicket (the one-click suggestions), which only
-- offers optional tasks not yet added. Idempotent.
-- ============================================================================
CREATE OR ALTER PROCEDURE dbo.usp_Finance_PredefinedTask_AllForTicket
    @WorkOrderId BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @TaxonomyId BIGINT = (SELECT FinanceTaxonomyId FROM dbo.WorkOrder WHERE WORKORDERID = @WorkOrderId);
    IF @TaxonomyId IS NULL RETURN;

    SELECT pt.PredefinedTaskId, pt.TaskName, pt.IsMandatory, pt.SlaText, pt.SlaDays, pt.Priority, pt.AttachmentsHint
    FROM dbo.Finance_PredefinedTask pt
    WHERE pt.TaxonomyId = @TaxonomyId
      AND pt.IsActive = 1
    ORDER BY pt.SeqNo, pt.PredefinedTaskId;
END
GO
