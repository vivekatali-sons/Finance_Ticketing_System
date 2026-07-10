/* =============================================================================
   2026-07-07  HARD go-live floor on outbound email.
   The outbox sender must ONLY send emails for NEW tickets created at/after the
   go-live moment (2026-07-07 13:00 local). This permanently blocks emails for:
   old-system tickets, June/pilot BULK-TEST tickets (also 2026-numbered), this-
   morning's pre-go-live test tickets, and purged tickets. A queued email whose
   ticket was created before the floor (or whose ticket no longer exists) is never
   fetched -> never sent.
   ============================================================================= */
CREATE OR ALTER PROCEDURE dbo.usp_FinanceOutbox_FetchPending
    @batchSize INT = 25
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @goLive DATETIME = '2026-07-07T13:00:00';   -- go-live cutoff (local server time)
    ;WITH claimed AS (
        SELECT TOP (@batchSize) ob.*
        FROM dbo.Finance_EmailOutbox ob WITH (ROWLOCK, READPAST, UPDLOCK)
        WHERE ob.status = 'queued'
          AND EXISTS (                       -- only for a NEW ticket created at/after go-live...
              SELECT 1 FROM dbo.WorkOrder w
              WHERE w.WORKORDERID = ob.workOrderId
                AND w.CREATEDTIME >= @goLive
                -- ...and never a stale creation/assignment notice for an already-terminal ticket
                AND NOT (w.STATUSID IN (3,4,602) AND ob.mode IN ('ack','TicketCreated','TicketAssigned')))
        ORDER BY ob.id ASC
    )
    UPDATE claimed
        SET status = 'sending', updatedAt = SYSUTCDATETIME()
    OUTPUT inserted.id, inserted.workOrderId, inserted.mode, inserted.toEmail,
           inserted.ccEmail, inserted.bccEmail, inserted.subject, inserted.htmlBody,
           inserted.inReplyTo, inserted.retryCount, inserted.attachmentIds;
END
GO
