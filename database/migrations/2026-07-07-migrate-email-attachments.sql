/* =============================================================================
   2026-07-07  Migrate original-email attachments for the delta tickets
   -----------------------------------------------------------------------------
   The 06-27 / 07-07 catch-up copied WO_Conversation_Attachment (reply attachments)
   but NOT the tables that hold the ORIGINAL inbound-email attachments:
     WorkOrder.Email_requestid -> EWS_received_emails.SLNO -> SDeskAttachment.Email_id
   So Sp_get_attchment_list (which reads exactly that join) found nothing, and the
   ticket-level Attachments card was empty for migrated email tickets (e.g. the
   "recon" file on #125346 - 8 inline sig images + 1 real non-inline doc, none in V2).

   This copies the EWS parent rows + the REAL (non-inline) SDeskAttachment rows for
   the migrated (MIG_DeltaSet) tickets. Inline signature images are skipped (the SP
   excludes them and the email body already renders them). Preserves SLNO/ATTACHMENTID
   via IDENTITY_INSERT; idempotent (NOT EXISTS). Makes attachments LIST; downloading a
   file still needs it present under Finance_AttachmentRoot (~/fileattachment/Request/<id>/).
   ============================================================================= */
SET NOCOUNT ON;
GO

-- 1. EWS_received_emails parent rows (one per inbound email of a delta ticket)
SET IDENTITY_INSERT FSS_ServiceDesk_V2.dbo.EWS_received_emails ON;
INSERT INTO FSS_ServiceDesk_V2.dbo.EWS_received_emails
      (SLNO, Email_from, Email_subject, Email_body, Email_received_on, Is_ticket_created, message_ews_id)
SELECT e.SLNO, e.Email_from, e.Email_subject, e.Email_body, e.Email_received_on, e.Is_ticket_created, e.message_ews_id
FROM FSS_ServiceDesk.dbo.EWS_received_emails e
WHERE e.SLNO IN (
        SELECT w.Email_requestid
        FROM FSS_ServiceDesk_V2.dbo.WorkOrder w
        JOIN FSS_ServiceDesk_V2.dbo.MIG_DeltaSet ds ON ds.WORKORDERID = w.WORKORDERID
        WHERE w.Email_requestid > 0)
  AND NOT EXISTS (SELECT 1 FROM FSS_ServiceDesk_V2.dbo.EWS_received_emails n WHERE n.SLNO = e.SLNO);
SET IDENTITY_INSERT FSS_ServiceDesk_V2.dbo.EWS_received_emails OFF;
DELETE FROM FSS_ServiceDesk_V2.dbo.MIG_Log WHERE Step='email-att-ews';
INSERT FSS_ServiceDesk_V2.dbo.MIG_Log(Step,Cnt)
SELECT 'email-att-ews', COUNT(*) FROM FSS_ServiceDesk_V2.dbo.EWS_received_emails e
WHERE EXISTS (SELECT 1 FROM FSS_ServiceDesk_V2.dbo.WorkOrder w JOIN FSS_ServiceDesk_V2.dbo.MIG_DeltaSet ds ON ds.WORKORDERID=w.WORKORDERID WHERE w.Email_requestid=e.SLNO);
GO

-- 2. SDeskAttachment REAL (non-inline) rows for those emails
SET IDENTITY_INSERT FSS_ServiceDesk_V2.dbo.SDeskAttachment ON;
INSERT INTO FSS_ServiceDesk_V2.dbo.SDeskAttachment
      (ATTACHMENTID, ATTACHMENTNAME, ATTACHMENTPATH, ATTACHMENTSIZE, DESCRIPTION, ISDELETED, Email_id, isInline)
SELECT a.ATTACHMENTID, a.ATTACHMENTNAME, a.ATTACHMENTPATH, a.ATTACHMENTSIZE, a.DESCRIPTION, a.ISDELETED, a.Email_id, a.isInline
FROM FSS_ServiceDesk.dbo.SDeskAttachment a
WHERE ISNULL(a.isInline,0) = 0
  AND a.Email_id IN (
        SELECT w.Email_requestid
        FROM FSS_ServiceDesk_V2.dbo.WorkOrder w
        JOIN FSS_ServiceDesk_V2.dbo.MIG_DeltaSet ds ON ds.WORKORDERID = w.WORKORDERID
        WHERE w.Email_requestid > 0)
  AND NOT EXISTS (SELECT 1 FROM FSS_ServiceDesk_V2.dbo.SDeskAttachment n WHERE n.ATTACHMENTID = a.ATTACHMENTID);
SET IDENTITY_INSERT FSS_ServiceDesk_V2.dbo.SDeskAttachment OFF;
DELETE FROM FSS_ServiceDesk_V2.dbo.MIG_Log WHERE Step='email-att-sdesk';
INSERT FSS_ServiceDesk_V2.dbo.MIG_Log(Step,Cnt)
SELECT 'email-att-sdesk', COUNT(*) FROM FSS_ServiceDesk_V2.dbo.SDeskAttachment a
WHERE ISNULL(a.isInline,0)=0 AND a.Email_id IN (SELECT w.Email_requestid FROM FSS_ServiceDesk_V2.dbo.WorkOrder w JOIN FSS_ServiceDesk_V2.dbo.MIG_DeltaSet ds ON ds.WORKORDERID=w.WORKORDERID WHERE w.Email_requestid>0);
GO
