-- ============================================================================
-- usp_User_GetEmail — resolve a single user's email by id. Used as a fallback in
-- NotifyTicketAssignedAsync: on prod the WorkOrderDetail.TechnicianEmail can be
-- NULL (assignment set the id but the detail SP didn't hydrate the email), which
-- silently dropped the "assigned to you" mail. We now fall back to Users.Email.
-- ============================================================================
CREATE OR ALTER PROCEDURE dbo.usp_User_GetEmail
    @UserId BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT TOP 1 Email
    FROM dbo.Users
    WHERE UserID = @UserId
      AND Email IS NOT NULL
      AND LTRIM(RTRIM(Email)) <> '';
END
GO
