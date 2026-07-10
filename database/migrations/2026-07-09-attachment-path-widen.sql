/* =============================================================================
   2026-07-09  Create-ticket 500 when attaching a file with a long name
   -----------------------------------------------------------------------------
   BUG: raising a ticket with an attachment whose name was long (e.g. a forwarded
   Outlook .msg like "RE_Invoice_Rejected_-_Ali_Sons_Oil_Field_supplies_-_ADVANCE_
   PAYMENT_-_20_-_OPTIONAL_SCOPE.msg") returned "An internal server error occurred".

   ROOT CAUSE: WO_Attachments.Attachment_Path was nvarchar(100). The stored name is
   "{workorderid}_{filename}" (= 104 chars for the file above; longest that ever fit
   was 98), so the INSERT threw "String or binary data would be truncated" -> HTTP 500.

   FIX (applied LIVE to PROD, safe widening, no data loss | existing max was 98):
     ALTER TABLE dbo.WO_Attachments ALTER COLUMN Attachment_Path nvarchar(255) NULL;

   Verified: usp_Attachment_Insert with the 104-char name now succeeds.

   PAIRED CODE GUARD (in the 2026-07-09 deploy, belt-and-suspenders):
   - Backend WorkOrderController: SanitizeFileName base cap 120 -> 100, and the stored
     name is now passed through CapStoredName(..., 180) so "{id}_{name}" can never
     overflow the column or the server filesystem path again.
   - Frontend TicketCreatePage: client filename cap 120 -> 100; allowed types widened to
     match the backend; drop area now supports drag-and-drop and paste (Ctrl+V) screenshots.
   ============================================================================= */
ALTER TABLE dbo.WO_Attachments ALTER COLUMN Attachment_Path nvarchar(255) NULL;
GO
