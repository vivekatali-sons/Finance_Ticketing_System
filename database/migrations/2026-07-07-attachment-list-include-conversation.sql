/* =============================================================================
   2026-07-07  Fix: ticket-level Attachments card shows conversation/email attachments
   -----------------------------------------------------------------------------
   Sp_get_attchment_list (@Con_Id = 0 = ticket-level) previously read ONLY the
   legacy EWS/SDesk tables, WO_Attachments (manual uploads), and Legacy_WO_Attachments.
   It never read WO_Conversation_Attachment, where migrated vendor-email attachments
   (35k+ rows) and inbound reply attachments actually live -> so the Attachments card
   on the ticket detail page showed nothing for unassigned/migrated email tickets,
   even though the files exist (they were only visible inside a specific conversation).

   This adds a UNION so the ticket-level list also includes every WO_Conversation_Attachment
   for the ticket. Additive + idempotent (CREATE OR ALTER). Download still resolves the
   path via Finance_AttachmentRoot, same as the per-conversation view.

   NOTE: poller inbound attachments land in Finance_EmailInboundAttachment as base64
   content (no file path), so they are NOT unioned here (they'd have no downloadable
   path). That path needs a separate base64-serve fix before the poller goes live.
   ============================================================================= */
CREATE OR ALTER PROCEDURE [dbo].[Sp_get_attchment_list] (@Woid as bigint, @Con_Id as bigint = 0)
as
begin
 if(@Con_Id <> 0)
  begin
   Select replace(Original_Path,convert(varchar(1000),@Woid)+'_','') as ATTACHMENTNAME,isnull(Attachment_Path,'') as ATTACHMENTPATH, '' ATTACHMENTSIZE
   from WO_Conversation_Attachment c
   where isnull(Attachment_Path,'')<>'' and c.Conversation_Id = @Con_Id
  end
 else
  begin
   Select EA.ATTACHMENTNAME,EA.ATTACHMENTPATH,Convert(varchar(1000),(isnull(EA.ATTACHMENTSIZE,0)/1024)) + ' KB' AS ATTACHMENTSIZE
   from dbo.vw_WorkOrder_All W inner join EWS_received_emails E on (W.Email_requestid=SLNO)
   Inner join SDeskAttachment EA on (EA.Email_id=E.SLNO)
   where isnull(isInline,0)=0 and W.WORKORDERID=@Woid

   Union all
   Select replace(Original_Name,convert(varchar(1000),@Woid)+'_',''),'~/req_attachments/' + isnull(Attachment_Path,'') ,'' ATTACHMENTSIZE
   from WO_Attachments
   where isnull(Attachment_Path,'')<>'' and WOID=@Woid

   Union all
   Select replace(Original_Name,convert(varchar(1000),@Woid)+'_',''), isnull(Attachment_Path,''), '' ATTACHMENTSIZE
   from Legacy_WO_Attachments
   where isnull(Attachment_Path,'')<>'' and WOID=@Woid

   Union all   -- NEW: conversation / email attachments (migrated vendor emails + inbound replies), shown at ticket level
   Select replace(c.Original_Path,convert(varchar(1000),@Woid)+'_',''), isnull(c.Attachment_Path,''), '' ATTACHMENTSIZE
   from WO_Conversation_Attachment c
   where isnull(c.Attachment_Path,'')<>'' and c.WoId=@Woid
  end
End
