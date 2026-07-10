/* =============================================================================
   2026-07-07  Email Intake admin: DB-driven block/allow rules for who may create
   tickets by email (drains into the Unassigned queue). Managed from the new
   "Email Intake" tab. Policy + internal domains live in Finance_PollerSetting;
   explicit block/allow rules live in Finance_EmailSenderRule. The create-ticket SP
   honors: allow overrides everything; else block-list OR policy blocks -> no ticket.
   ============================================================================= */
SET NOCOUNT ON;
GO

IF OBJECT_ID('dbo.Finance_EmailSenderRule') IS NULL
CREATE TABLE dbo.Finance_EmailSenderRule (
    Id          INT IDENTITY(1,1) PRIMARY KEY,
    RuleType    VARCHAR(10)   NOT NULL,   -- 'block' | 'allow'
    Pattern     NVARCHAR(320) NOT NULL,   -- a domain (ali-sons.com) or an exact address (vivek@ali-sons.com)
    IsActive    BIT           NOT NULL CONSTRAINT DF_EmailSenderRule_Active DEFAULT(1),
    CreatedDate DATETIME      NOT NULL CONSTRAINT DF_EmailSenderRule_Created DEFAULT(GETDATE())
);
GO

-- ensure the policy keys exist
IF NOT EXISTS (SELECT 1 FROM dbo.Finance_PollerSetting WHERE SettingKey='InboundCreatePolicy')
    INSERT dbo.Finance_PollerSetting(SettingKey,SettingValue,UpdatedAt) VALUES('InboundCreatePolicy','all',GETDATE());
IF NOT EXISTS (SELECT 1 FROM dbo.Finance_PollerSetting WHERE SettingKey='InternalDomains')
    INSERT dbo.Finance_PollerSetting(SettingKey,SettingValue,UpdatedAt) VALUES('InternalDomains','ali-sons.com',GETDATE());
GO

CREATE OR ALTER PROCEDURE dbo.usp_EmailIntake_Get AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        ISNULL((SELECT TOP 1 SettingValue FROM dbo.Finance_PollerSetting WHERE SettingKey='InboundCreatePolicy'),'all') AS Policy,
        ISNULL((SELECT TOP 1 SettingValue FROM dbo.Finance_PollerSetting WHERE SettingKey='InternalDomains'),'ali-sons.com') AS InternalDomains;
    SELECT Id, RuleType, Pattern, IsActive, CreatedDate
    FROM dbo.Finance_EmailSenderRule ORDER BY RuleType, Pattern;
END
GO

CREATE OR ALTER PROCEDURE dbo.usp_EmailIntake_SetSettings
    @Policy NVARCHAR(50), @InternalDomains NVARCHAR(MAX) AS
BEGIN
    SET NOCOUNT ON;
    IF LOWER(@Policy) NOT IN ('all','external','internal') SET @Policy='all';
    UPDATE dbo.Finance_PollerSetting SET SettingValue=LOWER(@Policy), UpdatedAt=GETDATE() WHERE SettingKey='InboundCreatePolicy';
    UPDATE dbo.Finance_PollerSetting SET SettingValue=LOWER(LTRIM(RTRIM(ISNULL(@InternalDomains,'')))), UpdatedAt=GETDATE() WHERE SettingKey='InternalDomains';
END
GO

CREATE OR ALTER PROCEDURE dbo.usp_EmailIntake_AddRule
    @RuleType VARCHAR(10), @Pattern NVARCHAR(320), @NewId INT OUTPUT AS
BEGIN
    SET NOCOUNT ON;
    SET @RuleType = LOWER(LTRIM(RTRIM(@RuleType)));
    SET @Pattern  = LOWER(LTRIM(RTRIM(REPLACE(@Pattern,' ',''))));
    IF @RuleType NOT IN ('block','allow') OR LEN(@Pattern)=0 BEGIN SET @NewId=0; RETURN; END
    IF EXISTS (SELECT 1 FROM dbo.Finance_EmailSenderRule WHERE RuleType=@RuleType AND Pattern=@Pattern)
    BEGIN
        UPDATE dbo.Finance_EmailSenderRule SET IsActive=1 WHERE RuleType=@RuleType AND Pattern=@Pattern;
        SELECT @NewId=Id FROM dbo.Finance_EmailSenderRule WHERE RuleType=@RuleType AND Pattern=@Pattern;
    END
    ELSE
    BEGIN
        INSERT dbo.Finance_EmailSenderRule(RuleType,Pattern) VALUES(@RuleType,@Pattern);
        SET @NewId=SCOPE_IDENTITY();
    END
END
GO

CREATE OR ALTER PROCEDURE dbo.usp_EmailIntake_DeleteRule @Id INT AS
BEGIN SET NOCOUNT ON; DELETE FROM dbo.Finance_EmailSenderRule WHERE Id=@Id; END
GO
