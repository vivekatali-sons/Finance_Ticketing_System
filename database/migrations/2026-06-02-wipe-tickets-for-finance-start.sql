-- ============================================================================
-- 2026-06-02  ·  Wipe all ticket data for Finance fresh-start
-- ============================================================================
-- Destructive: clears every WorkOrder and its child tables (attachments,
-- conversations, history). Does NOT touch:
--   • Users, Roles, Permissions, Technicians
--   • CategoryDefinition, SubCategoryDefinition, ItemDefinition
--   • Finance_SLADefinition, Finance_CategoryConfig
--   • BusinessUnitDefinition
--   • Holidays, Working Hours
--   • Backup tables (WorkOrder_Backup_*, BKP_*)  — explicitly skipped so the
--     legal-contract template data remains archived.
--
-- After this runs the dashboard counts to zero. The next ticket created
-- starts at WORKORDERID = 1 because we reseed the IDENTITY.
-- ============================================================================

SET NOCOUNT ON;
GO

-- ─── Order of deletion: children first so FKs stay happy ───────────────────
DELETE FROM dbo.WO_Conversation_Attachment;
DELETE FROM dbo.WO_Conversation;
DELETE FROM dbo.WO_Attachments;
DELETE FROM dbo.SDeskAttachment;
DELETE FROM dbo.WO_approvals;
DELETE FROM dbo.WO_update_history;
DELETE FROM dbo.WO_onhold_history;
DELETE FROM dbo.Wo_reopen_history;
DELETE FROM dbo.Workorder_notes;
DELETE FROM dbo.WorkOrder_OnHoldHistory;
DELETE FROM dbo.WorkOrder_ReopenHistory;
DELETE FROM dbo.WorkOrder_UpdateHistory;
DELETE FROM dbo.WorkOrder_Update_History;
DELETE FROM dbo.WorkOrder_stage_wise;
DELETE FROM dbo.WorkOrder_duedate_flag;
DELETE FROM dbo.TaskDetails;
GO

-- Finally the parent
DELETE FROM dbo.WorkOrder;
GO

-- Reset IDENTITY so the first Finance ticket gets ID 1.
-- Backup tables keep their archived IDs untouched.
DBCC CHECKIDENT ('dbo.WorkOrder', RESEED, 0);
GO

-- Round-robin auto-assignment state is now stale — clear it.
-- Leave the table in place; the schema is still required.
IF OBJECT_ID(N'dbo.CategoryAssignmentTracker', N'U') IS NOT NULL
    DELETE FROM dbo.CategoryAssignmentTracker;
GO

-- ─── Sanity checks ────────────────────────────────────────────────────────
SELECT COUNT(*) AS WorkOrderCount               FROM dbo.WorkOrder;
SELECT COUNT(*) AS WoConversationCount          FROM dbo.WO_Conversation;
SELECT COUNT(*) AS WoAttachmentsCount           FROM dbo.WO_Attachments;
SELECT COUNT(*) AS SDeskAttachmentCount         FROM dbo.SDeskAttachment;
SELECT COUNT(*) AS WoApprovalsCount             FROM dbo.WO_approvals;
SELECT COUNT(*) AS WoUpdateHistoryCount         FROM dbo.WO_update_history;
SELECT COUNT(*) AS WorkOrderUpdateHistoryCount  FROM dbo.WorkOrder_UpdateHistory;
SELECT IDENT_CURRENT('dbo.WorkOrder') AS NextWorkOrderId;
GO
