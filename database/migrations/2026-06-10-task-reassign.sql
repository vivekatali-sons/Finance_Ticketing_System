-- Task reassignment + the assignable-users picker behind it. Lets a task be
-- handed to a different user from the ticket detail page; logs to the timeline.
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

-- Active users that can own a task (excludes the system account).
CREATE OR ALTER PROCEDURE dbo.usp_Finance_AssignableUsers
AS
BEGIN
    SET NOCOUNT ON;
    SELECT UserId, FullName, ISNULL(NULLIF(Email,N''), Username) AS Email
    FROM dbo.Users
    WHERE IsActive = 1 AND UserId > 0
    ORDER BY FullName;
END
GO

CREATE OR ALTER PROCEDURE dbo.usp_FinanceTask_Reassign
    @TaskId BIGINT, @NewUserId INT, @ModifiedBy INT = NULL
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
            LEFT(N'Task "'+@Title+N'" reassigned from '+ISNULL(@oldN,N'(unassigned)')+N' to '+ISNULL(@newN,N'?'),300),
            CONVERT(VARCHAR(50),@ModifiedBy), GETDATE());
END
GO
