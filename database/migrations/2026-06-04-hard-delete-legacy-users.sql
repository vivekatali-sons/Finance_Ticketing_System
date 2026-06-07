SET NOCOUNT ON;
GO

DECLARE @LegacyEmails TABLE (Email NVARCHAR(255));
INSERT INTO @LegacyEmails VALUES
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

DECLARE @UserIds TABLE (UserId BIGINT);
INSERT INTO @UserIds SELECT UserId FROM dbo.Users WHERE Email IN (SELECT Email FROM @LegacyEmails);

-- Drop any role mapping rows first to satisfy FK
DELETE FROM dbo.RolePermission WHERE RoleId IN (SELECT RoleId FROM dbo.RoleDefinition WHERE 0 = 1); -- noop, kept for safety
DELETE FROM dbo.Users WHERE UserId IN (SELECT UserId FROM @UserIds);

SELECT COUNT(*) AS RemainingLegacyUsers FROM dbo.Users WHERE Email IN (SELECT Email FROM @LegacyEmails);
GO
