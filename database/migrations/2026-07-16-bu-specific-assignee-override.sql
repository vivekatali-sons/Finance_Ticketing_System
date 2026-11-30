-- 2026-07-16 | BU-specific category assignee override (NBV + BDP Report -> Yashora per BU).
-- FA nodes NBV few/Bulk Vehicle (435/436) + Reports/BDP Report (440) are BU-agnostic, so
-- 'Yashora for ASMD/IEMM/GSMD/ASRE, others -> Prathap' needed a BU-aware override. New table
-- Finance_TaxonomyBuOverrideAssignee is checked FIRST by usp_Finance_ResolveAssignee, then
-- the existing per-node override, then Section+BU. Additive: only fires when a row exists.
-- NBV default override changed Ameer->Prathap (the 'rest all BUs' owner). BDP default kept.
-- Verified: 15/15 node x BU resolutions correct. APPLIED LIVE 2026-07-16. Requested by Ameer
-- (re: tickets 2026-001164 / 2026-001172).

IF OBJECT_ID('dbo.Finance_TaxonomyBuOverrideAssignee','U') IS NULL
CREATE TABLE dbo.Finance_TaxonomyBuOverrideAssignee (
    Id INT IDENTITY(1,1) PRIMARY KEY, TaxonomyId BIGINT NOT NULL, BusinessUnitId BIGINT NOT NULL,
    AssigneeUserId INT NOT NULL, BackupUserId INT NULL, IsActive BIT NOT NULL DEFAULT(1),
    CONSTRAINT UQ_FTBOA UNIQUE (TaxonomyId, BusinessUnitId));
GO

-- 3. Resolver: make node-level override leave-aware (primary -> backup when on leave).
--    Preserves FA single-assignee overrides (BackupUserId NULL => no fallback, same as before).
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
    DECLARE @SectionId INT, @Today DATE = CAST(GETDATE() AS DATE);
    SELECT @SectionId = SectionId FROM dbo.Finance_Taxonomy WHERE TaxonomyId = @TaxonomyId;
    IF @SectionId IS NULL RETURN;
    -- BU-SPECIFIC category override (highest precedence): e.g. NBV assigned to different
    -- people per business unit. Only fires when a row exists for THIS taxonomy+BU.
    DECLARE @bPrim BIGINT, @bBack BIGINT;
    IF @BusinessUnitId IS NOT NULL
        SELECT @bPrim = AssigneeUserId, @bBack = BackupUserId
        FROM dbo.Finance_TaxonomyBuOverrideAssignee
        WHERE TaxonomyId = @TaxonomyId AND BusinessUnitId = @BusinessUnitId AND IsActive = 1;
    IF @bPrim IS NOT NULL
    BEGIN
        IF EXISTS (SELECT 1 FROM dbo.Users u WHERE u.UserId=@bPrim AND u.IsActive=1 AND ISNULL(u.IsOnLeave,0)=0
                   AND NOT EXISTS (SELECT 1 FROM dbo.Finance_TechnicianLeave l WHERE l.UserId=@bPrim AND @Today BETWEEN l.FromDate AND l.ToDate))
            SET @UserId = @bPrim;
        ELSE IF @bBack IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.Users u WHERE u.UserId=@bBack AND u.IsActive=1 AND ISNULL(u.IsOnLeave,0)=0
                   AND NOT EXISTS (SELECT 1 FROM dbo.Finance_TechnicianLeave l WHERE l.UserId=@bBack AND @Today BETWEEN l.FromDate AND l.ToDate))
            SET @UserId = @bBack;
        ELSE SET @UserId = @bPrim;
    END
    DECLARE @oPrim BIGINT, @oBack BIGINT;
    IF @UserId IS NULL
        SELECT @oPrim = AssigneeUserId, @oBack = BackupUserId
        FROM dbo.Finance_TaxonomyOverrideAssignee WHERE TaxonomyId = @TaxonomyId AND IsActive = 1;
    IF @UserId IS NULL AND @oPrim IS NOT NULL
    BEGIN
        IF EXISTS (SELECT 1 FROM dbo.Users u WHERE u.UserId = @oPrim AND u.IsActive = 1 AND ISNULL(u.IsOnLeave,0) = 0
                   AND NOT EXISTS (SELECT 1 FROM dbo.Finance_TechnicianLeave l WHERE l.UserId = @oPrim AND @Today BETWEEN l.FromDate AND l.ToDate))
            SET @UserId = @oPrim;
        ELSE IF @oBack IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.Users u WHERE u.UserId = @oBack AND u.IsActive = 1 AND ISNULL(u.IsOnLeave,0) = 0
                   AND NOT EXISTS (SELECT 1 FROM dbo.Finance_TechnicianLeave l WHERE l.UserId = @oBack AND @Today BETWEEN l.FromDate AND l.ToDate))
            SET @UserId = @oBack;
        ELSE SET @UserId = @oPrim;
    END
    IF @UserId IS NULL AND @BusinessUnitId IS NOT NULL
    BEGIN
        DECLARE @Primary BIGINT, @Backup BIGINT;
        SELECT @Primary = PrimaryUserId, @Backup = BackupUserId
        FROM dbo.Finance_SectionBuAssignee WHERE SectionId = @SectionId AND BusinessUnitId = @BusinessUnitId AND IsActive = 1;
        IF @Primary IS NOT NULL
        BEGIN
            IF EXISTS (SELECT 1 FROM dbo.Users u WHERE u.UserId = @Primary AND u.IsActive = 1 AND ISNULL(u.IsOnLeave, 0) = 0
                       AND NOT EXISTS (SELECT 1 FROM dbo.Finance_TechnicianLeave l WHERE l.UserId = @Primary AND @Today BETWEEN l.FromDate AND l.ToDate))
                SET @UserId = @Primary;
            ELSE IF @Backup IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.Users u WHERE u.UserId = @Backup AND u.IsActive = 1 AND ISNULL(u.IsOnLeave, 0) = 0
                       AND NOT EXISTS (SELECT 1 FROM dbo.Finance_TechnicianLeave l WHERE l.UserId = @Backup AND @Today BETWEEN l.FromDate AND l.ToDate))
                SET @UserId = @Backup;
            ELSE SET @UserId = @Primary;
        END
    END
    IF @UserId IS NOT NULL SET @Name = (SELECT FullName FROM dbo.Users WHERE UserId = @UserId);
END
GO
-- Data: NBV(435,436)+BDP(440) -> Yashora(1063) for ASMD(1011),IEMM(1012),GSMD(1013),ASRE(1004); NBV default -> Prathap(1062).
