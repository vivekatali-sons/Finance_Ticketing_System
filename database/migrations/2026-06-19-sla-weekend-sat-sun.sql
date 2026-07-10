-- SLA working calendar: weekend changed from Fri+Sat to Sat+Sun (work Mon-Fri).
-- usp_Finance_PreviewDueDate (and any SP hardcoding the weekend) now skips
-- Saturday+Sunday; WorkingHours day-flags updated to match. A 3-day SLA from a
-- Friday now lands on the following Wednesday (was Tuesday).
CREATE OR ALTER PROCEDURE dbo.usp_Finance_PreviewDueDate
    @SlaDays INT, @StartDate DATETIME = NULL, @DueDate DATETIME OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    IF @StartDate IS NULL SET @StartDate = GETDATE();
    SET @DueDate = @StartDate;
    IF @SlaDays IS NULL OR @SlaDays <= 0 RETURN;
    DECLARE @added INT = 0;
    WHILE @added < @SlaDays
    BEGIN
        SET @DueDate = DATEADD(DAY, 1, @DueDate);
        IF DATENAME(WEEKDAY, @DueDate) NOT IN ('Saturday','Sunday') SET @added = @added + 1;
    END
END
GO
UPDATE dbo.WorkingHours SET MondayWorking=1,TuesdayWorking=1,WednesdayWorking=1,ThursdayWorking=1,FridayWorking=1,SaturdayWorking=0,SundayWorking=0;
GO
