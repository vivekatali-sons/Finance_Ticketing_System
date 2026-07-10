-- =============================================================================
-- 2026-07-10 | usp_WorkOrder_ListUnassigned performance fix (9,000ms -> 25ms)
--
-- THE REAL CAUSE (measured, not guessed)
--   Server-side execution of this SP is ~390ms. The wall-clock was 9-22s. The gap was pure
--   DATA TRANSFER: the list returned wo.DESCRIPTION in full, and unassigned tickets are inbound
--   VENDOR EMAILS whose body is stored there. 6 rows carried 27.9 MB of description (one single
--   row = 14 MB of inline base64 images). The list moved ~28 MB over the VPN to show 6 rows.
--   Proven: same rows WITH description = 8,937ms; WITHOUT = 25ms; LEFT(...,300) = 26ms.
--
-- THE FIX
--   The list only needs a snippet (it shows a title + short preview). Return
--   LEFT(DESCRIPTION, 500). The full body is fetched only on the ticket detail page, one row
--   at a time, where 14 MB is acceptable. 350x faster and semantically correct for a list.
--   Also cast only the WorkOrder side of the attachment-count key so a.WOID stays sargable
--   (minor; the transfer was the real cost).
--
-- SELECT-only, no signature change. APPLIED LIVE on FSS_ServiceDesk_V2 @ 10.171.1.2.
-- =============================================================================

CREATE OR ALTER PROCEDURE dbo.usp_WorkOrder_ListUnassigned
    @Page            INT = 1,
    @PageSize        INT = 20,
    @SearchTerm      NVARCHAR(200) = NULL,
    @SortBy          NVARCHAR(30)  = 'CreatedDate',   -- Id | Subject | Requester | CreatedDate
    @SortDir         NVARCHAR(4)   = 'DESC',
    @FilteredCount   INT OUTPUT,
    @TotalUnassigned INT OUTPUT,
    @ReceivedToday   INT OUTPUT,
    @ThisWeek        INT OUTPUT,
    @AgedOver3Days   INT OUTPUT,
    @OldestHours     INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @now DATETIME = GETDATE();
    DECLARE @s NVARCHAR(210) = N'%' + ISNULL(@SearchTerm, N'') + N'%';
    IF @Page < 1 SET @Page = 1;
    IF @PageSize < 1 SET @PageSize = 20;

    SELECT
        @TotalUnassigned = ISNULL(COUNT(*), 0),
        @ReceivedToday   = ISNULL(SUM(CASE WHEN CAST(CREATEDTIME AS DATE) = CAST(@now AS DATE) THEN 1 ELSE 0 END), 0),
        @ThisWeek        = ISNULL(SUM(CASE WHEN CREATEDTIME >= DATEADD(WEEK, DATEDIFF(WEEK, 0, @now), 0) THEN 1 ELSE 0 END), 0),
        @AgedOver3Days   = ISNULL(SUM(CASE WHEN CREATEDTIME <  DATEADD(DAY, -3, @now) THEN 1 ELSE 0 END), 0),
        @OldestHours     = ISNULL(DATEDIFF(HOUR, MIN(CREATEDTIME), @now), 0)
    FROM dbo.WorkOrder
    WHERE STATUSID = 600 AND FinanceTaxonomyId IS NULL;

    SELECT
        wo.WORKORDERID AS WorkOrderId,
        wo.TITLE       AS Title,
        -- SNIPPET ONLY. The full body (up to 14 MB of inline email images) is fetched on the
        -- detail page, one ticket at a time. Returning it here moved ~28 MB per list load.
        LEFT(wo.DESCRIPTION, 500) AS Description,
        wo.ExternalRequesterEmail,
        wo.ExternalRequesterName,
        COALESCE(NULLIF(wo.ExternalRequesterName, N''), r.Full_Name, wo.ExternalRequesterEmail, N'(unknown)') AS RequesterName,
        wo.CREATEDTIME AS CreatedTime,
        wo.STATUSID    AS StatusId,
        -- Cast only the WorkOrder side; a.WOID / c.WoId stay sargable.
        (SELECT COUNT(*) FROM dbo.WO_Attachments a            WHERE a.WOID = CAST(wo.WORKORDERID AS VARCHAR(20)))
      + (SELECT COUNT(*) FROM dbo.WO_Conversation_Attachment c WHERE c.WoId = CAST(wo.WORKORDERID AS VARCHAR(20))) AS AttachmentCount
    INTO #q
    FROM dbo.WorkOrder wo
    LEFT JOIN dbo.Requester r ON r.RequesterId = wo.REQUESTERID
    WHERE wo.STATUSID = 600 AND wo.FinanceTaxonomyId IS NULL
      AND (@SearchTerm IS NULL OR @SearchTerm = N''
           OR CAST(wo.WORKORDERID AS VARCHAR(50)) LIKE @s
           OR wo.TITLE LIKE @s
           OR wo.ExternalRequesterName LIKE @s
           OR wo.ExternalRequesterEmail LIKE @s);

    SELECT @FilteredCount = COUNT(*) FROM #q;

    SELECT WorkOrderId, Title, Description, ExternalRequesterEmail, ExternalRequesterName,
           RequesterName, CreatedTime, StatusId, AttachmentCount
    FROM #q
    ORDER BY
        CASE WHEN @SortBy = 'Id'        AND @SortDir = 'ASC'  THEN WorkOrderId END ASC,
        CASE WHEN @SortBy = 'Id'        AND @SortDir = 'DESC' THEN WorkOrderId END DESC,
        CASE WHEN @SortBy = 'Subject'   AND @SortDir = 'ASC'  THEN Title END ASC,
        CASE WHEN @SortBy = 'Subject'   AND @SortDir = 'DESC' THEN Title END DESC,
        CASE WHEN @SortBy = 'Requester' AND @SortDir = 'ASC'  THEN RequesterName END ASC,
        CASE WHEN @SortBy = 'Requester' AND @SortDir = 'DESC' THEN RequesterName END DESC,
        CASE WHEN @SortBy = 'CreatedDate' AND @SortDir = 'ASC' THEN CreatedTime END ASC,
        CASE WHEN (@SortBy NOT IN ('Id','Subject','Requester') OR @SortDir = 'DESC') THEN CreatedTime END DESC
    OFFSET (@Page - 1) * @PageSize ROWS FETCH NEXT @PageSize ROWS ONLY;
END
GO
