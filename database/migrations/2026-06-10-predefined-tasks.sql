-- Predefined tasks per taxonomy node (from the AP "With Sub Task" workbook).
-- A SubCat node (e.g. Regular Vendor Payments) carries one or more predefined
-- tasks: a MANDATORY task that auto-spawns + starts on ticket creation, and an
-- optional task offered for one-click add. Each task has its own SLA, priority,
-- and round-robin assignee pool (distinct from the ticket's assignee pool).
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

IF OBJECT_ID('dbo.Finance_PredefinedTask') IS NULL
CREATE TABLE dbo.Finance_PredefinedTask (
    PredefinedTaskId INT IDENTITY(1,1) CONSTRAINT PK_Finance_PredefinedTask PRIMARY KEY,
    TaxonomyId       BIGINT        NOT NULL,   -- the SubCat leaf node the ticket is created against
    TaskName         NVARCHAR(400) NOT NULL,
    IsMandatory      BIT           NOT NULL CONSTRAINT DF_PredefTask_Mand DEFAULT 0,
    SeqNo            INT           NOT NULL CONSTRAINT DF_PredefTask_Seq  DEFAULT 1, -- 1=mandatory, 2=optional
    SlaText          NVARCHAR(50)  NULL,
    SlaDays          INT           NOT NULL CONSTRAINT DF_PredefTask_Sla  DEFAULT 0,
    Priority         NVARCHAR(40)  NULL,
    AttachmentsHint  NVARCHAR(1000) NULL,
    IsActive         BIT           NOT NULL CONSTRAINT DF_PredefTask_Active DEFAULT 1,
    CONSTRAINT FK_PredefTask_Taxonomy FOREIGN KEY (TaxonomyId) REFERENCES dbo.Finance_Taxonomy(TaxonomyId)
);
GO

-- Round-robin assignee pool for each predefined task. AssigneeName is the raw
-- HR name from the workbook (display/traceability); AssigneeUserId is the
-- resolved Users.UserId, or an Ahmad/Jeanar fallback when the person is not yet
-- provisioned (same rule as ticket assignment).
IF OBJECT_ID('dbo.Finance_PredefinedTaskAssignee') IS NULL
CREATE TABLE dbo.Finance_PredefinedTaskAssignee (
    Id               INT IDENTITY(1,1) CONSTRAINT PK_Finance_PredefinedTaskAssignee PRIMARY KEY,
    PredefinedTaskId INT           NOT NULL,
    AssigneeName     NVARCHAR(200) NOT NULL,
    AssigneeUserId   INT           NULL,
    SeqNo            INT           NOT NULL,
    IsActive         BIT           NOT NULL CONSTRAINT DF_PredefAssignee_Active DEFAULT 1,
    CONSTRAINT FK_PredefAssignee_Task FOREIGN KEY (PredefinedTaskId) REFERENCES dbo.Finance_PredefinedTask(PredefinedTaskId)
);
GO

IF OBJECT_ID('dbo.Finance_PredefinedTaskTracker') IS NULL
CREATE TABLE dbo.Finance_PredefinedTaskTracker (
    PredefinedTaskId INT CONSTRAINT PK_Finance_PredefinedTaskTracker PRIMARY KEY,
    LastSeqNo        INT NOT NULL CONSTRAINT DF_PredefTracker_Seq DEFAULT 0
);
GO

-- Round-robin the next assignee for a predefined task. Falls back to Ahmad
-- (72) then Jeanar (74) when the pool is empty or the chosen entry is unresolved.
CREATE OR ALTER PROCEDURE dbo.usp_Finance_PredefinedTask_NextAssignee
    @PredefinedTaskId INT,
    @UserId       INT            OUTPUT,
    @AssigneeName NVARCHAR(200)  OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET @UserId = NULL; SET @AssigneeName = NULL;

    DECLARE @cnt INT = (SELECT COUNT(*) FROM dbo.Finance_PredefinedTaskAssignee WHERE PredefinedTaskId=@PredefinedTaskId AND IsActive=1);
    IF @cnt > 0
    BEGIN
        DECLARE @last INT = ISNULL((SELECT LastSeqNo FROM dbo.Finance_PredefinedTaskTracker WHERE PredefinedTaskId=@PredefinedTaskId), 0);
        DECLARE @next INT = CASE WHEN @last >= @cnt THEN 1 ELSE @last + 1 END;

        SELECT @UserId = AssigneeUserId, @AssigneeName = AssigneeName
        FROM (
            SELECT AssigneeUserId, AssigneeName, ROW_NUMBER() OVER (ORDER BY SeqNo, Id) AS rn
            FROM dbo.Finance_PredefinedTaskAssignee
            WHERE PredefinedTaskId=@PredefinedTaskId AND IsActive=1
        ) q WHERE q.rn = @next;

        IF EXISTS (SELECT 1 FROM dbo.Finance_PredefinedTaskTracker WHERE PredefinedTaskId=@PredefinedTaskId)
            UPDATE dbo.Finance_PredefinedTaskTracker SET LastSeqNo=@next WHERE PredefinedTaskId=@PredefinedTaskId;
        ELSE
            INSERT INTO dbo.Finance_PredefinedTaskTracker (PredefinedTaskId, LastSeqNo) VALUES (@PredefinedTaskId, @next);
    END

    -- Hard fallback so a predefined task is never left unassigned.
    IF @UserId IS NULL
    BEGIN
        SET @UserId = 72;  -- Ahmad Basil Salah Babaa
        IF NOT EXISTS (SELECT 1 FROM dbo.Users WHERE UserId=@UserId AND IsActive=1) SET @UserId = 74; -- Jeanar
        IF @AssigneeName IS NULL SET @AssigneeName = (SELECT FullName FROM dbo.Users WHERE UserId=@UserId);
    END
END
GO

-- List predefined tasks for a node (used by the API to offer the optional task).
CREATE OR ALTER PROCEDURE dbo.usp_Finance_PredefinedTask_ListForNode
    @TaxonomyId BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT PredefinedTaskId, TaxonomyId, TaskName, IsMandatory, SeqNo,
           SlaText, SlaDays, Priority, AttachmentsHint
    FROM dbo.Finance_PredefinedTask
    WHERE TaxonomyId = @TaxonomyId AND IsActive = 1
    ORDER BY SeqNo, PredefinedTaskId;
END
GO
