-- ============================================================================
-- Technician leaves (date ranges), managed under SLA Management > Holidays.
-- The BRS/FA assignment resolver treats a BU's primary owner as unavailable while
-- a leave covers TODAY (so the backup is assigned). Complements the manual
-- Users.IsOnLeave flag. Idempotent.
-- ============================================================================
IF OBJECT_ID('dbo.Finance_TechnicianLeave', 'U') IS NULL
    CREATE TABLE dbo.Finance_TechnicianLeave (
        LeaveId     INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_Finance_TechnicianLeave PRIMARY KEY,
        UserId      BIGINT NOT NULL,
        FromDate    DATE   NOT NULL,
        ToDate      DATE   NOT NULL,
        Reason      NVARCHAR(300) NULL,
        CreatedBy   BIGINT NULL,
        CreatedDate DATETIME NOT NULL CONSTRAINT DF_FinTechLeave_Created DEFAULT (GETDATE())
    );
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_FinTechLeave_User' AND object_id = OBJECT_ID('dbo.Finance_TechnicianLeave'))
    CREATE INDEX IX_FinTechLeave_User ON dbo.Finance_TechnicianLeave (UserId, FromDate, ToDate);
GO

CREATE OR ALTER PROCEDURE dbo.usp_TechnicianLeave_List
AS
BEGIN
    SET NOCOUNT ON;
    SELECT l.LeaveId, l.UserId, u.FullName AS UserName, l.FromDate, l.ToDate, l.Reason, l.CreatedDate,
           CASE WHEN CAST(GETDATE() AS DATE) BETWEEN l.FromDate AND l.ToDate THEN 1 ELSE 0 END AS IsCurrent
    FROM dbo.Finance_TechnicianLeave l
    LEFT JOIN dbo.Users u ON u.UserId = l.UserId
    ORDER BY l.FromDate DESC, l.LeaveId DESC;
END
GO

CREATE OR ALTER PROCEDURE dbo.usp_TechnicianLeave_Create
    @UserId BIGINT, @FromDate DATE, @ToDate DATE, @Reason NVARCHAR(300) = NULL,
    @CreatedBy BIGINT = NULL, @NewLeaveId INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    IF @ToDate < @FromDate SET @ToDate = @FromDate;
    INSERT INTO dbo.Finance_TechnicianLeave (UserId, FromDate, ToDate, Reason, CreatedBy)
    VALUES (@UserId, @FromDate, @ToDate, @Reason, @CreatedBy);
    SET @NewLeaveId = SCOPE_IDENTITY();
END
GO

CREATE OR ALTER PROCEDURE dbo.usp_TechnicianLeave_Delete
    @LeaveId INT
AS
BEGIN
    DELETE FROM dbo.Finance_TechnicianLeave WHERE LeaveId = @LeaveId;
END
GO

-- Resolver now treats "on leave today" (Finance_TechnicianLeave) as unavailable,
-- in addition to the manual Users.IsOnLeave flag and IsActive.
CREATE OR ALTER PROCEDURE dbo.usp_Finance_ResolveAssignee
    @TaxonomyId     BIGINT,
    @BusinessUnitId BIGINT,
    @UserId         BIGINT OUTPUT,
    @Name           NVARCHAR(200) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET @UserId = NULL; SET @Name = NULL;
    IF @TaxonomyId IS NULL RETURN;

    DECLARE @SectionId INT;
    SELECT @SectionId = SectionId FROM dbo.Finance_Taxonomy WHERE TaxonomyId = @TaxonomyId;
    IF @SectionId IS NULL RETURN;

    -- (a) Node-level override wins (e.g. FA Reports/Others -> Ameer, all BUs).
    SELECT @UserId = o.AssigneeUserId
    FROM dbo.Finance_TaxonomyOverrideAssignee o
    WHERE o.TaxonomyId = @TaxonomyId AND o.IsActive = 1;

    -- (b) BU-based primary; backup only when the primary is unavailable.
    IF @UserId IS NULL AND @BusinessUnitId IS NOT NULL
    BEGIN
        DECLARE @Primary BIGINT, @Backup BIGINT, @Today DATE = CAST(GETDATE() AS DATE);
        SELECT @Primary = PrimaryUserId, @Backup = BackupUserId
        FROM dbo.Finance_SectionBuAssignee
        WHERE SectionId = @SectionId AND BusinessUnitId = @BusinessUnitId AND IsActive = 1;

        IF @Primary IS NOT NULL
        BEGIN
            IF EXISTS (SELECT 1 FROM dbo.Users u WHERE u.UserId = @Primary AND u.IsActive = 1 AND ISNULL(u.IsOnLeave, 0) = 0
                       AND NOT EXISTS (SELECT 1 FROM dbo.Finance_TechnicianLeave l WHERE l.UserId = @Primary AND @Today BETWEEN l.FromDate AND l.ToDate))
                SET @UserId = @Primary;
            ELSE IF @Backup IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.Users u WHERE u.UserId = @Backup AND u.IsActive = 1 AND ISNULL(u.IsOnLeave, 0) = 0
                       AND NOT EXISTS (SELECT 1 FROM dbo.Finance_TechnicianLeave l WHERE l.UserId = @Backup AND @Today BETWEEN l.FromDate AND l.ToDate))
                SET @UserId = @Backup;
            ELSE
                SET @UserId = @Primary;   -- last resort: primary even if on leave
        END
    END

    IF @UserId IS NOT NULL
        SET @Name = (SELECT FullName FROM dbo.Users WHERE UserId = @UserId);
END
GO
