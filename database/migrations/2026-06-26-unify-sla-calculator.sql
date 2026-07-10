-- 2026-06-26  Unify ALL SLA due-date calculation onto ONE business-hours calculator.
-- Problem: the taxonomy SLA path (Finance_Taxonomy.SlaDays) computed the due date with
-- usp_Finance_PreviewDueDate, which only added business DAYS and kept the creation
-- time-of-day -- so a ticket created at 20:23 got a due date at 20:23, ignoring the
-- configured 08:30-18:00 working window AND holidays. Meanwhile the Finance_SLADefinition
-- path already used the correct calculator (usp_CalculateDueDate).
--
-- Fix: usp_Finance_PreviewDueDate now converts SLA-days -> business MINUTES using the
-- configured working-hours-per-day and DELEGATES to usp_CalculateDueDate (the single
-- source of truth for working hours / working days / holidays). Every SLA path now
-- funnels through usp_CalculateDueDate:
--   * preview endpoint            -> usp_Finance_PreviewDueDate -> usp_CalculateDueDate
--   * usp_WorkOrder_Create (tax)  -> usp_Finance_PreviewDueDate -> usp_CalculateDueDate
--   * usp_WorkOrder_TriageAssign  -> usp_Finance_PreviewDueDate -> usp_CalculateDueDate
--   * usp_WorkOrder_Create (SLA)  -> usp_CalculateDueDate (already)
CREATE OR ALTER PROCEDURE dbo.usp_Finance_PreviewDueDate
    @SlaDays INT, @StartDate DATETIME = NULL, @DueDate DATETIME OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    IF @StartDate IS NULL SET @StartDate = GETDATE();
    SET @DueDate = @StartDate;
    IF @SlaDays IS NULL OR @SlaDays <= 0 RETURN;

    DECLARE @WH_Start TIME, @WH_End TIME;
    SELECT TOP 1 @WH_Start = ISNULL(StartTime, '09:00:00'), @WH_End = ISNULL(EndTime, '18:00:00')
    FROM dbo.WorkingHours;
    DECLARE @WorkMinsPerDay INT = DATEDIFF(MINUTE, @WH_Start, @WH_End);
    IF @WorkMinsPerDay IS NULL OR @WorkMinsPerDay <= 0 SET @WorkMinsPerDay = 540;

    DECLARE @Mins INT = @SlaDays * @WorkMinsPerDay;
    EXEC dbo.usp_CalculateDueDate @StartDate = @StartDate, @SLAMinutes = @Mins, @DueDate = @DueDate OUTPUT;
END
