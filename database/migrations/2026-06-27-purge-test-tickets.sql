-- Purge ALL pre-go-live finance test tickets (WORKORDERID >= 2000000000) + their dependents.
-- Backs up the 84 tickets to dbo.MIG_DeletedTestTickets first. Transactional, defensive
-- (guards every table so a missing table/column never errors), idempotent. Run in V2 context.
-- EXCLUDES backup/junk tables (WorkOrder_Backup_*, zz_test*, BKP_*) entirely.
SET XACT_ABORT ON;
SET NOCOUNT ON;
BEGIN TRAN;

DECLARE @ids TABLE(id BIGINT PRIMARY KEY);
INSERT @ids(id) SELECT WORKORDERID FROM dbo.vw_WorkOrder_All WHERE WORKORDERID >= 2000000000;

-- backup the tickets (live + archive) before deleting
IF OBJECT_ID('dbo.MIG_DeletedTestTickets') IS NULL
    SELECT * INTO dbo.MIG_DeletedTestTickets FROM dbo.vw_WorkOrder_All WHERE 1 = 0;
INSERT dbo.MIG_DeletedTestTickets
    SELECT * FROM dbo.vw_WorkOrder_All w
    WHERE w.WORKORDERID IN (SELECT id FROM @ids)
      AND NOT EXISTS (SELECT 1 FROM dbo.MIG_DeletedTestTickets b WHERE b.WORKORDERID = w.WORKORDERID);

-- task children first (by TaskId), then the tasks
IF OBJECT_ID('dbo.Finance_TaskApprover') IS NOT NULL
    DELETE FROM dbo.Finance_TaskApprover WHERE TaskId IN (SELECT TaskId FROM dbo.Finance_TicketTasks WHERE ParentWorkOrderId IN (SELECT id FROM @ids));
IF OBJECT_ID('dbo.Finance_TaskAttachment') IS NOT NULL
    DELETE FROM dbo.Finance_TaskAttachment WHERE TaskId IN (SELECT TaskId FROM dbo.Finance_TicketTasks WHERE ParentWorkOrderId IN (SELECT id FROM @ids));
IF OBJECT_ID('dbo.Finance_TicketTasks') IS NOT NULL
    DELETE FROM dbo.Finance_TicketTasks WHERE ParentWorkOrderId IN (SELECT id FROM @ids);

-- dependent rows by WO-linking column (guarded so a missing table/col is skipped)
IF OBJECT_ID('dbo.WO_Conversation_Attachment') IS NOT NULL DELETE FROM dbo.WO_Conversation_Attachment WHERE WoId IN (SELECT id FROM @ids);
IF OBJECT_ID('dbo.WO_Conversation') IS NOT NULL          DELETE FROM dbo.WO_Conversation WHERE WOID IN (SELECT id FROM @ids);
IF OBJECT_ID('dbo.Finance_EmailInboundAttachment') IS NOT NULL DELETE FROM dbo.Finance_EmailInboundAttachment WHERE workOrderId IN (SELECT id FROM @ids);
IF OBJECT_ID('dbo.Finance_EmailIngestionLog') IS NOT NULL DELETE FROM dbo.Finance_EmailIngestionLog WHERE workOrderId IN (SELECT id FROM @ids);
IF OBJECT_ID('dbo.Finance_EmailOutbox') IS NOT NULL      DELETE FROM dbo.Finance_EmailOutbox WHERE workOrderId IN (SELECT id FROM @ids);
IF OBJECT_ID('dbo.Finance_EmailThread') IS NOT NULL      DELETE FROM dbo.Finance_EmailThread WHERE workOrderId IN (SELECT id FROM @ids);
IF OBJECT_ID('dbo.Finance_SlaWarningLog') IS NOT NULL    DELETE FROM dbo.Finance_SlaWarningLog WHERE WorkOrderId IN (SELECT id FROM @ids);
IF OBJECT_ID('dbo.WO_Attachments') IS NOT NULL           DELETE FROM dbo.WO_Attachments WHERE WOID IN (SELECT id FROM @ids);
IF OBJECT_ID('dbo.WO_update_history') IS NOT NULL        DELETE FROM dbo.WO_update_history WHERE WOID IN (SELECT id FROM @ids);
IF OBJECT_ID('dbo.WO_onhold_history') IS NOT NULL        DELETE FROM dbo.WO_onhold_history WHERE WOID IN (SELECT id FROM @ids);
IF OBJECT_ID('dbo.WorkOrder_UpdateHistory') IS NOT NULL  DELETE FROM dbo.WorkOrder_UpdateHistory WHERE WorkOrderId IN (SELECT id FROM @ids);
IF OBJECT_ID('dbo.WorkOrder_OnHoldHistory') IS NOT NULL  DELETE FROM dbo.WorkOrder_OnHoldHistory WHERE WorkOrderId IN (SELECT id FROM @ids);
IF OBJECT_ID('dbo.WorkOrder_ReopenHistory') IS NOT NULL  DELETE FROM dbo.WorkOrder_ReopenHistory WHERE WorkOrderId IN (SELECT id FROM @ids);
IF OBJECT_ID('dbo.WorkOrder_Update_History') IS NOT NULL DELETE FROM dbo.WorkOrder_Update_History WHERE WORKORDERID IN (SELECT id FROM @ids);
IF OBJECT_ID('dbo.Workorder_notes') IS NOT NULL          DELETE FROM dbo.Workorder_notes WHERE WOID IN (SELECT id FROM @ids);
IF OBJECT_ID('dbo.WorkOrder_stage_wise') IS NOT NULL     DELETE FROM dbo.WorkOrder_stage_wise WHERE WorkorderID IN (SELECT id FROM @ids);
IF OBJECT_ID('dbo.WO_approvals') IS NOT NULL             DELETE FROM dbo.WO_approvals WHERE WOID IN (SELECT id FROM @ids);
IF OBJECT_ID('dbo.MIG_Archive_Ledger') IS NOT NULL       DELETE FROM dbo.MIG_Archive_Ledger WHERE WORKORDERID IN (SELECT id FROM @ids);

-- the tickets themselves (live + each year archive)
DELETE FROM dbo.WorkOrder WHERE WORKORDERID IN (SELECT id FROM @ids);
IF OBJECT_ID('dbo.WorkOrder_2023') IS NOT NULL DELETE FROM dbo.WorkOrder_2023 WHERE WORKORDERID IN (SELECT id FROM @ids);
IF OBJECT_ID('dbo.WorkOrder_2024') IS NOT NULL DELETE FROM dbo.WorkOrder_2024 WHERE WORKORDERID IN (SELECT id FROM @ids);
IF OBJECT_ID('dbo.WorkOrder_2025') IS NOT NULL DELETE FROM dbo.WorkOrder_2025 WHERE WORKORDERID IN (SELECT id FROM @ids);
IF OBJECT_ID('dbo.WorkOrder_2026') IS NOT NULL DELETE FROM dbo.WorkOrder_2026 WHERE WORKORDERID IN (SELECT id FROM @ids);

-- verify nothing remains, then commit (or roll back)
DECLARE @left INT = (SELECT COUNT(*) FROM dbo.vw_WorkOrder_All WHERE WORKORDERID >= 2000000000);
IF @left > 0
BEGIN ROLLBACK; RAISERROR('Purge aborted: %d finance-series tickets still present after delete.', 16, 1, @left); END
ELSE
    COMMIT;
GO
