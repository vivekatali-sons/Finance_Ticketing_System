/* =============================================================================
   2026-07-01  usp_User_List: "Business Partner" role filter groups all per-BU roles
   -----------------------------------------------------------------------------
   The Users tab collapses the 19 "Business Partner (BUCode)" roles into a single
   "Business Partner" filter chip. So @Role = 'Business Partner' must match every
   "Business Partner (%)" role, not just an exact string. Backward compatible:
   an exact role name still matches as before.
   ============================================================================= */
CREATE OR ALTER PROCEDURE [dbo].[usp_User_List]
    @Page INT = 1, @PageSize INT = 20, @SearchTerm NVARCHAR(200) = NULL, @Role NVARCHAR(50) = NULL,
    @IsActive BIT = NULL, @SortBy NVARCHAR(50) = 'CreatedDate', @SortDirection NVARCHAR(4) = 'DESC',
    @ViewerIsAdmin BIT = 1, @TotalCount INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Offset INT = (@Page - 1) * @PageSize;
    SELECT @TotalCount = COUNT(*)
    FROM dbo.Users u
    WHERE (@SearchTerm IS NULL OR u.Username LIKE '%' + @SearchTerm + '%' OR u.FullName LIKE '%' + @SearchTerm + '%' OR u.Email LIKE '%' + @SearchTerm + '%')
      AND (@Role IS NULL OR u.[Role] = @Role OR (@Role = N'Business Partner' AND u.[Role] LIKE N'Business Partner (%'))
      AND (@IsActive IS NULL OR u.IsActive = @IsActive)
      AND (@ViewerIsAdmin = 1 OR u.[Role] <> 'Admin');
    SELECT u.UserId, u.Username, u.Email, u.FullName, u.[Role], u.RoleId, u.IsActive, u.CreatedDate, u.LineManagerUserId, m.FullName AS LineManagerName
    FROM dbo.Users u LEFT JOIN dbo.Users m ON m.UserId = u.LineManagerUserId
    WHERE (@SearchTerm IS NULL OR u.Username LIKE '%' + @SearchTerm + '%' OR u.FullName LIKE '%' + @SearchTerm + '%' OR u.Email LIKE '%' + @SearchTerm + '%')
      AND (@Role IS NULL OR u.[Role] = @Role OR (@Role = N'Business Partner' AND u.[Role] LIKE N'Business Partner (%'))
      AND (@IsActive IS NULL OR u.IsActive = @IsActive)
      AND (@ViewerIsAdmin = 1 OR u.[Role] <> 'Admin')
    ORDER BY
        CASE WHEN @SortBy='CreatedDate' AND @SortDirection='DESC' THEN u.CreatedDate END DESC,
        CASE WHEN @SortBy='CreatedDate' AND @SortDirection='ASC' THEN u.CreatedDate END ASC,
        CASE WHEN @SortBy='Username' AND @SortDirection='ASC' THEN u.Username END ASC,
        CASE WHEN @SortBy='Username' AND @SortDirection='DESC' THEN u.Username END DESC,
        u.CreatedDate DESC
    OFFSET @Offset ROWS FETCH NEXT @PageSize ROWS ONLY;
END
GO
