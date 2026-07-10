-- ============================================================================
-- 2026-06-10  ·  Task auto-assignment (round-robin to a Users.UserId)
-- ============================================================================
-- Tasks assign to a Users.UserId (not a Technicians id). This maps every
-- Finance_TaxonomyAssignee row to a Users.UserId so task auto-assignment can
-- round-robin the same imported pool the tickets use:
--   1. AssigneeUserId column on Finance_TaxonomyAssignee.
--   2. Populated: provisioned staff via Technicians email / name; everyone
--      still unresolved falls back to Ahmad Basil / Jeanar (alternating) so a
--      task always has a valid assignee.
--   3. usp_Finance_Taxonomy_NextUser: round-robins among rows with a UserId.
--   4. usp_FinanceTask_Create: when no assignee is passed, auto-assigns via the
--      pool; final fallback = Ahmad Basil if the item has no pool at all.
-- Idempotent.
-- ============================================================================
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

IF NOT EXISTS (SELECT 1 FROM sys.columns WHERE object_id=OBJECT_ID('dbo.Finance_TaxonomyAssignee') AND name='AssigneeUserId')
    ALTER TABLE dbo.Finance_TaxonomyAssignee ADD AssigneeUserId BIGINT NULL;
GO

-- (re)resolve everyone from scratch so re-runs stay correct
UPDATE dbo.Finance_TaxonomyAssignee SET AssigneeUserId = NULL;

-- a) provisioned staff: technician email -> Users.Email
UPDATE a SET a.AssigneeUserId = u.UserId
FROM dbo.Finance_TaxonomyAssignee a
JOIN dbo.Technicians t ON t.TECHNICIANID = a.TechnicianId
JOIN dbo.Users u ON u.Email = t.Emp_EmailID AND u.IsActive = 1
WHERE a.AssigneeUserId IS NULL;

-- b) any remaining: exact name -> Users.FullName
UPDATE a SET a.AssigneeUserId = u.UserId
FROM dbo.Finance_TaxonomyAssignee a
JOIN dbo.Users u ON LOWER(LTRIM(RTRIM(u.FullName))) = LOWER(LTRIM(RTRIM(a.AssigneeName))) AND u.IsActive = 1
WHERE a.AssigneeUserId IS NULL;

-- c) still unresolved: split between Ahmad Basil and Jeanar
DECLARE @ahmad  BIGINT = (SELECT TOP 1 UserId FROM dbo.Users WHERE FullName = N'Ahmad Basil Salah Babaa'    AND IsActive = 1);
DECLARE @jeanar BIGINT = (SELECT TOP 1 UserId FROM dbo.Users WHERE FullName = N'Jeanar Malabanan Galicia'   AND IsActive = 1);
;WITH un AS (
    SELECT AssigneeId, ROW_NUMBER() OVER (ORDER BY AssigneeId) AS rn
    FROM dbo.Finance_TaxonomyAssignee WHERE AssigneeUserId IS NULL
)
UPDATE a SET a.AssigneeUserId = CASE WHEN un.rn % 2 = 1 THEN @ahmad ELSE @jeanar END
FROM dbo.Finance_TaxonomyAssignee a JOIN un ON un.AssigneeId = a.AssigneeId;
GO

-- ─── Round-robin next USER for a taxonomy leaf (tasks) ─────────────────────
IF OBJECT_ID('dbo.usp_Finance_Taxonomy_NextUser','P') IS NOT NULL DROP PROCEDURE dbo.usp_Finance_Taxonomy_NextUser;
GO
CREATE PROCEDURE dbo.usp_Finance_Taxonomy_NextUser
    @TaxonomyId BIGINT, @UserId BIGINT OUTPUT, @AssigneeName NVARCHAR(200) = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET @UserId = NULL; SET @AssigneeName = NULL;

    IF NOT EXISTS (SELECT 1 FROM dbo.Finance_TaxonomyAssignee WHERE TaxonomyId=@TaxonomyId AND IsActive=1 AND AssigneeUserId IS NOT NULL)
        RETURN;

    DECLARE @last INT = ISNULL((SELECT LastSeqNo FROM dbo.Finance_TaxonomyAssignTracker WHERE TaxonomyId=@TaxonomyId), 0);

    SELECT TOP 1 @UserId = AssigneeUserId, @AssigneeName = AssigneeName, @last = SeqNo
    FROM dbo.Finance_TaxonomyAssignee
    WHERE TaxonomyId=@TaxonomyId AND IsActive=1 AND AssigneeUserId IS NOT NULL AND SeqNo > @last
    ORDER BY SeqNo;

    IF @UserId IS NULL
        SELECT TOP 1 @UserId = AssigneeUserId, @AssigneeName = AssigneeName, @last = SeqNo
        FROM dbo.Finance_TaxonomyAssignee
        WHERE TaxonomyId=@TaxonomyId AND IsActive=1 AND AssigneeUserId IS NOT NULL
        ORDER BY SeqNo;

    IF EXISTS (SELECT 1 FROM dbo.Finance_TaxonomyAssignTracker WHERE TaxonomyId=@TaxonomyId)
        UPDATE dbo.Finance_TaxonomyAssignTracker SET LastSeqNo=@last WHERE TaxonomyId=@TaxonomyId;
    ELSE
        INSERT INTO dbo.Finance_TaxonomyAssignTracker (TaxonomyId, LastSeqNo) VALUES (@TaxonomyId, @last);
END
GO

-- ─── usp_FinanceTask_Create: optional assignee -> auto round-robin ─────────
IF OBJECT_ID('dbo.usp_FinanceTask_Create','P') IS NOT NULL DROP PROCEDURE dbo.usp_FinanceTask_Create;
GO
CREATE PROCEDURE [dbo].[usp_FinanceTask_Create]
    @ParentWorkOrderId BIGINT,
    @Title             NVARCHAR(500),
    @Description       NVARCHAR(MAX) = NULL,
    @CategoryId        BIGINT        = NULL,
    @SubCategoryId     BIGINT        = NULL,
    @ItemId            BIGINT        = NULL,
    @FinanceTaxonomyId BIGINT        = NULL,
    @AssignedToUserId  INT           = NULL,
    @CreatedByUserId   INT,
    @DueDate           DATETIME      = NULL,
    @NewTaskId         BIGINT        OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.WorkOrder WHERE WORKORDERID = @ParentWorkOrderId)
        THROW 50030, 'Parent ticket not found.', 1;

    DECLARE @SlaText NVARCHAR(50) = NULL, @SlaDays INT = 0, @SlaHours INT = 0;
    DECLARE @ComputedDue DATETIME = NULL, @Now DATETIME = GETDATE();

    IF @FinanceTaxonomyId IS NOT NULL
    BEGIN
        DECLARE @TaxDays INT = NULL;
        SELECT @TaxDays = SlaDays, @SlaText = SlaText FROM dbo.Finance_Taxonomy WHERE TaxonomyId = @FinanceTaxonomyId;
        IF @TaxDays IS NOT NULL AND @TaxDays > 0
            EXEC dbo.usp_Finance_PreviewDueDate @SlaDays=@TaxDays, @StartDate=@Now, @DueDate=@ComputedDue OUTPUT;

        -- Auto-assign (round-robin) when the caller did not pick a user.
        IF @AssignedToUserId IS NULL
        BEGIN
            DECLARE @AutoUser BIGINT = NULL, @nm NVARCHAR(200);
            EXEC dbo.usp_Finance_Taxonomy_NextUser @TaxonomyId=@FinanceTaxonomyId, @UserId=@AutoUser OUTPUT, @AssigneeName=@nm OUTPUT;
            SET @AssignedToUserId = @AutoUser;
        END
    END
    ELSE IF @ItemId IS NOT NULL
    BEGIN
        SELECT TOP 1 @SlaDays = ISNULL(fs.ResolutionDays,0), @SlaHours = ISNULL(fs.ResolutionHours,0)
        FROM dbo.Finance_SLADefinition fs WHERE fs.ItemId = @ItemId AND fs.IsActive = 1;
        IF @SlaDays > 0 OR @SlaHours > 0
        BEGIN
            SET @SlaText = CASE WHEN @SlaDays > 0 THEN CAST(@SlaDays AS NVARCHAR(10)) + N' Day' + CASE WHEN @SlaDays=1 THEN N'' ELSE N's' END
                                ELSE CAST(@SlaHours AS NVARCHAR(10)) + N' Hour' + CASE WHEN @SlaHours=1 THEN N'' ELSE N's' END END;
            DECLARE @WMpd INT = (SELECT TOP 1 DATEDIFF(MINUTE, ISNULL(StartTime,'09:00:00'), ISNULL(EndTime,'18:00:00')) FROM dbo.WorkingHours);
            IF @WMpd IS NULL OR @WMpd <= 0 SET @WMpd = 540;
            DECLARE @Mins INT = (@SlaDays*@WMpd)+(@SlaHours*60);
            IF @Mins > 0 EXEC dbo.usp_CalculateDueDate @StartDate=@Now, @SLAMinutes=@Mins, @DueDate=@ComputedDue OUTPUT;
        END
    END

    -- Final fallback so a task always has an assignee (e.g. items with no pool).
    IF @AssignedToUserId IS NULL
        SET @AssignedToUserId = (SELECT TOP 1 UserId FROM dbo.Users WHERE FullName = N'Ahmad Basil Salah Babaa' AND IsActive = 1);

    IF @AssignedToUserId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.Users WHERE UserId = @AssignedToUserId AND IsActive = 1)
        THROW 50031, 'No active assignee available for this task.', 1;

    DECLARE @FinalDue DATETIME = ISNULL(@DueDate, @ComputedDue);

    INSERT INTO dbo.Finance_TicketTasks
        (ParentWorkOrderId, Title, Description, CategoryId, SubCategoryId, ItemId, FinanceTaxonomyId,
         AssignedToUserId, CreatedByUserId, Status, DueDate, SlaText)
    VALUES
        (@ParentWorkOrderId, @Title, @Description, @CategoryId, @SubCategoryId, @ItemId, @FinanceTaxonomyId,
         @AssignedToUserId, @CreatedByUserId, N'Pending', @FinalDue, @SlaText);

    SET @NewTaskId = SCOPE_IDENTITY();
END
GO
