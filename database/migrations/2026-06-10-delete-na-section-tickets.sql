-- Delete all WorkOrders whose Section is N/A (SectionId IS NULL).
-- Section is a mandatory taxonomy field; these are pre-taxonomy seed/demo/test
-- tickets created before WorkOrder.SectionId existed. Deletion is dependency-safe:
-- grandchildren first, then children (FK-backed + legacy logical no-FK), then the
-- WorkOrder row last. Backup/archive tables are deliberately untouched.
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
SET NOCOUNT ON;

DECLARE @ids TABLE (id BIGINT PRIMARY KEY);
INSERT INTO @ids (id) SELECT WORKORDERID FROM dbo.WorkOrder WHERE SectionId IS NULL;

DECLARE @n INT = (SELECT COUNT(*) FROM @ids);
PRINT CONCAT('WorkOrders with Section = N/A to delete: ', @n);

-- 1) Grandchildren -----------------------------------------------------------
-- Finance task attachments (FK TaskId -> Finance_TicketTasks); reach via parent task's ParentWorkOrderId.
DELETE FROM dbo.Finance_TaskAttachments
 WHERE TaskId IN (SELECT TaskId FROM dbo.Finance_TicketTasks WHERE ParentWorkOrderId IN (SELECT id FROM @ids));
-- Conversation attachments (logical WoId -> WO_Conversation.Id); reach via parent conversation's WOID.
DELETE FROM dbo.WO_Conversation_Attachment
 WHERE WoId IN (SELECT Id FROM dbo.WO_Conversation WHERE WOID IN (SELECT id FROM @ids));

-- 2) Direct children of the grandparents -------------------------------------
DELETE FROM dbo.Finance_TicketTasks WHERE ParentWorkOrderId IN (SELECT id FROM @ids);
DELETE FROM dbo.WO_Conversation     WHERE WOID            IN (SELECT id FROM @ids);

-- 3) FK-backed history children of WorkOrder ---------------------------------
DELETE FROM dbo.WorkOrder_OnHoldHistory WHERE WorkOrderId IN (SELECT id FROM @ids);
DELETE FROM dbo.WorkOrder_ReopenHistory WHERE WorkOrderId IN (SELECT id FROM @ids);
DELETE FROM dbo.WorkOrder_UpdateHistory WHERE WorkOrderId IN (SELECT id FROM @ids);

-- 4) Legacy logical (no-FK) children keyed on WOID (bigint) ------------------
DELETE FROM dbo.WO_approvals       WHERE WOID IN (SELECT id FROM @ids);
DELETE FROM dbo.WO_update_history  WHERE WOID IN (SELECT id FROM @ids);
DELETE FROM dbo.WO_onhold_history  WHERE WOID IN (SELECT id FROM @ids);
DELETE FROM dbo.Wo_reopen_history  WHERE WOID IN (SELECT id FROM @ids);
DELETE FROM dbo.Workorder_notes    WHERE WOID IN (SELECT id FROM @ids);
DELETE FROM dbo.TaskDetails        WHERE WOID IN (SELECT id FROM @ids);
DELETE FROM dbo.SD_AssetList_CheckList   WHERE WOID IN (SELECT id FROM @ids);
DELETE FROM dbo.SD_Meetingroom_checklist WHERE WOID IN (SELECT id FROM @ids);

-- 5) WO_Attachments.WOID is VARCHAR; TRY_CAST avoids a conversion error on any non-numeric rows.
DELETE FROM dbo.WO_Attachments WHERE TRY_CAST(WOID AS BIGINT) IN (SELECT id FROM @ids);

-- 6) Logical children keyed on the WORKORDERID / WorkorderID spelling variants
DELETE FROM dbo.WorkOrder_stage_wise            WHERE WorkorderID IN (SELECT id FROM @ids);
DELETE FROM dbo.WorkOrder_duedate_flag          WHERE WORKORDERID IN (SELECT id FROM @ids);
DELETE FROM dbo.WorkOrder_Update_History        WHERE WORKORDERID IN (SELECT id FROM @ids);
DELETE FROM dbo.SLA_workorder_notification_history WHERE WORKORDERID IN (SELECT id FROM @ids);
DELETE FROM dbo.Support_Feedback                WHERE workorderid IN (SELECT id FROM @ids);

-- 7) Weak KB back-reference: null the link rather than deleting the article.
UPDATE dbo.Knowledge_Issues SET REF_WORKORDERID = NULL WHERE REF_WORKORDERID IN (SELECT id FROM @ids);

-- 8) Finally the parent ------------------------------------------------------
DELETE FROM dbo.WorkOrder WHERE WORKORDERID IN (SELECT id FROM @ids);

DECLARE @remaining INT = (SELECT COUNT(*) FROM dbo.WorkOrder WHERE SectionId IS NULL);
PRINT CONCAT('Remaining WorkOrders with Section = N/A: ', @remaining);
