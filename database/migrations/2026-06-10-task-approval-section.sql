-- ============================================================================
-- 2026-06-10  ·  Section-based task approver mapping
-- ============================================================================
-- Approver for a completed task is resolved from the ticket's Section via
-- Finance_SectionApprover. Seeded with placeholder approvers (Ahmad / Jeanar)
-- until Finance shares the real per-section approver list — then it's just an
-- UPDATE to this table, no code change. Falls back to round-robin Ahmad/Jeanar
-- when a section has no mapping (or the task has no taxonomy/section).
-- ============================================================================
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

IF OBJECT_ID('dbo.Finance_SectionApprover','U') IS NULL
BEGIN
    CREATE TABLE dbo.Finance_SectionApprover (
        SectionId      INT NOT NULL CONSTRAINT PK_Finance_SectionApprover PRIMARY KEY,
        ApproverUserId INT NOT NULL,
        IsActive       BIT NOT NULL CONSTRAINT DF_FSA_Active DEFAULT(1),
        CONSTRAINT FK_FSA_Section FOREIGN KEY (SectionId) REFERENCES dbo.Finance_Section(SectionId)
    );
END
GO

-- Placeholder mapping (AP/BRS -> Ahmad, AR/FA -> Jeanar). Replace later.
DECLARE @ahmad INT  = (SELECT TOP 1 UserId FROM dbo.Users WHERE FullName=N'Ahmad Basil Salah Babaa' AND IsActive=1);
DECLARE @jeanar INT = (SELECT TOP 1 UserId FROM dbo.Users WHERE FullName=N'Jeanar Malabanan Galicia' AND IsActive=1);
MERGE dbo.Finance_SectionApprover AS t
USING (VALUES (1,@ahmad),(2,@jeanar),(3,@ahmad),(4,@jeanar)) AS s(SectionId, ApproverUserId)
ON t.SectionId = s.SectionId
WHEN NOT MATCHED THEN INSERT (SectionId, ApproverUserId) VALUES (s.SectionId, s.ApproverUserId);
GO

-- Resolve approver from the ticket's Section on completion.
CREATE OR ALTER PROCEDURE dbo.usp_FinanceTask_Complete
    @TaskId BIGINT, @UserId INT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Assigned INT, @ReqAppr BIT, @Parent BIGINT, @Title NVARCHAR(500), @Status NVARCHAR(30), @FinTax BIGINT;
    SELECT @Assigned=AssignedToUserId, @ReqAppr=RequiresApproval, @Parent=ParentWorkOrderId, @Title=Title, @Status=Status, @FinTax=FinanceTaxonomyId
    FROM dbo.Finance_TicketTasks WHERE TaskId=@TaskId;
    IF @Assigned IS NULL THROW 50030,'Task not found.',1;
    IF @UserId <> @Assigned THROW 50032,'Only the assigned user can complete this task.',1;
    IF @Status IN (N'Completed', N'Cancelled') THROW 50034,'Task is already closed.',1;

    DECLARE @who NVARCHAR(200)=(SELECT FullName FROM dbo.Users WHERE UserId=@UserId);

    IF @ReqAppr=1
    BEGIN
        -- 1) Section-mapped approver (via the task's taxonomy -> section).
        DECLARE @approver INT = (
            SELECT TOP 1 sa.ApproverUserId
            FROM dbo.Finance_SectionApprover sa
            JOIN dbo.Finance_Taxonomy ft ON ft.SectionId = sa.SectionId
            WHERE ft.TaxonomyId = @FinTax AND sa.IsActive = 1);
        -- 2) Fallback round-robin if no mapping / no section.
        IF @approver IS NULL
        BEGIN
            DECLARE @ahmad INT=(SELECT TOP 1 UserId FROM dbo.Users WHERE FullName=N'Ahmad Basil Salah Babaa' AND IsActive=1);
            DECLARE @jeanar INT=(SELECT TOP 1 UserId FROM dbo.Users WHERE FullName=N'Jeanar Malabanan Galicia' AND IsActive=1);
            SET @approver = ISNULL(CASE WHEN @TaskId % 2 = 0 THEN @ahmad ELSE @jeanar END, ISNULL(@ahmad,@jeanar));
        END
        UPDATE dbo.Finance_TicketTasks
        SET Status=N'Awaiting Approval', ApprovalStatus=N'Pending', ApproverUserId=@approver, ModifiedDate=GETDATE()
        WHERE TaskId=@TaskId;
        DECLARE @apprName NVARCHAR(200)=(SELECT FullName FROM dbo.Users WHERE UserId=@approver);
        INSERT INTO dbo.WO_update_history (WOID, Field_name, Field_desc, Old_value, New_nValue, Updated_by, Updated_on)
        VALUES (@Parent, N'Task Completed', N'Task awaiting approval', NULL,
                LEFT(N'Task "'+@Title+N'" completed by '+ISNULL(@who,N'?')+N' — awaiting approval ('+ISNULL(@apprName,N'?')+N')',300),
                CONVERT(VARCHAR(50),@UserId), GETDATE());
    END
    ELSE
    BEGIN
        UPDATE dbo.Finance_TicketTasks SET Status=N'Completed', CompletedDate=GETDATE(), ModifiedDate=GETDATE() WHERE TaskId=@TaskId;
        INSERT INTO dbo.WO_update_history (WOID, Field_name, Field_desc, Old_value, New_nValue, Updated_by, Updated_on)
        VALUES (@Parent, N'Task Completed', N'Task completed', NULL,
                LEFT(N'Task "'+@Title+N'" completed by '+ISNULL(@who,N'?'),300),
                CONVERT(VARCHAR(50),@UserId), GETDATE());
    END
END
GO
