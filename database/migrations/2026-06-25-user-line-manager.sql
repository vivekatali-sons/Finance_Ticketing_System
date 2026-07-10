-- ============================================================================
-- Line manager per user — used for SLA escalation alerts (the manager is the
-- person notified when a ticket breaches / nears its SLA). Self-referencing
-- nullable column on Users + thread it through create/update/list SPs.
-- Idempotent.
-- ============================================================================
IF COL_LENGTH('dbo.Users','LineManagerUserId') IS NULL
    ALTER TABLE dbo.Users ADD LineManagerUserId INT NULL;
GO

CREATE OR ALTER PROCEDURE [dbo].[usp_User_Update]
    @UserId INT,
    @Email NVARCHAR(200) = NULL,
    @FullName NVARCHAR(200) = NULL,
    @RoleId INT,
    @IsActive BIT = 1,
    @LineManagerUserId INT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @RoleName NVARCHAR(50);
    SELECT @RoleName = RoleName FROM dbo.RoleDefinition WHERE RoleId = @RoleId;
    IF @RoleName IS NULL
    BEGIN
        RAISERROR('Invalid role specified.', 16, 1);
        RETURN;
    END
    -- A user cannot be their own line manager.
    IF @LineManagerUserId = @UserId SET @LineManagerUserId = NULL;

    UPDATE dbo.Users
    SET Email = @Email,
        FullName = @FullName,
        [Role] = @RoleName,
        RoleId = @RoleId,
        IsActive = @IsActive,
        LineManagerUserId = @LineManagerUserId
    WHERE UserId = @UserId;

    SELECT @@ROWCOUNT AS RowsAffected;
END
GO

CREATE OR ALTER PROCEDURE [dbo].[usp_User_Create]
    @Username NVARCHAR(100),
    @PasswordHash NVARCHAR(500),
    @Email NVARCHAR(200) = NULL,
    @FullName NVARCHAR(200) = NULL,
    @RoleId INT,
    @LineManagerUserId INT = NULL,
    @NewUserId INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM dbo.Users WHERE Username = @Username)
    BEGIN
        RAISERROR('A user with this username already exists.', 16, 1);
        RETURN;
    END
    DECLARE @RoleName NVARCHAR(50);
    SELECT @RoleName = RoleName FROM dbo.RoleDefinition WHERE RoleId = @RoleId;
    IF @RoleName IS NULL
    BEGIN
        RAISERROR('Invalid role specified.', 16, 1);
        RETURN;
    END

    INSERT INTO dbo.Users (Username, PasswordHash, Email, FullName, [Role], RoleId, IsActive, CreatedDate, LineManagerUserId)
    VALUES (@Username, @PasswordHash, @Email, @FullName, @RoleName, @RoleId, 1, GETDATE(), @LineManagerUserId);

    SET @NewUserId = SCOPE_IDENTITY();
END
GO

CREATE OR ALTER PROCEDURE [dbo].[usp_User_List]
    @Page INT = 1,
    @PageSize INT = 20,
    @SearchTerm NVARCHAR(200) = NULL,
    @Role NVARCHAR(50) = NULL,
    @IsActive BIT = NULL,
    @SortBy NVARCHAR(50) = 'CreatedDate',
    @SortDirection NVARCHAR(4) = 'DESC',
    @TotalCount INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Offset INT = (@Page - 1) * @PageSize;

    SELECT @TotalCount = COUNT(*)
    FROM dbo.Users u
    WHERE (@SearchTerm IS NULL OR u.Username LIKE '%' + @SearchTerm + '%'
           OR u.FullName LIKE '%' + @SearchTerm + '%' OR u.Email LIKE '%' + @SearchTerm + '%')
      AND (@Role IS NULL OR u.[Role] = @Role)
      AND (@IsActive IS NULL OR u.IsActive = @IsActive);

    SELECT
        u.UserId,
        u.Username,
        u.Email,
        u.FullName,
        u.[Role],
        u.RoleId,
        u.IsActive,
        u.CreatedDate,
        u.LineManagerUserId,
        m.FullName AS LineManagerName
    FROM dbo.Users u
    LEFT JOIN dbo.Users m ON m.UserId = u.LineManagerUserId
    WHERE (@SearchTerm IS NULL OR u.Username LIKE '%' + @SearchTerm + '%'
           OR u.FullName LIKE '%' + @SearchTerm + '%' OR u.Email LIKE '%' + @SearchTerm + '%')
      AND (@Role IS NULL OR u.[Role] = @Role)
      AND (@IsActive IS NULL OR u.IsActive = @IsActive)
    ORDER BY
        CASE WHEN @SortBy = 'CreatedDate' AND @SortDirection = 'DESC' THEN u.CreatedDate END DESC,
        CASE WHEN @SortBy = 'CreatedDate' AND @SortDirection = 'ASC' THEN u.CreatedDate END ASC,
        CASE WHEN @SortBy = 'Username' AND @SortDirection = 'ASC' THEN u.Username END ASC,
        CASE WHEN @SortBy = 'Username' AND @SortDirection = 'DESC' THEN u.Username END DESC,
        u.CreatedDate DESC
    OFFSET @Offset ROWS
    FETCH NEXT @PageSize ROWS ONLY;
END
GO
