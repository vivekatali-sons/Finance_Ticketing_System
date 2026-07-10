-- Reassign + cancel with a reason, and SLA recalculation on task reassignment.
--  * Task reassign: hands the task to a new user, RESETS the task SLA from now
--    (the new owner gets a fresh window), keeps the ticket due covering it, and
--    records the reason.
--  * Task cancel: closes a task that is no longer needed, with a reason.
--  * Ticket (technician) reassign: now records a reason too.
-- All three write a clear audit row to WO_update_history (timeline + history).
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

CREATE OR ALTER PROCEDURE dbo.usp_FinanceTask_Reassign
    @TaskId BIGINT, @NewUserId INT, @ModifiedBy INT = NULL, @Reason NVARCHAR(500) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Parent BIGINT, @Title NVARCHAR(500), @Old INT, @Status NVARCHAR(30), @SlaText NVARCHAR(50), @Due DATETIME;
    SELECT @Parent=ParentWorkOrderId, @Title=Title, @Old=AssignedToUserId, @Status=Status, @SlaText=SlaText, @Due=DueDate
    FROM dbo.Finance_TicketTasks WHERE TaskId=@TaskId;
    IF @Parent IS NULL THROW 50030,'Task not found.',1;
    IF @Status IN (N'Completed', N'Cancelled') THROW 50034,'A closed task cannot be reassigned.',1;
    IF NOT EXISTS (SELECT 1 FROM dbo.Users WHERE UserId=@NewUserId AND IsActive=1) THROW 50031,'No active assignee available.',1;

    DECLARE @oldN NVARCHAR(200)=(SELECT FullName FROM dbo.Users WHERE UserId=@Old);
    DECLARE @newN NVARCHAR(200)=(SELECT FullName FROM dbo.Users WHERE UserId=@NewUserId);
    DECLARE @Now DATETIME = GETDATE();

    -- SLA recalculation: parse the leading number out of SlaText (e.g. '3Days' -> 3)
    -- and re-derive the due date from now in working days. Hour-based SLAs are left as-is.
    DECLARE @digits NVARCHAR(20) = LEFT(@SlaText, PATINDEX('%[^0-9]%', ISNULL(@SlaText,'') + 'X') - 1);
    DECLARE @SlaDays INT = TRY_CAST(NULLIF(@digits, '') AS INT);
    DECLARE @NewDue DATETIME = @Due;
    DECLARE @Recalc BIT = 0;
    IF @SlaDays IS NOT NULL AND @SlaDays > 0 AND ISNULL(@SlaText,'') NOT LIKE '%Hour%'
    BEGIN
        EXEC dbo.usp_Finance_PreviewDueDate @SlaDays=@SlaDays, @StartDate=@Now, @DueDate=@NewDue OUTPUT;
        SET @Recalc = 1;
    END

    UPDATE dbo.Finance_TicketTasks SET AssignedToUserId=@NewUserId, DueDate=@NewDue, ModifiedDate=@Now WHERE TaskId=@TaskId;

    -- Keep the parent ticket due date covering the recalculated task due.
    IF @NewDue IS NOT NULL
        UPDATE dbo.WorkOrder
        SET DUEBYTIME = CASE WHEN DUEBYTIME IS NULL OR DUEBYTIME < @NewDue THEN @NewDue ELSE DUEBYTIME END
        WHERE WORKORDERID=@Parent;

    INSERT INTO dbo.WO_update_history (WOID, Field_name, Field_desc, Old_value, New_nValue, Updated_by, Updated_on)
    VALUES (@Parent, N'Task Reassigned', N'Task reassigned', @oldN,
            LEFT(N'Task "'+@Title+N'" reassigned from '+ISNULL(@oldN,N'(unassigned)')+N' to '+ISNULL(@newN,N'?')
                 + ISNULL(N' | Reason: '+NULLIF(@Reason,N''), N'')
                 + CASE WHEN @Recalc=1 THEN N' | SLA reset, due '+CONVERT(VARCHAR(20),@NewDue,106) ELSE N'' END, 300),
            CONVERT(VARCHAR(50),@ModifiedBy), @Now);
END
GO

CREATE OR ALTER PROCEDURE dbo.usp_FinanceTask_Cancel
    @TaskId BIGINT, @UserId INT, @Reason NVARCHAR(500) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Parent BIGINT, @Title NVARCHAR(500), @Status NVARCHAR(30);
    SELECT @Parent=ParentWorkOrderId, @Title=Title, @Status=Status FROM dbo.Finance_TicketTasks WHERE TaskId=@TaskId;
    IF @Parent IS NULL THROW 50030,'Task not found.',1;
    IF @Status IN (N'Completed', N'Cancelled') THROW 50034,'Task is already closed.',1;

    DECLARE @who NVARCHAR(200)=(SELECT FullName FROM dbo.Users WHERE UserId=@UserId);
    UPDATE dbo.Finance_TicketTasks SET Status=N'Cancelled', AwaitingApprovalSince=NULL, ModifiedDate=GETDATE() WHERE TaskId=@TaskId;

    INSERT INTO dbo.WO_update_history (WOID, Field_name, Field_desc, Old_value, New_nValue, Updated_by, Updated_on)
    VALUES (@Parent, N'Task Cancelled', N'Task cancelled', NULL,
            LEFT(N'Task "'+@Title+N'" cancelled by '+ISNULL(@who,N'?')+ISNULL(N' | Reason: '+NULLIF(@Reason,N''), N''),300),
            CONVERT(VARCHAR(50),@UserId), GETDATE());
END
GO

-- Ticket (technician) reassignment, now with a reason and a user-id audit stamp.
CREATE OR ALTER PROCEDURE [dbo].[usp_WorkOrder_AssignConsultant]
    @WorkOrderId BIGINT,
    @TechnicianId BIGINT,
    @ModifiedBy BIGINT = NULL,
    @Reason NVARCHAR(500) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @OldTechnicianId BIGINT, @CategoryId BIGINT;
    SELECT @OldTechnicianId = TECHNICIANID, @CategoryId = CATEGORYID
    FROM dbo.WorkOrder WHERE WORKORDERID = @WorkOrderId;

    IF @OldTechnicianId IS NULL OR @OldTechnicianId <> @TechnicianId
    BEGIN
        DECLARE @OldName NVARCHAR(200), @NewName NVARCHAR(200);
        SELECT @OldName = TECHNICIAN_NAME FROM dbo.Technicians WHERE TECHNICIANID = @OldTechnicianId;
        SELECT @NewName = TECHNICIAN_NAME FROM dbo.Technicians WHERE TECHNICIANID = @TechnicianId;
        INSERT INTO dbo.WO_update_history (WOID, Field_name, Old_value, New_nValue, Updated_by, Updated_on)
        VALUES (@WorkOrderId, 'Technician', ISNULL(@OldName, '(Unassigned)'),
                @NewName + ISNULL(N' | Reason: ' + NULLIF(@Reason, N''), N''),
                CONVERT(VARCHAR(50), @ModifiedBy), GETDATE());
    END

    UPDATE dbo.WorkOrder SET TECHNICIANID = @TechnicianId, MODIFIEDTIME = GETDATE() WHERE WORKORDERID = @WorkOrderId;

    IF @CategoryId IS NOT NULL
    BEGIN
        IF EXISTS (SELECT 1 FROM dbo.CategoryAssignmentTracker WHERE CategoryId = @CategoryId)
            UPDATE dbo.CategoryAssignmentTracker SET LastAssignedTechnicianId = @TechnicianId, LastAssignedDate = GETDATE() WHERE CategoryId = @CategoryId;
        ELSE
            INSERT INTO dbo.CategoryAssignmentTracker (CategoryId, LastAssignedTechnicianId, LastAssignedDate) VALUES (@CategoryId, @TechnicianId, GETDATE());
    END

    SELECT @@ROWCOUNT AS RowsAffected;
END
GO
