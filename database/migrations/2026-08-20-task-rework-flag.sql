-- ============================================================================
-- #10 Reworked-task flag in reports
-- Finance team: "Tasks that were rejected, reworked, then approved must be
-- visible AS reworked in the task/approval report" — today a reworked-then-
-- approved task looks identical to a clean approval.
--
-- Adds two structured columns to Finance_TicketTasks:
--   WasReworked BIT  — 1 once the task was ever completed after a rejection
--   ReworkCount INT  — how many times it was resubmitted after a rejection
-- Sets them in usp_FinanceTask_Complete (the resubmit path already computes
-- @IsResubmit), backfills from existing 'Task Resubmitted' audit rows, and
-- surfaces both columns in usp_FinanceTask_Report and usp_FinanceApproval_History.
--
-- SP bodies below are reproduced from the LIVE prod definitions (which carry the
-- multi-select report filters that were applied directly to prod and never
-- checked in) plus the minimal rework additions. Idempotent. Apply in date order.
-- ============================================================================

------------------------------------------------------------------ columns (idempotent)
IF COL_LENGTH('dbo.Finance_TicketTasks','WasReworked') IS NULL
    ALTER TABLE dbo.Finance_TicketTasks ADD WasReworked BIT NOT NULL CONSTRAINT DF_FTT_WasReworked DEFAULT(0);
GO
IF COL_LENGTH('dbo.Finance_TicketTasks','ReworkCount') IS NULL
    ALTER TABLE dbo.Finance_TicketTasks ADD ReworkCount INT NOT NULL CONSTRAINT DF_FTT_ReworkCount DEFAULT(0);
GO

------------------------------------------------------------------ best-effort backfill
-- The resubmit audit event ('Task Resubmitted') has no TaskId, so match on the
-- parent ticket + the task title embedded in the message. Conservative: only
-- touches tasks that have at least one such event; leaves clean tasks at 0.
UPDATE t
SET t.WasReworked = 1, t.ReworkCount = x.cnt
FROM dbo.Finance_TicketTasks t
CROSS APPLY (
    SELECT COUNT(*) AS cnt
    FROM dbo.WO_update_history h
    WHERE h.WOID = t.ParentWorkOrderId
      AND h.Field_name = N'Task Resubmitted'
      AND h.New_nValue LIKE N'%"' + t.Title + N'"%'
) x
WHERE x.cnt > 0 AND t.WasReworked = 0;
GO

------------------------------------------------------------------ usp_FinanceTask_Complete (set the flag on resubmit)
CREATE OR ALTER PROCEDURE dbo.usp_FinanceTask_Complete
    @TaskId BIGINT, @UserId INT, @Remarks NVARCHAR(1000) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Assigned INT, @ReqAppr BIT, @Parent BIGINT, @Title NVARCHAR(500), @Status NVARCHAR(30), @FinTax BIGINT, @PriorApprStatus NVARCHAR(20), @AttReq BIT;
    SELECT @Assigned=AssignedToUserId, @ReqAppr=RequiresApproval, @Parent=ParentWorkOrderId, @Title=Title, @Status=Status, @FinTax=FinanceTaxonomyId, @PriorApprStatus=ApprovalStatus, @AttReq=ISNULL(AttachmentsRequired,0)
    FROM dbo.Finance_TicketTasks WHERE TaskId=@TaskId;
    IF @Assigned IS NULL THROW 50030,'Task not found.',1;
    IF @UserId <> @Assigned THROW 50032,'Only the assigned user can complete this task.',1;
    IF @Status IN (N'Completed', N'Cancelled') THROW 50034,'Task is already closed.',1;
    IF @AttReq = 1 AND NOT EXISTS (SELECT 1 FROM dbo.Finance_TaskAttachments WHERE TaskId=@TaskId)
        THROW 50036,'This task requires an attachment. Please upload the supporting document before completing it.',1;
    DECLARE @who NVARCHAR(200)=(SELECT FullName FROM dbo.Users WHERE UserId=@UserId);
    DECLARE @RemarkSuffix NVARCHAR(520) = ISNULL(N' | Remarks: ' + NULLIF(LTRIM(RTRIM(@Remarks)), N''), N'');
    DECLARE @IsResubmit BIT = CASE WHEN @PriorApprStatus = N'Rejected' THEN 1 ELSE 0 END;
    IF @ReqAppr=1
    BEGIN
        DECLARE @set TABLE (ApproverUserId INT PRIMARY KEY);
        INSERT INTO @set (ApproverUserId)
            SELECT ta.ApproverUserId FROM dbo.Finance_TaxonomyApprover ta WHERE ta.TaxonomyId=@FinTax AND ta.IsActive=1;
        IF NOT EXISTS (SELECT 1 FROM @set)
            INSERT INTO @set (ApproverUserId)
            SELECT sa.ApproverUserId FROM dbo.Finance_SectionApprover sa
            JOIN dbo.Finance_Taxonomy ft ON ft.SectionId=sa.SectionId
            WHERE ft.TaxonomyId=@FinTax AND sa.IsActive=1;
        IF NOT EXISTS (SELECT 1 FROM @set)
        BEGIN
            DECLARE @ahmad INT=(SELECT TOP 1 UserId FROM dbo.Users WHERE FullName=N'Ahmad Basil Salah Babaa' AND IsActive=1);
            DECLARE @jeanar INT=(SELECT TOP 1 UserId FROM dbo.Users WHERE FullName=N'Jeanar Malabanan Galicia' AND IsActive=1);
            DECLARE @fb INT = ISNULL(CASE WHEN @TaskId % 2 = 0 THEN @ahmad ELSE @jeanar END, ISNULL(@ahmad,@jeanar));
            IF @fb IS NOT NULL INSERT INTO @set (ApproverUserId) VALUES (@fb);
        END
        -- LEAVE-AWARE approver pick: prefer an active, not-on-leave approver; fall back to any
        -- set member only if every candidate is on leave (approval must never be left unrouted).
        DECLARE @today DATE = CAST(GETDATE() AS DATE);
        DECLARE @approver INT = (
            SELECT TOP 1 s.ApproverUserId FROM @set s
            JOIN dbo.Users u ON u.UserId = s.ApproverUserId
            WHERE u.IsActive = 1 AND ISNULL(u.IsOnLeave,0) = 0
              AND NOT EXISTS (SELECT 1 FROM dbo.Finance_TechnicianLeave l
                              WHERE l.UserId = s.ApproverUserId AND @today BETWEEN l.FromDate AND l.ToDate)
            ORDER BY s.ApproverUserId);
        IF @approver IS NULL
            SET @approver = (SELECT TOP 1 ApproverUserId FROM @set ORDER BY ApproverUserId);
        DELETE FROM dbo.Finance_TaskApprover WHERE TaskId=@TaskId;
        INSERT INTO dbo.Finance_TaskApprover (TaskId, ApproverUserId) SELECT @TaskId, ApproverUserId FROM @set;
        UPDATE dbo.Finance_TicketTasks
        SET Status=N'Awaiting Approval', ApprovalStatus=N'Pending', ApproverUserId=@approver,
            AwaitingApprovalSince=GETDATE(), CompletionRemarks=@Remarks, ModifiedDate=GETDATE(),
            WasReworked = CASE WHEN @IsResubmit=1 THEN 1 ELSE WasReworked END,
            ReworkCount = ReworkCount + @IsResubmit
        WHERE TaskId=@TaskId;
        DECLARE @apprName NVARCHAR(400) = STUFF((SELECT N', '+u.FullName FROM @set s JOIN dbo.Users u ON u.UserId=s.ApproverUserId ORDER BY u.FullName FOR XML PATH(''),TYPE).value('.','NVARCHAR(MAX)'),1,2,N'');
        INSERT INTO dbo.WO_update_history (WOID, Field_name, Field_desc, Old_value, New_nValue, Updated_by, Updated_on)
        VALUES (@Parent,
                CASE WHEN @IsResubmit=1 THEN N'Task Resubmitted' ELSE N'Task Completed' END,
                CASE WHEN @IsResubmit=1 THEN N'Task resubmitted for approval' ELSE N'Task awaiting approval' END,
                NULL,
                LEFT(CASE WHEN @IsResubmit=1
                          THEN N'Task "'+@Title+N'" resubmitted by '+ISNULL(@who,N'?')+N' | awaiting approval ('+ISNULL(@apprName,N'?')+N')'+@RemarkSuffix
                          ELSE N'Task "'+@Title+N'" completed by '+ISNULL(@who,N'?')+N' | awaiting approval ('+ISNULL(@apprName,N'?')+N')'+@RemarkSuffix END,300),
                CONVERT(VARCHAR(50),@UserId), GETDATE());
        INSERT INTO dbo.WO_update_history (WOID, Field_name, Field_desc, Old_value, New_nValue, Updated_by, Updated_on)
        VALUES (@Parent, N'SLA Paused', N'SLA paused pending approval', NULL,
                LEFT(N'SLA paused while "'+@Title+N'" awaits approval',300),
                CONVERT(VARCHAR(50),@UserId), GETDATE());
    END
    ELSE
    BEGIN
        UPDATE dbo.Finance_TicketTasks
        SET Status=N'Completed', CompletedDate=GETDATE(), CompletionRemarks=@Remarks, ModifiedDate=GETDATE(),
            WasReworked = CASE WHEN @IsResubmit=1 THEN 1 ELSE WasReworked END,
            ReworkCount = ReworkCount + @IsResubmit
        WHERE TaskId=@TaskId;
        INSERT INTO dbo.WO_update_history (WOID, Field_name, Field_desc, Old_value, New_nValue, Updated_by, Updated_on)
        VALUES (@Parent, N'Task Completed', N'Task completed', NULL,
                LEFT(N'Task "'+@Title+N'" completed by '+ISNULL(@who,N'?')+@RemarkSuffix,300),
                CONVERT(VARCHAR(50),@UserId), GETDATE());
    END
    EXEC dbo.usp_FinanceTask_ResumeParentIfDone @Parent;
END
GO

------------------------------------------------------------------ usp_FinanceTask_Report (+ WasReworked, ReworkCount)
CREATE OR ALTER PROCEDURE dbo.usp_FinanceTask_Report
    @AssigneeUserId  INT            = NULL,
    @StatusFilter    NVARCHAR(200)  = NULL,
    @CategoryNames   NVARCHAR(MAX)  = NULL,
    @SubCategoryNames NVARCHAR(MAX) = NULL,
    @SearchTerm      NVARCHAR(200)  = NULL,
    @CreatedDateFrom DATETIME       = NULL,
    @CreatedDateTo   DATETIME       = NULL,
    @Page            INT            = 1,
    @PageSize        INT            = 50,
    @TotalCount      INT            OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    IF @Page < 1 SET @Page = 1;
    IF @PageSize < 1 SET @PageSize = 50;
    DECLARE @Offset INT = (@Page - 1) * @PageSize;
    DECLARE @S NVARCHAR(210) = CASE WHEN @SearchTerm IS NULL OR LTRIM(RTRIM(@SearchTerm))='' THEN NULL ELSE '%'+@SearchTerm+'%' END;
    DECLARE @SearchId BIGINT = TRY_CONVERT(BIGINT, @SearchTerm);
    SELECT @TotalCount = COUNT(*)
    FROM dbo.Finance_TicketTasks t
    LEFT JOIN dbo.CategoryDefinition c ON t.CategoryId=c.CATEGORYID
    LEFT JOIN dbo.SubCategoryDefinition sc ON t.SubCategoryId=sc.SUBCATEGORYID
    LEFT JOIN dbo.ItemDefinition i ON t.ItemId=i.ITEMID
    LEFT JOIN dbo.Finance_Taxonomy ft ON t.FinanceTaxonomyId=ft.TaxonomyId
    WHERE (@AssigneeUserId IS NULL OR t.AssignedToUserId = @AssigneeUserId)
      AND (@StatusFilter IS NULL OR t.Status IN (SELECT LTRIM(RTRIM(value)) FROM STRING_SPLIT(@StatusFilter, ',')))
      AND (@CategoryNames IS NULL OR COALESCE(c.CATEGORYNAME, ft.MainCatName) IN (SELECT LTRIM(RTRIM(value)) FROM STRING_SPLIT(@CategoryNames, ',')))
      AND (@SubCategoryNames IS NULL OR COALESCE(sc.NAME, ft.SubCatName) IN (SELECT LTRIM(RTRIM(value)) FROM STRING_SPLIT(@SubCategoryNames, ',')))
      AND (@CreatedDateFrom IS NULL OR t.CreatedDate >= @CreatedDateFrom)
      AND (@CreatedDateTo   IS NULL OR t.CreatedDate <  DATEADD(DAY,1,@CreatedDateTo))
      AND (@S IS NULL OR t.Title LIKE @S OR ft.MainCatName LIKE @S OR ft.ItemName LIKE @S OR c.CATEGORYNAME LIKE @S OR i.NAME LIKE @S
           OR t.TaskId = @SearchId OR t.ParentWorkOrderId = @SearchId);
    SELECT t.TaskId, t.ParentWorkOrderId, wo.TITLE AS ParentTicketTitle, t.Title, t.Description,
        t.AssignedToUserId, ua.FullName AS AssignedToName, t.CreatedByUserId, uc.FullName AS CreatedByName,
        t.Status, t.DueDate, t.SlaText, t.CreatedDate, t.CompletedDate,
        COALESCE(c.CATEGORYNAME, ft.MainCatName) AS CategoryName, COALESCE(sc.NAME, ft.SubCatName) AS SubCategoryName, COALESCE(i.NAME, ft.ItemName) AS ItemName,
        bu.BusinessUnitName AS BusinessUnitName, bu.BUCode AS BuCode, sec.Name AS SectionName, sec.Code AS SectionCode,
        t.RequiresApproval, t.ApprovalStatus, t.ApproverUserId, uap.FullName AS ApproverName, t.IsMandatory,
        t.WasReworked, t.ReworkCount,
        CASE WHEN t.Status IN (N'Pending',N'In Progress') AND t.DueDate IS NOT NULL AND t.DueDate < GETDATE() THEN 1 ELSE 0 END AS IsOverdue
    FROM dbo.Finance_TicketTasks t
    INNER JOIN dbo.Users ua ON t.AssignedToUserId=ua.UserId
    INNER JOIN dbo.Users uc ON t.CreatedByUserId=uc.UserId
    LEFT JOIN dbo.Users uap ON t.ApproverUserId=uap.UserId
    LEFT JOIN dbo.vw_WorkOrder_All wo ON t.ParentWorkOrderId=wo.WORKORDERID
    LEFT JOIN dbo.BusinessUnitDefinition bu ON wo.BusinessUnitId=bu.BusinessUnitId
    LEFT JOIN dbo.Finance_Section sec ON wo.SectionId=sec.SectionId
    LEFT JOIN dbo.CategoryDefinition c ON t.CategoryId=c.CATEGORYID
    LEFT JOIN dbo.SubCategoryDefinition sc ON t.SubCategoryId=sc.SUBCATEGORYID
    LEFT JOIN dbo.ItemDefinition i ON t.ItemId=i.ITEMID
    LEFT JOIN dbo.Finance_Taxonomy ft ON t.FinanceTaxonomyId=ft.TaxonomyId
    WHERE (@AssigneeUserId IS NULL OR t.AssignedToUserId = @AssigneeUserId)
      AND (@StatusFilter IS NULL OR t.Status IN (SELECT LTRIM(RTRIM(value)) FROM STRING_SPLIT(@StatusFilter, ',')))
      AND (@CategoryNames IS NULL OR COALESCE(c.CATEGORYNAME, ft.MainCatName) IN (SELECT LTRIM(RTRIM(value)) FROM STRING_SPLIT(@CategoryNames, ',')))
      AND (@SubCategoryNames IS NULL OR COALESCE(sc.NAME, ft.SubCatName) IN (SELECT LTRIM(RTRIM(value)) FROM STRING_SPLIT(@SubCategoryNames, ',')))
      AND (@CreatedDateFrom IS NULL OR t.CreatedDate >= @CreatedDateFrom)
      AND (@CreatedDateTo   IS NULL OR t.CreatedDate <  DATEADD(DAY,1,@CreatedDateTo))
      AND (@S IS NULL OR t.Title LIKE @S OR ft.MainCatName LIKE @S OR ft.ItemName LIKE @S OR c.CATEGORYNAME LIKE @S OR i.NAME LIKE @S
           OR t.TaskId = @SearchId OR t.ParentWorkOrderId = @SearchId)
    ORDER BY t.CreatedDate DESC, t.TaskId DESC
    OFFSET @Offset ROWS FETCH NEXT @PageSize ROWS ONLY;
END
GO

------------------------------------------------------------------ usp_FinanceApproval_History (+ WasReworked, ReworkCount)
CREATE OR ALTER PROCEDURE dbo.usp_FinanceApproval_History
    @ApproverUserId  INT            = NULL,
    @DecisionFilter  NVARCHAR(30)   = NULL,
    @SearchTerm      NVARCHAR(200)  = NULL,
    @CreatedDateFrom DATETIME       = NULL,
    @CreatedDateTo   DATETIME       = NULL,
    @Page            INT            = 1,
    @PageSize        INT            = 50,
    @TotalCount      INT            OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    IF @Page < 1 SET @Page = 1;
    IF @PageSize < 1 SET @PageSize = 50;
    DECLARE @Offset INT = (@Page - 1) * @PageSize;
    DECLARE @S NVARCHAR(210) = CASE WHEN @SearchTerm IS NULL OR LTRIM(RTRIM(@SearchTerm))='' THEN NULL ELSE '%'+@SearchTerm+'%' END;
    DECLARE @SearchId BIGINT = TRY_CONVERT(BIGINT, @SearchTerm);
    SELECT @TotalCount = COUNT(*)
    FROM dbo.Finance_TicketTasks t
    LEFT JOIN dbo.Finance_Taxonomy ft ON t.FinanceTaxonomyId=ft.TaxonomyId
    WHERE t.ApprovalStatus IN (N'Approved', N'Rejected')
      AND (@ApproverUserId IS NULL OR t.ApprovedByUserId = @ApproverUserId)
      AND (@DecisionFilter IS NULL OR t.ApprovalStatus = @DecisionFilter)
      AND (@CreatedDateFrom IS NULL OR t.ApprovalDate >= @CreatedDateFrom)
      AND (@CreatedDateTo   IS NULL OR t.ApprovalDate <  DATEADD(DAY,1,@CreatedDateTo))
      AND (@S IS NULL OR t.Title LIKE @S OR ft.MainCatName LIKE @S OR ft.ItemName LIKE @S
           OR t.TaskId = @SearchId OR t.ParentWorkOrderId = @SearchId);
    SELECT t.TaskId, t.ParentWorkOrderId, wo.TITLE AS ParentTicketTitle, t.Title, t.Description,
        t.AssignedToUserId, ua.FullName AS AssignedToName, t.CreatedByUserId, uc.FullName AS CreatedByName,
        t.Status, t.DueDate, t.SlaText, t.CreatedDate, t.CompletedDate,
        COALESCE(c.CATEGORYNAME, ft.MainCatName) AS CategoryName, COALESCE(sc.NAME, ft.SubCatName) AS SubCategoryName, COALESCE(i.NAME, ft.ItemName) AS ItemName,
        bu.BusinessUnitName AS BusinessUnitName, bu.BUCode AS BuCode, sec.Name AS SectionName, sec.Code AS SectionCode,
        t.RequiresApproval, t.ApprovalStatus, t.ApprovedByUserId AS ApproverUserId, uap.FullName AS ApproverName,
        t.ApprovalRemarks, t.ApprovalDate, t.CompletionRemarks, t.IsMandatory,
        t.WasReworked, t.ReworkCount,
        0 AS IsOverdue
    FROM dbo.Finance_TicketTasks t
    INNER JOIN dbo.Users ua ON t.AssignedToUserId=ua.UserId
    INNER JOIN dbo.Users uc ON t.CreatedByUserId=uc.UserId
    LEFT JOIN dbo.Users uap ON t.ApprovedByUserId=uap.UserId
    LEFT JOIN dbo.vw_WorkOrder_All wo ON t.ParentWorkOrderId=wo.WORKORDERID
    LEFT JOIN dbo.BusinessUnitDefinition bu ON wo.BusinessUnitId=bu.BusinessUnitId
    LEFT JOIN dbo.Finance_Section sec ON wo.SectionId=sec.SectionId
    LEFT JOIN dbo.CategoryDefinition c ON t.CategoryId=c.CATEGORYID
    LEFT JOIN dbo.SubCategoryDefinition sc ON t.SubCategoryId=sc.SUBCATEGORYID
    LEFT JOIN dbo.ItemDefinition i ON t.ItemId=i.ITEMID
    LEFT JOIN dbo.Finance_Taxonomy ft ON t.FinanceTaxonomyId=ft.TaxonomyId
    WHERE t.ApprovalStatus IN (N'Approved', N'Rejected')
      AND (@ApproverUserId IS NULL OR t.ApprovedByUserId = @ApproverUserId)
      AND (@DecisionFilter IS NULL OR t.ApprovalStatus = @DecisionFilter)
      AND (@CreatedDateFrom IS NULL OR t.ApprovalDate >= @CreatedDateFrom)
      AND (@CreatedDateTo   IS NULL OR t.ApprovalDate <  DATEADD(DAY,1,@CreatedDateTo))
      AND (@S IS NULL OR t.Title LIKE @S OR ft.MainCatName LIKE @S OR ft.ItemName LIKE @S
           OR t.TaskId = @SearchId OR t.ParentWorkOrderId = @SearchId)
    ORDER BY t.ApprovalDate DESC, t.TaskId DESC
    OFFSET @Offset ROWS FETCH NEXT @PageSize ROWS ONLY;
END
GO
