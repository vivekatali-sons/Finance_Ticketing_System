CREATE OR ALTER PROCEDURE dbo.usp_Lookup_EmailSuggestions
    @q NVARCHAR(200)
AS
BEGIN
    SET NOCOUNT ON;
    IF @q IS NULL OR LEN(LTRIM(RTRIM(@q))) < 1 RETURN;
    DECLARE @t NVARCHAR(200) = LTRIM(RTRIM(@q));
    DECLARE @p NVARCHAR(210) = '%' + @t + '%';
    SELECT TOP 10 Name, Email FROM (
        SELECT DISTINCT e.emp_name AS Name, e.email AS Email
        FROM dbo.EMPLOYEE_LIST e
        WHERE e.email LIKE '%@%' AND (e.emp_name LIKE @p OR e.email LIKE @p)
        UNION
        SELECT u.FullName, u.Email FROM dbo.Users u
        WHERE u.Email LIKE '%@%' AND ISNULL(u.IsActive,1)=1 AND (u.FullName LIKE @p OR u.Email LIKE @p)
    ) z
    ORDER BY CASE WHEN Email LIKE @t + '%' OR Name LIKE @t + '%' THEN 0 ELSE 1 END, Name;
END