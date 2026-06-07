-- ============================================================================
-- 2026-06-04  ·  Finance Ticket Tasks (sub-tasks delegated within a ticket)
-- ============================================================================
-- New feature: the assignee on a Finance ticket can spin up a Task on it,
-- assign it to any user, with its own SLA-driven due date + attachments +
-- email escalations. A "My Tasks" sidebar page lists tasks assigned to /
-- created by the logged-in user.
--
-- Tables:
--   1. Finance_TicketTasks      — task records
--   2. Finance_TaskAttachments  — files attached to a task
--
-- SPs:
--   usp_FinanceTask_Create / GetById / ListByTicket / ListByAssignee /
--   ListByCreator / UpdateStatus / ParentHasOpenTasks
--   usp_FinanceTaskAttachment_Insert / ListByTask
--
-- Status values are stored as text with a CHECK constraint so we don't
-- have to spawn yet another lookup table for 4 values.
-- ============================================================================

SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO


-- ─── 1. Finance_TicketTasks ────────────────────────────────────────────────
IF OBJECT_ID(N'dbo.Finance_TicketTasks', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Finance_TicketTasks (
        TaskId             BIGINT         IDENTITY(1,1) NOT NULL CONSTRAINT PK_Finance_TicketTasks PRIMARY KEY,
        ParentWorkOrderId  BIGINT         NOT NULL,
        Title              NVARCHAR(500)  NOT NULL,
        Description        NVARCHAR(MAX)  NULL,
        CategoryId         BIGINT         NULL,
        SubCategoryId      BIGINT         NULL,
        ItemId             BIGINT         NULL,
        AssignedToUserId   INT            NOT NULL,
        CreatedByUserId    INT            NOT NULL,
        Status             NVARCHAR(20)   NOT NULL CONSTRAINT DF_FinTask_Status  DEFAULT (N'Pending'),
        DueDate            DATETIME       NULL,
        SlaText            NVARCHAR(50)   NULL,
        CreatedDate        DATETIME       NOT NULL CONSTRAINT DF_FinTask_Created DEFAULT (GETDATE()),
        ModifiedDate       DATETIME       NULL,
        CompletedDate      DATETIME       NULL,
        LastEscalationSent DATETIME       NULL,
        CONSTRAINT CK_FinTask_Status CHECK (Status IN (N'Pending', N'In Progress', N'Completed', N'Cancelled')),
        CONSTRAINT FK_FinTask_Parent       FOREIGN KEY (ParentWorkOrderId) REFERENCES dbo.WorkOrder        (WORKORDERID),
        CONSTRAINT FK_FinTask_Assigned     FOREIGN KEY (AssignedToUserId)  REFERENCES dbo.Users            (UserId),
        CONSTRAINT FK_FinTask_Creator      FOREIGN KEY (CreatedByUserId)   REFERENCES dbo.Users            (UserId)
    );

    CREATE INDEX IX_FinTask_Parent      ON dbo.Finance_TicketTasks (ParentWorkOrderId);
    CREATE INDEX IX_FinTask_Assignee    ON dbo.Finance_TicketTasks (AssignedToUserId, Status);
    CREATE INDEX IX_FinTask_Creator     ON dbo.Finance_TicketTasks (CreatedByUserId, Status);
    CREATE INDEX IX_FinTask_DueDate     ON dbo.Finance_TicketTasks (DueDate) WHERE Status IN (N'Pending', N'In Progress');
END
GO


-- ─── 2. Finance_TaskAttachments ────────────────────────────────────────────
IF OBJECT_ID(N'dbo.Finance_TaskAttachments', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Finance_TaskAttachments (
        AttachmentId      BIGINT        IDENTITY(1,1) NOT NULL CONSTRAINT PK_Finance_TaskAttachments PRIMARY KEY,
        TaskId            BIGINT        NOT NULL,
        FileName          NVARCHAR(500) NOT NULL,
        StoredFileName    NVARCHAR(500) NOT NULL,
        UploadedByUserId  INT           NULL,
        UploadedDate      DATETIME      NOT NULL CONSTRAINT DF_FinTaskAtt_Date DEFAULT (GETDATE()),
        CONSTRAINT FK_FinTaskAtt_Task FOREIGN KEY (TaskId) REFERENCES dbo.Finance_TicketTasks (TaskId) ON DELETE CASCADE
    );

    CREATE INDEX IX_FinTaskAtt_Task ON dbo.Finance_TaskAttachments (TaskId);
END
GO


-- ─── 3. usp_FinanceTask_Create ─────────────────────────────────────────────
-- Auto-computes DueDate from the Item's Finance_SLADefinition entry using
-- working hours. The caller can also pass an override DueDate (e.g. when
-- the user has manually adjusted the date picker on the form) — when
-- @DueDate is supplied, we use it as-is and only synthesise the SlaText
-- label.
IF OBJECT_ID(N'dbo.usp_FinanceTask_Create', N'P') IS NOT NULL
    DROP PROCEDURE dbo.usp_FinanceTask_Create;
GO

CREATE PROCEDURE dbo.usp_FinanceTask_Create
    @ParentWorkOrderId BIGINT,
    @Title             NVARCHAR(500),
    @Description       NVARCHAR(MAX) = NULL,
    @CategoryId        BIGINT        = NULL,
    @SubCategoryId     BIGINT        = NULL,
    @ItemId            BIGINT        = NULL,
    @AssignedToUserId  INT,
    @CreatedByUserId   INT,
    @DueDate           DATETIME      = NULL,
    @NewTaskId         BIGINT        OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.WorkOrder WHERE WORKORDERID = @ParentWorkOrderId)
        THROW 50030, 'Parent ticket not found.', 1;

    IF NOT EXISTS (SELECT 1 FROM dbo.Users WHERE UserId = @AssignedToUserId AND IsActive = 1)
        THROW 50031, 'Assignee not found or inactive.', 1;

    DECLARE @SlaText        NVARCHAR(50) = NULL;
    DECLARE @SlaDays        INT          = 0;
    DECLARE @SlaHours       INT          = 0;
    DECLARE @ComputedDue    DATETIME     = NULL;
    DECLARE @Now            DATETIME     = GETDATE();

    -- Pull SLA fields from Finance_SLADefinition (single source of truth).
    IF @ItemId IS NOT NULL
    BEGIN
        SELECT TOP 1
            @SlaDays  = ISNULL(fs.ResolutionDays,  0),
            @SlaHours = ISNULL(fs.ResolutionHours, 0)
        FROM dbo.Finance_SLADefinition fs
        WHERE fs.ItemId = @ItemId AND fs.IsActive = 1;

        IF @SlaDays > 0 OR @SlaHours > 0
        BEGIN
            SET @SlaText = CASE
                WHEN @SlaDays > 0 AND @SlaHours > 0
                    THEN CAST(@SlaDays AS NVARCHAR(10)) + N' Day' + CASE WHEN @SlaDays = 1 THEN N'' ELSE N's' END
                         + N' ' + CAST(@SlaHours AS NVARCHAR(10)) + N' Hour' + CASE WHEN @SlaHours = 1 THEN N'' ELSE N's' END
                WHEN @SlaDays > 0
                    THEN CAST(@SlaDays AS NVARCHAR(10)) + N' Day' + CASE WHEN @SlaDays = 1 THEN N'' ELSE N's' END
                ELSE     CAST(@SlaHours AS NVARCHAR(10)) + N' Hour' + CASE WHEN @SlaHours = 1 THEN N'' ELSE N's' END
            END;

            -- Compute due date with working-hours logic, same as tickets.
            DECLARE @WH_Start TIME = '09:00:00';
            DECLARE @WH_End   TIME = '18:00:00';
            SELECT TOP 1
                @WH_Start = ISNULL(StartTime, '09:00:00'),
                @WH_End   = ISNULL(EndTime,   '18:00:00')
            FROM dbo.WorkingHours;
            DECLARE @WorkMinsPerDay INT = DATEDIFF(MINUTE, @WH_Start, @WH_End);
            IF @WorkMinsPerDay <= 0 SET @WorkMinsPerDay = 540;
            DECLARE @TotalSlaMinutes INT = (@SlaDays * @WorkMinsPerDay) + (@SlaHours * 60);
            IF @TotalSlaMinutes > 0
                EXEC dbo.usp_CalculateDueDate
                    @StartDate  = @Now,
                    @SLAMinutes = @TotalSlaMinutes,
                    @DueDate    = @ComputedDue OUTPUT;
        END
    END

    -- User override wins.
    DECLARE @FinalDueDate DATETIME = ISNULL(@DueDate, @ComputedDue);

    INSERT INTO dbo.Finance_TicketTasks
        (ParentWorkOrderId, Title, Description, CategoryId, SubCategoryId, ItemId,
         AssignedToUserId, CreatedByUserId, Status, DueDate, SlaText)
    VALUES
        (@ParentWorkOrderId, @Title, @Description, @CategoryId, @SubCategoryId, @ItemId,
         @AssignedToUserId,  @CreatedByUserId,   N'Pending',  @FinalDueDate, @SlaText);

    SET @NewTaskId = SCOPE_IDENTITY();
END
GO


-- ─── 4. usp_FinanceTask_GetById ───────────────────────────────────────────
IF OBJECT_ID(N'dbo.usp_FinanceTask_GetById', N'P') IS NOT NULL
    DROP PROCEDURE dbo.usp_FinanceTask_GetById;
GO

CREATE PROCEDURE dbo.usp_FinanceTask_GetById
    @TaskId BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT TOP 1
        t.TaskId, t.ParentWorkOrderId, t.Title, t.Description,
        t.CategoryId,    c.CATEGORYNAME       AS CategoryName,
        t.SubCategoryId, sc.NAME              AS SubCategoryName,
        t.ItemId,        i.NAME               AS ItemName,
        t.AssignedToUserId, ua.FullName       AS AssignedToName, ua.Email AS AssignedToEmail,
        t.CreatedByUserId,  uc.FullName       AS CreatedByName,
        t.Status, t.DueDate, t.SlaText,
        t.CreatedDate, t.ModifiedDate, t.CompletedDate,
        CASE WHEN t.Status IN (N'Pending', N'In Progress')
              AND t.DueDate IS NOT NULL AND t.DueDate < GETDATE()
             THEN 1 ELSE 0 END AS IsOverdue,
        wo.TITLE                            AS ParentTicketTitle
    FROM dbo.Finance_TicketTasks t
    LEFT JOIN dbo.CategoryDefinition    c  ON t.CategoryId    = c.CATEGORYID
    LEFT JOIN dbo.SubCategoryDefinition sc ON t.SubCategoryId = sc.SUBCATEGORYID
    LEFT JOIN dbo.ItemDefinition        i  ON t.ItemId        = i.ITEMID
    INNER JOIN dbo.Users                ua ON t.AssignedToUserId = ua.UserId
    INNER JOIN dbo.Users                uc ON t.CreatedByUserId  = uc.UserId
    LEFT JOIN dbo.WorkOrder             wo ON t.ParentWorkOrderId = wo.WORKORDERID
    WHERE t.TaskId = @TaskId;
END
GO


-- ─── 5. usp_FinanceTask_ListByTicket ──────────────────────────────────────
IF OBJECT_ID(N'dbo.usp_FinanceTask_ListByTicket', N'P') IS NOT NULL
    DROP PROCEDURE dbo.usp_FinanceTask_ListByTicket;
GO

CREATE PROCEDURE dbo.usp_FinanceTask_ListByTicket
    @WorkOrderId BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        t.TaskId, t.ParentWorkOrderId, t.Title,
        t.AssignedToUserId, ua.FullName AS AssignedToName,
        t.CreatedByUserId,  uc.FullName AS CreatedByName,
        t.Status, t.DueDate, t.SlaText, t.CreatedDate, t.CompletedDate,
        CASE WHEN t.Status IN (N'Pending', N'In Progress')
              AND t.DueDate IS NOT NULL AND t.DueDate < GETDATE()
             THEN 1 ELSE 0 END AS IsOverdue
    FROM dbo.Finance_TicketTasks t
    INNER JOIN dbo.Users ua ON t.AssignedToUserId = ua.UserId
    INNER JOIN dbo.Users uc ON t.CreatedByUserId  = uc.UserId
    WHERE t.ParentWorkOrderId = @WorkOrderId
    ORDER BY t.CreatedDate DESC;
END
GO


-- ─── 6. usp_FinanceTask_ListByAssignee ────────────────────────────────────
IF OBJECT_ID(N'dbo.usp_FinanceTask_ListByAssignee', N'P') IS NOT NULL
    DROP PROCEDURE dbo.usp_FinanceTask_ListByAssignee;
GO

CREATE PROCEDURE dbo.usp_FinanceTask_ListByAssignee
    @UserId       INT,
    @StatusFilter NVARCHAR(20) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        t.TaskId, t.ParentWorkOrderId, wo.TITLE AS ParentTicketTitle, t.Title,
        t.AssignedToUserId, ua.FullName AS AssignedToName,
        t.CreatedByUserId,  uc.FullName AS CreatedByName,
        t.Status, t.DueDate, t.SlaText, t.CreatedDate, t.CompletedDate,
        c.CATEGORYNAME AS CategoryName, sc.NAME AS SubCategoryName, i.NAME AS ItemName,
        CASE WHEN t.Status IN (N'Pending', N'In Progress')
              AND t.DueDate IS NOT NULL AND t.DueDate < GETDATE()
             THEN 1 ELSE 0 END AS IsOverdue
    FROM dbo.Finance_TicketTasks t
    INNER JOIN dbo.Users               ua ON t.AssignedToUserId = ua.UserId
    INNER JOIN dbo.Users               uc ON t.CreatedByUserId  = uc.UserId
    LEFT  JOIN dbo.WorkOrder           wo ON t.ParentWorkOrderId = wo.WORKORDERID
    LEFT  JOIN dbo.CategoryDefinition  c  ON t.CategoryId    = c.CATEGORYID
    LEFT  JOIN dbo.SubCategoryDefinition sc ON t.SubCategoryId = sc.SUBCATEGORYID
    LEFT  JOIN dbo.ItemDefinition      i  ON t.ItemId        = i.ITEMID
    WHERE t.AssignedToUserId = @UserId
      AND (@StatusFilter IS NULL OR t.Status = @StatusFilter)
    ORDER BY
        CASE WHEN t.Status IN (N'Pending', N'In Progress') THEN 0 ELSE 1 END,
        t.DueDate ASC,
        t.CreatedDate DESC;
END
GO


-- ─── 7. usp_FinanceTask_ListByCreator ─────────────────────────────────────
IF OBJECT_ID(N'dbo.usp_FinanceTask_ListByCreator', N'P') IS NOT NULL
    DROP PROCEDURE dbo.usp_FinanceTask_ListByCreator;
GO

CREATE PROCEDURE dbo.usp_FinanceTask_ListByCreator
    @UserId       INT,
    @StatusFilter NVARCHAR(20) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        t.TaskId, t.ParentWorkOrderId, wo.TITLE AS ParentTicketTitle, t.Title,
        t.AssignedToUserId, ua.FullName AS AssignedToName,
        t.CreatedByUserId,  uc.FullName AS CreatedByName,
        t.Status, t.DueDate, t.SlaText, t.CreatedDate, t.CompletedDate,
        c.CATEGORYNAME AS CategoryName, sc.NAME AS SubCategoryName, i.NAME AS ItemName,
        CASE WHEN t.Status IN (N'Pending', N'In Progress')
              AND t.DueDate IS NOT NULL AND t.DueDate < GETDATE()
             THEN 1 ELSE 0 END AS IsOverdue
    FROM dbo.Finance_TicketTasks t
    INNER JOIN dbo.Users               ua ON t.AssignedToUserId = ua.UserId
    INNER JOIN dbo.Users               uc ON t.CreatedByUserId  = uc.UserId
    LEFT  JOIN dbo.WorkOrder           wo ON t.ParentWorkOrderId = wo.WORKORDERID
    LEFT  JOIN dbo.CategoryDefinition  c  ON t.CategoryId    = c.CATEGORYID
    LEFT  JOIN dbo.SubCategoryDefinition sc ON t.SubCategoryId = sc.SUBCATEGORYID
    LEFT  JOIN dbo.ItemDefinition      i  ON t.ItemId        = i.ITEMID
    WHERE t.CreatedByUserId = @UserId
      AND (@StatusFilter IS NULL OR t.Status = @StatusFilter)
    ORDER BY
        CASE WHEN t.Status IN (N'Pending', N'In Progress') THEN 0 ELSE 1 END,
        t.DueDate ASC,
        t.CreatedDate DESC;
END
GO


-- ─── 8. usp_FinanceTask_UpdateStatus ──────────────────────────────────────
IF OBJECT_ID(N'dbo.usp_FinanceTask_UpdateStatus', N'P') IS NOT NULL
    DROP PROCEDURE dbo.usp_FinanceTask_UpdateStatus;
GO

CREATE PROCEDURE dbo.usp_FinanceTask_UpdateStatus
    @TaskId      BIGINT,
    @Status      NVARCHAR(20),
    @ModifiedBy  INT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF @Status NOT IN (N'Pending', N'In Progress', N'Completed', N'Cancelled')
        THROW 50032, 'Invalid task status.', 1;

    IF NOT EXISTS (SELECT 1 FROM dbo.Finance_TicketTasks WHERE TaskId = @TaskId)
        THROW 50033, 'Task not found.', 1;

    UPDATE dbo.Finance_TicketTasks
    SET Status        = @Status,
        ModifiedDate  = GETDATE(),
        CompletedDate = CASE WHEN @Status = N'Completed' THEN GETDATE() ELSE CompletedDate END
    WHERE TaskId = @TaskId;
END
GO


-- ─── 9. usp_FinanceTask_ParentHasOpenTasks ────────────────────────────────
-- Used by WorkOrder status-change to block Resolved/Completed transitions
-- while any open tasks remain on the parent.
IF OBJECT_ID(N'dbo.usp_FinanceTask_ParentHasOpenTasks', N'P') IS NOT NULL
    DROP PROCEDURE dbo.usp_FinanceTask_ParentHasOpenTasks;
GO

CREATE PROCEDURE dbo.usp_FinanceTask_ParentHasOpenTasks
    @WorkOrderId BIGINT,
    @OpenCount   INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT @OpenCount = COUNT(*)
    FROM dbo.Finance_TicketTasks
    WHERE ParentWorkOrderId = @WorkOrderId
      AND Status IN (N'Pending', N'In Progress');
END
GO


-- ─── 10. usp_FinanceTaskAttachment_Insert / ListByTask ───────────────────
IF OBJECT_ID(N'dbo.usp_FinanceTaskAttachment_Insert', N'P') IS NOT NULL
    DROP PROCEDURE dbo.usp_FinanceTaskAttachment_Insert;
GO

CREATE PROCEDURE dbo.usp_FinanceTaskAttachment_Insert
    @TaskId            BIGINT,
    @FileName          NVARCHAR(500),
    @StoredFileName    NVARCHAR(500),
    @UploadedByUserId  INT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO dbo.Finance_TaskAttachments (TaskId, FileName, StoredFileName, UploadedByUserId)
    VALUES (@TaskId, @FileName, @StoredFileName, @UploadedByUserId);
END
GO

IF OBJECT_ID(N'dbo.usp_FinanceTaskAttachment_ListByTask', N'P') IS NOT NULL
    DROP PROCEDURE dbo.usp_FinanceTaskAttachment_ListByTask;
GO

CREATE PROCEDURE dbo.usp_FinanceTaskAttachment_ListByTask
    @TaskId BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        a.AttachmentId, a.TaskId, a.FileName, a.StoredFileName,
        a.UploadedByUserId, u.FullName AS UploadedByName,
        a.UploadedDate
    FROM dbo.Finance_TaskAttachments a
    LEFT JOIN dbo.Users u ON a.UploadedByUserId = u.UserId
    WHERE a.TaskId = @TaskId
    ORDER BY a.UploadedDate ASC;
END
GO


-- ─── 11. Sanity ───────────────────────────────────────────────────────────
SELECT COUNT(*) AS TaskTableExists FROM sys.tables WHERE name = 'Finance_TicketTasks';
SELECT name FROM sys.procedures WHERE name LIKE 'usp_FinanceTask%' ORDER BY name;
GO
