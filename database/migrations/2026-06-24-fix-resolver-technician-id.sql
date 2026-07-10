-- ============================================================================
-- BUG FIX: usp_Finance_ResolveAssignee returns a USER id, but usp_WorkOrder_Create
-- stored it directly into WorkOrder.TECHNICIANID (a TECHNICIAN id). For AR/BRS/FA
-- tickets the resolver picked the right owner, but the user-id != technician-id, so
-- the ticket showed "Unassigned". Fix = convert the resolved user -> technician
-- (map by email, auto-create a technician profile if missing) in the create path.
-- (Tasks are unaffected: they store AssignedToUserId, a user id, which is correct.)
-- ============================================================================

CREATE OR ALTER PROCEDURE dbo.usp_Finance_EnsureTechnicianForUser
    @UserId BIGINT, @TechnicianId BIGINT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET @TechnicianId = NULL;
    IF @UserId IS NULL RETURN;
    DECLARE @Email NVARCHAR(200) = (SELECT Email FROM dbo.Users WHERE UserId = @UserId);
    DECLARE @Name  NVARCHAR(200) = (SELECT FullName FROM dbo.Users WHERE UserId = @UserId);
    SELECT TOP 1 @TechnicianId = TECHNICIANID FROM dbo.Technicians
     WHERE LOWER(Emp_EmailID) = LOWER(@Email) AND ISNULL(ISDELETED, 0) = 0;
    IF @TechnicianId IS NULL AND @Email IS NOT NULL AND LEN(@Email) > 3
    BEGIN
        INSERT INTO dbo.Technicians (Emp_EmailID, TECHNICIAN_NAME, user_type, ISDELETED, Add_user)
        VALUES (@Email, ISNULL(@Name, @Email), N'Support', 0, N'finance-resolver');
        SET @TechnicianId = SCOPE_IDENTITY();
    END
END
GO
