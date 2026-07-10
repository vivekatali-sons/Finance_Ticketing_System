-- ============================================================================
-- 2026-06-26  Unassigned triage view v2: the dedicated Unassigned page's data SPs.
--   usp_WorkOrder_ListUnassigned  - paginated + searchable + sortable list of
--       status-600 vendor tickets + KPI counts (Total / Received today / This week
--       / Aged>3d / oldest age).
--   usp_WorkOrder_EditUnassigned  - edit a vendor ticket's subject + requester.
--   usp_WorkOrder_CancelUnassigned- cancel (dismiss) a vendor ticket (status 602).
-- Idempotent (CREATE OR ALTER).
-- ============================================================================
GO
CREATE OR ALTER PROCEDURE dbo.usp_WorkOrder_ListUnassigned
    @Page            INT = 1,
    @PageSize        INT = 20,
    @SearchTerm      NVARCHAR(200) = NULL,
    @SortBy          NVARCHAR(30)  = 'CreatedDate',   -- Id | Subject | Requester | CreatedDate
    @SortDir         NVARCHAR(4)   = 'DESC',
    @FilteredCount   INT OUTPUT,                       -- count after search (for pagination)
    @TotalUnassigned INT OUTPUT,                       -- KPI: whole queue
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

    -- KPIs over the FULL unassigned queue (unfiltered by search).
    -- ISNULL guards: SUM(...) over an EMPTY queue returns NULL, which would crash
    -- the caller reading the output param into a non-nullable int.
    SELECT
        @TotalUnassigned = ISNULL(COUNT(*), 0),
        @ReceivedToday   = ISNULL(SUM(CASE WHEN CAST(CREATEDTIME AS DATE) = CAST(@now AS DATE) THEN 1 ELSE 0 END), 0),
        @ThisWeek        = ISNULL(SUM(CASE WHEN CREATEDTIME >= DATEADD(WEEK, DATEDIFF(WEEK, 0, @now), 0) THEN 1 ELSE 0 END), 0),
        @AgedOver3Days   = ISNULL(SUM(CASE WHEN CREATEDTIME <  DATEADD(DAY, -3, @now) THEN 1 ELSE 0 END), 0),
        @OldestHours     = ISNULL(DATEDIFF(HOUR, MIN(CREATEDTIME), @now), 0)
    FROM dbo.WorkOrder
    WHERE STATUSID = 600 AND FinanceTaxonomyId IS NULL;

    -- Filtered working set into a temp table (avoids duplicating the query).
    SELECT
        wo.WORKORDERID AS WorkOrderId,
        wo.TITLE       AS Title,
        wo.DESCRIPTION AS Description,
        wo.ExternalRequesterEmail,
        wo.ExternalRequesterName,
        COALESCE(NULLIF(wo.ExternalRequesterName, N''), r.Full_Name, wo.ExternalRequesterEmail, N'(unknown)') AS RequesterName,
        wo.CREATEDTIME AS CreatedTime,
        wo.STATUSID    AS StatusId,
        (SELECT COUNT(*) FROM dbo.WO_Attachments a            WHERE CAST(a.WOID  AS VARCHAR(50)) = CAST(wo.WORKORDERID AS VARCHAR(50)))
      + (SELECT COUNT(*) FROM dbo.WO_Conversation_Attachment c WHERE CAST(c.WoId AS VARCHAR(50)) = CAST(wo.WORKORDERID AS VARCHAR(50))) AS AttachmentCount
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
CREATE OR ALTER PROCEDURE dbo.usp_WorkOrder_EditUnassigned
    @WorkOrderId            BIGINT,
    @Title                  NVARCHAR(1000) = NULL,
    @ExternalRequesterName  NVARCHAR(320)  = NULL,
    @ExternalRequesterEmail NVARCHAR(320)  = NULL,
    @ActorUserId            BIGINT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM dbo.WorkOrder WHERE WORKORDERID = @WorkOrderId AND STATUSID = 600)
        THROW 50070, 'Ticket is not an unassigned vendor ticket.', 1;
    UPDATE dbo.WorkOrder
       SET TITLE                  = LEFT(COALESCE(NULLIF(@Title, N''), TITLE), 1000),
           ExternalRequesterName  = COALESCE(@ExternalRequesterName, ExternalRequesterName),
           ExternalRequesterEmail = COALESCE(@ExternalRequesterEmail, ExternalRequesterEmail),
           MODIFIEDBY = CONVERT(VARCHAR(50), @ActorUserId), MODIFIEDTIME = GETDATE()
     WHERE WORKORDERID = @WorkOrderId;
    INSERT INTO dbo.WO_update_history (WOID, Field_name, Old_value, New_nValue, Updated_by, Updated_on)
    VALUES (@WorkOrderId, N'Edited', N'', N'Unassigned ticket subject / requester edited', @ActorUserId, GETDATE());
    SELECT @@ROWCOUNT AS RowsAffected;
END
GO
CREATE OR ALTER PROCEDURE dbo.usp_WorkOrder_CancelUnassigned
    @WorkOrderId BIGINT,
    @Reason      NVARCHAR(500) = NULL,
    @ActorUserId BIGINT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM dbo.WorkOrder WHERE WORKORDERID = @WorkOrderId AND STATUSID = 600)
        THROW 50071, 'Ticket is not an unassigned vendor ticket.', 1;
    UPDATE dbo.WorkOrder
       SET STATUSID = 602, CancelledReason = @Reason,   -- 602 = Cancelled
           MODIFIEDBY = CONVERT(VARCHAR(50), @ActorUserId), MODIFIEDTIME = GETDATE()
     WHERE WORKORDERID = @WorkOrderId;
    INSERT INTO dbo.WO_update_history (WOID, Field_name, Old_value, New_nValue, Updated_by, Updated_on)
    VALUES (@WorkOrderId, N'Status', N'Unassigned', N'Cancelled' + ISNULL(N': ' + @Reason, N''), @ActorUserId, GETDATE());
    SELECT @@ROWCOUNT AS RowsAffected;
END
GO
