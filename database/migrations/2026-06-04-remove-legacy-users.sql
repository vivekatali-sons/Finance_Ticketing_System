-- ============================================================================
-- 2026-06-04  ·  Remove legacy non-Finance users from this app
-- ============================================================================
-- 14 users from the inherited legal-template seed are not part of the
-- Finance team and should not have access to the Finance Ticketing System.
-- Soft-delete via IsActive = 0 to preserve referential integrity (Requester
-- FK references on existing rows, audit trail integrity, etc.).
--
-- Special handling for Noha Nassar — she's also a Technician (TECHNICIANID = 1)
-- with 4 currently-assigned open tickets. Her tickets need to be reassigned
-- via the Finance load-balancer before she's marked inactive.
-- ============================================================================

SET NOCOUNT ON;
GO


-- ─── 1. Reassign Noha's currently held tickets ────────────────────────────
DECLARE @NohaId   BIGINT = 1;
DECLARE @JeanarId BIGINT = (SELECT TOP 1 TECHNICIANID FROM dbo.Technicians WHERE Emp_EmailID = N'jeanar.malabanan@ali-sons.com');

UPDATE wo
SET TECHNICIANID = ISNULL((
    SELECT TOP 1 fa.TechnicianId
    FROM dbo.Finance_AutoAssignment fa
    LEFT JOIN dbo.WorkOrder wo2
        ON wo2.TECHNICIANID = fa.TechnicianId AND wo2.STATUSID NOT IN (3, 4, 602)
    WHERE fa.ItemId      = wo.ItemId
      AND fa.IsActive    = 1
      AND fa.TechnicianId <> @NohaId
    GROUP BY fa.TechnicianId
    ORDER BY COUNT(wo2.WORKORDERID) ASC, fa.TechnicianId ASC
), @JeanarId),
    MODIFIEDTIME = GETDATE()
FROM dbo.WorkOrder wo
WHERE wo.TECHNICIANID = @NohaId;


-- ─── 2. Remove Noha's eligibility rows from auto-assignment matrix ───────
DELETE FROM dbo.Finance_AutoAssignment WHERE TechnicianId = @NohaId;


-- ─── 3. Mark Noha inactive as a Technician ───────────────────────────────
UPDATE dbo.Technicians SET ISDELETED = 1 WHERE TECHNICIANID = @NohaId;


-- ─── 4. Deactivate the 14 legacy users from the Users table ──────────────
DECLARE @LegacyEmails TABLE (Email NVARCHAR(255));
INSERT INTO @LegacyEmails (Email) VALUES
    (N'meera.alkhatib@ali-sons.com'),
    (N'saagarika.chakraborty@ali-sons.com'),
    (N'taufeektlc@ali-sons.com'),
    (N'sathish.kumar@ali-sons.com'),
    (N'ladydayane.barake@ali-sons.com'),
    (N'maissa.dasilva@ali-sons.com'),
    (N'masa.mardini@ali-sons.com'),
    (N'basel.hammami@ali-sons.com'),
    (N'nitya.tiwari@ali-sons.com'),
    (N'myrna.sandid@ali-sons.com'),
    (N'ozgur.ozdemir@ali-sons.com'),
    (N'noha.nassar@ali-sons.com'),
    (N'muhammad.usman@ali-sons.com'),
    (N'stasaduq@ali-sons.com');

UPDATE dbo.Users
SET IsActive = 0
WHERE Email IN (SELECT Email FROM @LegacyEmails);


-- ─── 5. Sanity checks ────────────────────────────────────────────────────
SELECT COUNT(*) AS TicketsStillOnNoha     FROM dbo.WorkOrder   WHERE TECHNICIANID = @NohaId;
SELECT COUNT(*) AS FinanceAssignmentRules FROM dbo.Finance_AutoAssignment;
SELECT COUNT(*) AS ActiveTechnicians      FROM dbo.Technicians WHERE (ISDELETED IS NULL OR ISDELETED = 0);
SELECT COUNT(*) AS DeactivatedLegacyUsers FROM dbo.Users       WHERE Email IN (SELECT Email FROM @LegacyEmails) AND IsActive = 0;

-- Show the affected user records so we can confirm the soft-delete landed.
SELECT u.UserId, u.Username, u.Email, u.FullName, u.IsActive
FROM dbo.Users u
WHERE u.Email IN (SELECT Email FROM @LegacyEmails)
ORDER BY u.FullName;
GO
