/* 2026-07-01  Enrich usp_ContractTracking_List: Section, BusinessUnit, and taxonomy Category/SubCategory (no blank cols). */
/* =============================================================================
   2026-07-01  usp_ContractTracking_List + @BusinessUnitIds (CSV) scope
   -----------------------------------------------------------------------------
   Adds an optional Business-Unit filter so Reports can be restricted to a user's
   role BUs (Business Partner roles). NULL/empty => unrestricted (unchanged).
   ============================================================================= */
CREATE OR ALTER PROCEDURE [dbo].[usp_ContractTracking_List]
    @TechnicianId BIGINT = NULL,
    @ContractStatus NVARCHAR(50) = NULL,
    @SearchTerm NVARCHAR(200) = NULL,
    @CreatedDateFrom DATETIME = NULL,
    @CreatedDateTo DATETIME = NULL,
    @BusinessUnitIds NVARCHAR(MAX) = NULL,
    @Page INT = 1,
    @PageSize INT = 50,
    @TotalCount INT = NULL OUTPUT,
    @InProgressCount INT = NULL OUTPUT,
    @OnHoldCount INT = NULL OUTPUT,
    @ResolvedCount INT = NULL OUTPUT,
    @OverdueCount INT = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Offset INT = (@Page - 1) * @PageSize;

    -- One pass for the paginated total + the KPI breakdown (same filter set).
    SELECT @TotalCount = COUNT(*),
        @InProgressCount = SUM(CASE WHEN s.STATUSNAME = 'In Progress' THEN 1 ELSE 0 END),
        @OnHoldCount     = SUM(CASE WHEN s.STATUSNAME IN ('On Hold','Onhold') THEN 1 ELSE 0 END),
        @ResolvedCount   = SUM(CASE WHEN s.STATUSNAME IN ('Resolved','Completed') THEN 1 ELSE 0 END),
        @OverdueCount    = SUM(CASE WHEN w.DUEBYTIME IS NOT NULL AND w.DUEBYTIME < GETDATE() AND s.ISPENDING = 1 THEN 1 ELSE 0 END)
    FROM dbo.vw_WorkOrder_All w
    INNER JOIN dbo.StatusDefinition s ON w.STATUSID = s.STATUSID
    WHERE (@TechnicianId IS NULL OR w.TECHNICIANID = @TechnicianId)
      AND (@ContractStatus IS NULL OR s.STATUSNAME = @ContractStatus)
      AND (@SearchTerm IS NULL OR w.TITLE LIKE '%' + @SearchTerm + '%' OR TRY_CAST(@SearchTerm AS BIGINT) = w.WORKORDERID)
      AND (@CreatedDateFrom IS NULL OR w.CREATEDTIME >= @CreatedDateFrom)
      AND (@CreatedDateTo IS NULL OR w.CREATEDTIME < DATEADD(DAY,1,@CreatedDateTo))
      AND (@BusinessUnitIds IS NULL OR LEN(LTRIM(RTRIM(@BusinessUnitIds))) = 0
           OR w.BusinessUnitId IN (SELECT TRY_CONVERT(BIGINT, value) FROM STRING_SPLIT(@BusinessUnitIds, ',')));

    SELECT
        w.WORKORDERID AS WorkOrderId,
        w.TITLE AS Title,
        ISNULL(r.Full_Name, '') AS RequesterName,
        w.CREATEDTIME AS CreatedDate,
        w.DUEBYTIME AS DueDate,
        s.STATUSNAME AS TicketStatus,
        ISNULL(p.PRIORITYNAME, '') AS Priority,
        ISNULL(sec.Code, N'') AS Section,
        ISNULL(bu.BUCode, N'') AS BusinessUnit,
        COALESCE(NULLIF(c.CATEGORYNAME, N''), ft.MainCatName, N'') AS Category,
        ISNULL(ft.SubCatName, N'') AS SubCategory,
        ISNULL(t.TECHNICIAN_NAME, '') AS TechnicianName,
        w.TECHNICIANID AS TechnicianId,
        (SELECT MIN(Created_On) FROM dbo.WO_Conversation WHERE WOID = w.WORKORDERID) AS FirstActionDate,
        CASE
            WHEN (SELECT MIN(Created_On) FROM dbo.WO_Conversation WHERE WOID = w.WORKORDERID) IS NOT NULL
            THEN CAST(DATEDIFF(HOUR, w.CREATEDTIME, (SELECT MIN(Created_On) FROM dbo.WO_Conversation WHERE WOID = w.WORKORDERID)) AS FLOAT) / 24.0
            ELSE NULL
        END AS ResponseTimeDays,
        (SELECT MAX(Created_On) FROM dbo.WO_Conversation WHERE WOID = w.WORKORDERID) AS LastActionDate,
        w.COMPLETEDTIME AS DateClosed,
        CASE
            WHEN w.COMPLETEDTIME IS NOT NULL
            THEN CAST(DATEDIFF(HOUR, w.CREATEDTIME, w.COMPLETEDTIME) AS FLOAT) / 24.0
            ELSE NULL
        END AS ResolutionTimeDays,
        w.RESOLUTION AS InternalNotes,
        CAST(NULL AS NVARCHAR(MAX)) AS ReviewComments,
        CASE WHEN w.DUEBYTIME IS NOT NULL AND w.DUEBYTIME < GETDATE() AND s.ISPENDING = 1 THEN 1 ELSE 0 END AS IsOverdue
    FROM dbo.vw_WorkOrder_All w
    INNER JOIN dbo.StatusDefinition s ON w.STATUSID = s.STATUSID
    LEFT JOIN dbo.Requester r ON w.REQUESTERID = r.RequesterId
    LEFT JOIN dbo.PriorityDefinition p ON w.PRIORITYID = p.PRIORITYID
    LEFT JOIN dbo.CategoryDefinition c ON w.CATEGORYID = c.CATEGORYID
    LEFT JOIN dbo.Technicians t ON w.TECHNICIANID = t.TECHNICIANID
    LEFT JOIN dbo.Finance_Section sec ON w.SectionId = sec.SectionId
    LEFT JOIN dbo.BusinessUnitDefinition bu ON w.BusinessUnitId = bu.BusinessUnitId
    LEFT JOIN dbo.Finance_Taxonomy ft ON w.FinanceTaxonomyId = ft.TaxonomyId
    WHERE (@TechnicianId IS NULL OR w.TECHNICIANID = @TechnicianId)
      AND (@ContractStatus IS NULL OR s.STATUSNAME = @ContractStatus)
      AND (@SearchTerm IS NULL OR w.TITLE LIKE '%' + @SearchTerm + '%' OR TRY_CAST(@SearchTerm AS BIGINT) = w.WORKORDERID)
      AND (@CreatedDateFrom IS NULL OR w.CREATEDTIME >= @CreatedDateFrom)
      AND (@CreatedDateTo IS NULL OR w.CREATEDTIME < DATEADD(DAY,1,@CreatedDateTo))
      AND (@BusinessUnitIds IS NULL OR LEN(LTRIM(RTRIM(@BusinessUnitIds))) = 0
           OR w.BusinessUnitId IN (SELECT TRY_CONVERT(BIGINT, value) FROM STRING_SPLIT(@BusinessUnitIds, ',')))
    ORDER BY w.CREATEDTIME DESC
    OFFSET @Offset ROWS FETCH NEXT @PageSize ROWS ONLY;
END

GO
