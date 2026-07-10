/* =============================================================================
   2026-07-07  Surface POLLER inbound email attachments on the ticket Attachments card
   -----------------------------------------------------------------------------
   The Graph poller stores inbound-email file attachments as base64 in
   dbo.Finance_EmailInboundAttachment (id, workOrderId, originalName, mimeType,
   sizeBytes, contentBase64) - NOT as a file path. Sp_get_attchment_list never read
   that table, so 40 poller-created (unassigned) tickets / 81 attachments were
   invisible (e.g. #2026-000280's "INTER EMIRATES SOA …xlsx"). This:
     1) adds usp_FinanceEmailInboundAttachment_Get so the download endpoint can serve
        the base64 content by id, and
     2) unions Finance_EmailInboundAttachment into the ticket-level (Con_Id=0) branch
        of Sp_get_attchment_list with a synthetic path `inbound://<id>` that the
        DownloadAttachment endpoint recognises.
   ============================================================================= */
SET NOCOUNT ON;
GO

CREATE OR ALTER PROCEDURE dbo.usp_FinanceEmailInboundAttachment_Get
    @id INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT TOP 1 originalName AS OriginalName, mimeType AS MimeType, contentBase64 AS ContentBase64
    FROM dbo.Finance_EmailInboundAttachment
    WHERE id = @id;
END
GO

/* -----------------------------------------------------------------------------
   Applied to PROD as a surgical union into the ticket-level (Con_Id=0) branch of
   Sp_get_attchment_list (inserted after the WO_Conversation_Attachment union):

       Union all   -- poller inbound email attachments (base64 in Finance_EmailInboundAttachment)
       Select ea.originalName, 'inbound://' + CAST(ea.id AS NVARCHAR(20)),
              CAST(ea.sizeBytes/1024 AS NVARCHAR(20)) + ' KB'
       from Finance_EmailInboundAttachment ea
       where ea.workOrderId = @Woid

   The backend DownloadAttachment endpoint recognises the `inbound://<id>` path and
   serves the decoded base64 via usp_FinanceEmailInboundAttachment_Get.
   ----------------------------------------------------------------------------- */
