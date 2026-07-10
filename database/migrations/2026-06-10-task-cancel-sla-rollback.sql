-- On task cancel, remove the SLA that task added to the ticket due date, so an
-- optional task can't be used to inflate the ticket SLA and then be cancelled.
-- Mirrors usp_Finance_PreviewDueDate by subtracting the task's SLA in working
-- days (UAE Fri/Sat weekend) from the ticket due. Logged to the timeline.
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

CREATE OR ALTER PROCEDURE dbo.usp_FinanceTask_Cancel
    @TaskId BIGINT, @UserId INT, @Reason NVARCHAR(500) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Parent BIGINT, @Title NVARCHAR(500), @Status NVARCHAR(30), @IsMandatory BIT, @SlaText NVARCHAR(50);
    SELECT @Parent=ParentWorkOrderId, @Title=Title, @Status=Status, @IsMandatory=IsMandatory, @SlaText=SlaText
    FROM dbo.Finance_TicketTasks WHERE TaskId=@TaskId;
    IF @Parent IS NULL THROW 50030,'Task not found.',1;
    IF @Status IN (N'Completed', N'Cancelled') THROW 50034,'Task is already closed.',1;
    IF @IsMandatory = 1 THROW 50035,'A mandatory task cannot be cancelled.',1;

    DECLARE @who NVARCHAR(200)=(SELECT FullName FROM dbo.Users WHERE UserId=@UserId);
    UPDATE dbo.Finance_TicketTasks SET Status=N'Cancelled', AwaitingApprovalSince=NULL, ModifiedDate=GETDATE() WHERE TaskId=@TaskId;

    -- Roll back the SLA this task added to the ticket due date.
    DECLARE @digits NVARCHAR(20) = LEFT(@SlaText, PATINDEX('%[^0-9]%', ISNULL(@SlaText,'') + 'X') - 1);
    DECLARE @SlaDays INT = TRY_CAST(NULLIF(@digits,'') AS INT);
    DECLARE @Note NVARCHAR(80) = N'';
    IF @SlaDays IS NOT NULL AND @SlaDays > 0 AND ISNULL(@SlaText,'') NOT LIKE '%Hour%'
    BEGIN
        DECLARE @Due DATETIME = (SELECT DUEBYTIME FROM dbo.WorkOrder WHERE WORKORDERID=@Parent);
        IF @Due IS NOT NULL
        BEGIN
            DECLARE @removed INT = 0;
            WHILE @removed < @SlaDays
            BEGIN
                SET @Due = DATEADD(DAY, -1, @Due);
                IF DATENAME(WEEKDAY, @Due) NOT IN ('Friday','Saturday') SET @removed += 1;
            END
            UPDATE dbo.WorkOrder SET DUEBYTIME=@Due WHERE WORKORDERID=@Parent;
            SET @Note = N' | SLA removed, due ' + CONVERT(VARCHAR(20), @Due, 106);
        END
    END

    INSERT INTO dbo.WO_update_history (WOID, Field_name, Field_desc, Old_value, New_nValue, Updated_by, Updated_on)
    VALUES (@Parent, N'Task Cancelled', N'Task cancelled', NULL,
            LEFT(N'Task "'+@Title+N'" cancelled by '+ISNULL(@who,N'?')+ISNULL(N' | Reason: '+NULLIF(@Reason,N''), N'') + @Note, 300),
            CONVERT(VARCHAR(50),@UserId), GETDATE());
END
GO
