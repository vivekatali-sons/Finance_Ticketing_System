-- 4. Block resolve while any task is open OR on hold.
CREATE OR ALTER PROCEDURE [dbo].[usp_WorkOrder_UpdateStatus]
    @WorkOrderId BIGINT,
    @StatusId BIGINT,
    @Resolution NVARCHAR(MAX) = NULL,
    @OnHoldReason NVARCHAR(MAX) = NULL,
    @CancelledReason NVARCHAR(MAX) = NULL,
    @ReopenReason NVARCHAR(MAX) = NULL,
    @ModifiedBy BIGINT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @PreviousStatusId BIGINT;
    DECLARE @NewStatusId BIGINT;
    DECLARE @InProgressStatusId BIGINT;
    DECLARE @OnHoldStatusId BIGINT;
    DECLARE @ClosedStatusId BIGINT;
    DECLARE @ResolvedStatusId BIGINT;
    DECLARE @CancelledStatusId BIGINT;

    SELECT @NewStatusId = STATUSID FROM dbo.StatusDefinition WHERE STATUSNAME LIKE '%Open%' OR STATUSNAME LIKE '%New%';
    SELECT @InProgressStatusId = STATUSID FROM dbo.StatusDefinition WHERE STATUSNAME LIKE '%Progress%';
    SELECT @OnHoldStatusId = STATUSID FROM dbo.StatusDefinition WHERE STATUSNAME LIKE '%Hold%';
    SELECT @ClosedStatusId = STATUSID FROM dbo.StatusDefinition WHERE STATUSNAME LIKE '%Closed%';
    SELECT @ResolvedStatusId = STATUSID FROM dbo.StatusDefinition WHERE STATUSNAME LIKE '%Resolved%';
    DECLARE @CompletedStatusId BIGINT = (SELECT STATUSID FROM dbo.StatusDefinition WHERE STATUSNAME = N'Completed');
    SELECT @CancelledStatusId = STATUSID FROM dbo.StatusDefinition WHERE STATUSNAME LIKE '%Cancel%';

    SELECT @PreviousStatusId = STATUSID FROM dbo.WorkOrder WHERE WORKORDERID = @WorkOrderId;

    -- Guard: cannot resolve/close/complete while tasks are still open OR on hold.
    DECLARE @TargetStatusName NVARCHAR(100) = (SELECT STATUSNAME FROM dbo.StatusDefinition WHERE STATUSID = @StatusId);
    IF (@TargetStatusName LIKE '%Resolv%' OR @TargetStatusName LIKE '%Clos%' OR @TargetStatusName LIKE '%Complet%')
       AND EXISTS (SELECT 1 FROM dbo.Finance_TicketTasks
                   WHERE ParentWorkOrderId = @WorkOrderId AND Status IN (N'Pending', N'In Progress', N'Awaiting Approval', N'On Hold'))
        THROW 50040, 'This ticket has open or on-hold tasks. Complete or cancel them before resolving the ticket.', 1;

    -- On-Hold: opening a hold record
    IF @StatusId = @OnHoldStatusId AND @PreviousStatusId <> @OnHoldStatusId
    BEGIN
        INSERT INTO dbo.WorkOrder_OnHoldHistory (WorkOrderId, HoldStartTime, Reason, HeldByUserId, CreatedDate)
        VALUES (@WorkOrderId, GETDATE(), @OnHoldReason, @ModifiedBy, GETDATE());
    END

    -- Resuming from On-Hold: close record + extend due date by hold business minutes
    IF @PreviousStatusId = @OnHoldStatusId AND @StatusId <> @OnHoldStatusId
    BEGIN
        DECLARE @HoldStartTime DATETIME;
        DECLARE @HoldEndNow DATETIME = GETDATE();
        SELECT TOP 1 @HoldStartTime = HoldStartTime FROM dbo.WorkOrder_OnHoldHistory WHERE WorkOrderId = @WorkOrderId AND HoldEndTime IS NULL;
        UPDATE dbo.WorkOrder_OnHoldHistory
        SET HoldEndTime = @HoldEndNow, HoldDurationMinutes = DATEDIFF(MINUTE, HoldStartTime, @HoldEndNow), ResumedByUserId = @ModifiedBy
        WHERE WorkOrderId = @WorkOrderId AND HoldEndTime IS NULL;

        DECLARE @CurrentDueDate DATETIME;
        SELECT @CurrentDueDate = DUEBYTIME FROM dbo.WorkOrder WHERE WORKORDERID = @WorkOrderId;
        IF @CurrentDueDate IS NOT NULL AND @HoldStartTime IS NOT NULL
        BEGIN
            DECLARE @HoldBusinessMinutes INT = 0;
            EXEC dbo.usp_CalculateBusinessHours @FromDate = @HoldStartTime, @ToDate = @HoldEndNow, @BusinessMinutes = @HoldBusinessMinutes OUTPUT;
            IF @HoldBusinessMinutes > 0
            BEGIN
                DECLARE @NewDueDate DATETIME;
                EXEC dbo.usp_CalculateDueDate @StartDate = @CurrentDueDate, @SLAMinutes = @HoldBusinessMinutes, @DueDate = @NewDueDate OUTPUT;
                INSERT INTO dbo.WO_update_history (WOID, Field_name, Old_value, New_nValue, Updated_by, Updated_on)
                VALUES (@WorkOrderId, 'DueDate', CONVERT(NVARCHAR(50), @CurrentDueDate, 120), CONVERT(NVARCHAR(50), @NewDueDate, 120), @ModifiedBy, GETDATE());
                UPDATE dbo.WorkOrder SET DUEBYTIME = @NewDueDate WHERE WORKORDERID = @WorkOrderId;
            END
        END
    END

    -- Reopen history
    IF @PreviousStatusId = @ResolvedStatusId AND @StatusId IN (@NewStatusId, @InProgressStatusId)
    BEGIN
        INSERT INTO dbo.WorkOrder_ReopenHistory (WorkOrderId, ReopenedDateTime, ReopenedByUserId, PreviousStatusId, NewStatusId, Reason, CreatedDate)
        VALUES (@WorkOrderId, GETDATE(), @ModifiedBy, @PreviousStatusId, @StatusId, @ReopenReason, GETDATE());
    END

    -- Status change history
    IF @PreviousStatusId <> @StatusId
    BEGIN
        DECLARE @OldStatusName NVARCHAR(100), @NewStatusName NVARCHAR(100);
        SELECT @OldStatusName = STATUSNAME FROM dbo.StatusDefinition WHERE STATUSID = @PreviousStatusId;
        SELECT @NewStatusName = STATUSNAME FROM dbo.StatusDefinition WHERE STATUSID = @StatusId;
        INSERT INTO dbo.WO_update_history (WOID, Field_name, Old_value, New_nValue, Updated_by, Updated_on)
        VALUES (@WorkOrderId, 'Status', @OldStatusName, @NewStatusName, @ModifiedBy, GETDATE());
    END

    UPDATE dbo.WorkOrder
    SET STATUSID = @StatusId,
        Resolution = CASE WHEN @Resolution IS NOT NULL THEN @Resolution ELSE Resolution END,
        On_Hold_Reason = CASE WHEN @StatusId = @OnHoldStatusId THEN COALESCE(@OnHoldReason, On_Hold_Reason) ELSE On_Hold_Reason END,
        CancelledReason = CASE WHEN @StatusId = @CancelledStatusId THEN COALESCE(@CancelledReason, CancelledReason) ELSE CancelledReason END,
        RESOLVEDTIME = CASE WHEN @StatusId = @ResolvedStatusId AND @PreviousStatusId <> @ResolvedStatusId THEN GETDATE() ELSE RESOLVEDTIME END,
        COMPLETEDTIME = CASE WHEN @StatusId IN (@ClosedStatusId, @CompletedStatusId) AND @PreviousStatusId NOT IN (@ClosedStatusId, @CompletedStatusId) THEN GETDATE() ELSE COMPLETEDTIME END,
        Modify_by = @ModifiedBy,
        MODIFIEDTIME = GETDATE()
    WHERE WORKORDERID = @WorkOrderId;

    SELECT @@ROWCOUNT AS RowsAffected;
END