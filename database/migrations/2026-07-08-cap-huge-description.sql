/* =============================================================================
   2026-07-08  Stop the ticket detail page crashing on huge email descriptions
   -----------------------------------------------------------------------------
   Vendor emails ingested with inline base64 images produce DESCRIPTION blobs of
   2-44 MB (2,405 tickets are >= 1 MB). The detail pages render the WHOLE thing via
   dangerouslySetInnerHTML after a DOMParser sanitize, which freezes/crashes the
   browser tab (reported on /unassigned/125313, desc = 2.26 MB).

   Immediate server-side mitigation (no frontend deploy needed): the shared
   usp_WorkOrder_GetDescription now CAPS oversized Description/Resolution to the
   first ~120k chars (the latest message text sits at the top of a reply email) plus
   a visible trim note. Normal-sized content is unaffected. The proper fix (strip
   inline base64 images while keeping all text) is a follow-up in the app layer.
   ============================================================================= */
SET NOCOUNT ON;
GO

CREATE OR ALTER PROCEDURE dbo.usp_WorkOrder_GetDescription
    @WorkOrderId BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
    DECLARE @raw NVARCHAR(MAX), @res NVARCHAR(MAX);
    SELECT @raw = COALESCE(w.DESCRIPTION, (SELECT lo.DESCRIPTION FROM FSS_ServiceDesk.dbo.WorkOrder lo WHERE lo.WORKORDERID = w.WORKORDERID)),
           @res = COALESCE(w.RESOLUTION,  (SELECT lo.Resolution  FROM FSS_ServiceDesk.dbo.WorkOrder lo WHERE lo.WORKORDERID = w.WORKORDERID))
    FROM dbo.vw_WorkOrder_All w
    WHERE w.WORKORDERID = @WorkOrderId;

    DECLARE @cap INT = 120000, @limit INT = 400000;
    SELECT
        CASE WHEN @raw IS NOT NULL AND LEN(@raw) > @limit
             THEN LEFT(@raw, @cap) + N'<hr/><p style="color:#888;font-size:12px;">[Large email trimmed for display to prevent the page from crashing — download the attachments or open the original email for the full content.]</p>'
             ELSE @raw END AS Description,
        CASE WHEN @res IS NOT NULL AND LEN(@res) > @limit
             THEN LEFT(@res, @cap) + N'<hr/><p style="color:#888;font-size:12px;">[Large content trimmed for display.]</p>'
             ELSE @res END AS Resolution;
END
GO
