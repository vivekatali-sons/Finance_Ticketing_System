-- 2026-07-16 | SLA/config audit now records the actor's ROLE; ready-made trace view.
-- Every SLA/Task/Approver/Taxonomy config change already logged who+what+when to
-- Finance_ConfigAudit; this adds ChangedByRole (captured at write-time from Users) so
-- the trail shows user AND role AND timestamp. Backfilled 289 historical rows.
-- APPLIED LIVE on FSS_ServiceDesk_V2 @ 10.171.1.2, 2026-07-16.

IF COL_LENGTH('dbo.Finance_ConfigAudit','ChangedByRole') IS NULL
    ALTER TABLE dbo.Finance_ConfigAudit ADD ChangedByRole NVARCHAR(50) NULL;
GO
CREATE OR ALTER PROCEDURE dbo.usp_Finance_ConfigAudit_Log
    @EntityType NVARCHAR(50), @EntityId BIGINT = NULL, @Action NVARCHAR(30),
    @Detail NVARCHAR(1000) = NULL, @ChangedByUserId INT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO dbo.Finance_ConfigAudit (EntityType, EntityId, Action, Detail, ChangedByUserId, ChangedByName, ChangedByRole, ChangedOn)
    VALUES (@EntityType, @EntityId, @Action, @Detail, @ChangedByUserId,
            (SELECT FullName FROM dbo.Users WHERE UserId = @ChangedByUserId),
            (SELECT Role     FROM dbo.Users WHERE UserId = @ChangedByUserId), GETDATE());
END
GO
CREATE   VIEW dbo.vw_Finance_SLA_ChangeAudit AS
   SELECT a.AuditId, a.ChangedOn, a.ChangedByUserId, a.ChangedByName, a.ChangedByRole,
          a.Action, a.EntityType, a.EntityId, a.Detail
   FROM dbo.Finance_ConfigAudit a
   WHERE a.EntityType IN ('SLA','CategoryConfig');
GO
UPDATE a SET a.ChangedByRole = u.Role FROM dbo.Finance_ConfigAudit a JOIN dbo.Users u ON u.UserId=a.ChangedByUserId WHERE a.ChangedByRole IS NULL;
GO
