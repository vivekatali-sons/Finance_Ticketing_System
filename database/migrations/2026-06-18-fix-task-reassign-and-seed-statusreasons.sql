-- ============================================================================
-- Fix 1: usp_FinanceTask_Reassign was missing the @Reason parameter the backend
--        passes (Dapper -> "too many arguments" -> 500 on task reassign).
--        Add @Reason and record it in the history note.
-- Fix 2: Seed StatusReasonDefinition (On-Hold reasons for StatusId=2, + the
--        cancel-reason set for StatusId=602) which was never loaded here, so the
--        "Put on hold" reason dropdown was empty. Idempotent.
-- ============================================================================

CREATE OR ALTER PROCEDURE dbo.usp_FinanceTask_Reassign
    @TaskId BIGINT, @NewUserId INT, @ModifiedBy INT = NULL, @Reason NVARCHAR(500) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Parent BIGINT, @Title NVARCHAR(500), @Old INT, @Status NVARCHAR(30);
    SELECT @Parent=ParentWorkOrderId, @Title=Title, @Old=AssignedToUserId, @Status=Status
    FROM dbo.Finance_TicketTasks WHERE TaskId=@TaskId;
    IF @Parent IS NULL THROW 50030,'Task not found.',1;
    IF @Status IN (N'Completed', N'Cancelled') THROW 50034,'A closed task cannot be reassigned.',1;
    IF NOT EXISTS (SELECT 1 FROM dbo.Users WHERE UserId=@NewUserId AND IsActive=1) THROW 50031,'No active assignee available.',1;

    DECLARE @oldN NVARCHAR(200)=(SELECT FullName FROM dbo.Users WHERE UserId=@Old);
    DECLARE @newN NVARCHAR(200)=(SELECT FullName FROM dbo.Users WHERE UserId=@NewUserId);

    UPDATE dbo.Finance_TicketTasks SET AssignedToUserId=@NewUserId, ModifiedDate=GETDATE() WHERE TaskId=@TaskId;

    INSERT INTO dbo.WO_update_history (WOID, Field_name, Field_desc, Old_value, New_nValue, Updated_by, Updated_on)
    VALUES (@Parent, N'Task Reassigned', N'Task reassigned', @oldN,
            LEFT(N'Task "'+@Title+N'" reassigned from '+ISNULL(@oldN,N'(unassigned)')+N' to '+ISNULL(@newN,N'?')
                 + CASE WHEN @Reason IS NULL OR LTRIM(RTRIM(@Reason))=N'' THEN N'' ELSE N' | Reason: '+@Reason END, 300),
            CONVERT(VARCHAR(50),@ModifiedBy), GETDATE());
END
GO

-- Seed status reasons (idempotent by Id) ------------------------------------
SET IDENTITY_INSERT dbo.StatusReasonDefinition ON;
IF NOT EXISTS (SELECT 1 FROM dbo.StatusReasonDefinition WHERE Id=13) INSERT dbo.StatusReasonDefinition (Id,StatusId,ReasonText,DisplayOrder,IsActive,CreatedDate) VALUES (13,2,N'Waiting for Customer Response',1,1,GETDATE());
IF NOT EXISTS (SELECT 1 FROM dbo.StatusReasonDefinition WHERE Id=14) INSERT dbo.StatusReasonDefinition (Id,StatusId,ReasonText,DisplayOrder,IsActive,CreatedDate) VALUES (14,2,N'Pending Vendor Action',2,1,GETDATE());
IF NOT EXISTS (SELECT 1 FROM dbo.StatusReasonDefinition WHERE Id=15) INSERT dbo.StatusReasonDefinition (Id,StatusId,ReasonText,DisplayOrder,IsActive,CreatedDate) VALUES (15,2,N'Resource Unavailable',3,1,GETDATE());
IF NOT EXISTS (SELECT 1 FROM dbo.StatusReasonDefinition WHERE Id=16) INSERT dbo.StatusReasonDefinition (Id,StatusId,ReasonText,DisplayOrder,IsActive,CreatedDate) VALUES (16,2,N'Budget Approval Pending',4,1,GETDATE());
IF NOT EXISTS (SELECT 1 FROM dbo.StatusReasonDefinition WHERE Id=17) INSERT dbo.StatusReasonDefinition (Id,StatusId,ReasonText,DisplayOrder,IsActive,CreatedDate) VALUES (17,2,N'Awaiting Parts/Materials',5,1,GETDATE());
IF NOT EXISTS (SELECT 1 FROM dbo.StatusReasonDefinition WHERE Id=18) INSERT dbo.StatusReasonDefinition (Id,StatusId,ReasonText,DisplayOrder,IsActive,CreatedDate) VALUES (18,2,N'Scheduled for Later',6,1,GETDATE());
IF NOT EXISTS (SELECT 1 FROM dbo.StatusReasonDefinition WHERE Id=19) INSERT dbo.StatusReasonDefinition (Id,StatusId,ReasonText,DisplayOrder,IsActive,CreatedDate) VALUES (19,602,N'Duplicate Request',1,1,GETDATE());
IF NOT EXISTS (SELECT 1 FROM dbo.StatusReasonDefinition WHERE Id=20) INSERT dbo.StatusReasonDefinition (Id,StatusId,ReasonText,DisplayOrder,IsActive,CreatedDate) VALUES (20,602,N'No Longer Required',2,1,GETDATE());
IF NOT EXISTS (SELECT 1 FROM dbo.StatusReasonDefinition WHERE Id=21) INSERT dbo.StatusReasonDefinition (Id,StatusId,ReasonText,DisplayOrder,IsActive,CreatedDate) VALUES (21,602,N'Out of Scope',3,1,GETDATE());
IF NOT EXISTS (SELECT 1 FROM dbo.StatusReasonDefinition WHERE Id=22) INSERT dbo.StatusReasonDefinition (Id,StatusId,ReasonText,DisplayOrder,IsActive,CreatedDate) VALUES (22,602,N'Submitted in Error',4,1,GETDATE());
IF NOT EXISTS (SELECT 1 FROM dbo.StatusReasonDefinition WHERE Id=23) INSERT dbo.StatusReasonDefinition (Id,StatusId,ReasonText,DisplayOrder,IsActive,CreatedDate) VALUES (23,602,N'Requester Withdrawn',5,1,GETDATE());
IF NOT EXISTS (SELECT 1 FROM dbo.StatusReasonDefinition WHERE Id=24) INSERT dbo.StatusReasonDefinition (Id,StatusId,ReasonText,DisplayOrder,IsActive,CreatedDate) VALUES (24,602,N'Unable to Reproduce',6,1,GETDATE());
SET IDENTITY_INSERT dbo.StatusReasonDefinition OFF;
GO
