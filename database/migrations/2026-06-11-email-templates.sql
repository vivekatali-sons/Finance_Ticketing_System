-- ============================================================================
-- DB-driven email templates so notification wording/layout can be edited on the
-- fly (no redeploy). One row per notification category. The backend fetches the
-- active template by key, substitutes {{tokens}}, and enqueues. If a key is
-- missing/inactive, code falls back to a built-in default. Edit via
-- usp_FinanceEmailTemplate_Upsert or a direct UPDATE.
--
-- Tokens the backend supplies: {{Heading}} {{Intro}} {{Rows}} (HTML) {{Extra}}
-- (HTML) {{CtaLabel}} {{CtaUrl}} {{TaskTitle}} {{TicketTitle}} {{TicketId}}
-- {{Status}}. Unknown {{tokens}} are stripped.
-- ============================================================================

IF OBJECT_ID('dbo.Finance_EmailTemplate') IS NULL
CREATE TABLE dbo.Finance_EmailTemplate (
    TemplateKey NVARCHAR(60)  NOT NULL PRIMARY KEY,
    Subject     NVARCHAR(500) NOT NULL,
    BodyHtml    NVARCHAR(MAX) NOT NULL,
    IsActive    BIT           NOT NULL DEFAULT 1,
    UpdatedOn   DATETIME2     NOT NULL DEFAULT SYSUTCDATETIME(),
    UpdatedBy   NVARCHAR(100) NULL
);
GO

CREATE OR ALTER PROCEDURE dbo.usp_FinanceEmailTemplate_Get
    @TemplateKey NVARCHAR(60)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT TemplateKey, Subject, BodyHtml
    FROM dbo.Finance_EmailTemplate
    WHERE TemplateKey = @TemplateKey AND IsActive = 1;
END
GO

CREATE OR ALTER PROCEDURE dbo.usp_FinanceEmailTemplate_List
AS
BEGIN
    SET NOCOUNT ON;
    SELECT TemplateKey, Subject, BodyHtml, IsActive, UpdatedOn, UpdatedBy
    FROM dbo.Finance_EmailTemplate ORDER BY TemplateKey;
END
GO

CREATE OR ALTER PROCEDURE dbo.usp_FinanceEmailTemplate_Upsert
    @TemplateKey NVARCHAR(60),
    @Subject     NVARCHAR(500),
    @BodyHtml    NVARCHAR(MAX),
    @IsActive    BIT = 1,
    @UpdatedBy   NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    MERGE dbo.Finance_EmailTemplate AS t
    USING (SELECT @TemplateKey AS k) AS s ON t.TemplateKey = s.k
    WHEN MATCHED THEN UPDATE SET Subject=@Subject, BodyHtml=@BodyHtml, IsActive=@IsActive, UpdatedOn=SYSUTCDATETIME(), UpdatedBy=@UpdatedBy
    WHEN NOT MATCHED THEN INSERT (TemplateKey, Subject, BodyHtml, IsActive, UpdatedBy)
                          VALUES (@TemplateKey, @Subject, @BodyHtml, @IsActive, @UpdatedBy);
END
GO

-- ── Seed one row per category (only if missing, so re-runs keep admin edits) ──
DECLARE @Body NVARCHAR(MAX) = N'<!DOCTYPE html><html><head><meta charset="utf-8"><style>
body{font-family:Arial,sans-serif;line-height:1.6;color:#333;}
.container{max-width:600px;margin:0 auto;padding:20px;}
.header{background-color:#0F2B5B;color:#ffffff;padding:18px 20px;}
.header h1{margin:0;font-size:18px;}
.content{padding:20px;background-color:#f9f9f9;}
.card{background:#ffffff;padding:15px;border-left:4px solid #0F2B5B;margin:15px 0;}
.btn{display:inline-block;padding:10px 20px;background-color:#0F2B5B;color:#ffffff;text-decoration:none;border-radius:4px;}
.meta{color:#555;font-size:13px;margin:2px 0;}
.footer{text-align:center;padding:18px;color:#888;font-size:12px;}
</style></head><body><div class="container">
<div class="header"><h1>Finance Desk</h1></div>
<div class="content">
<h2 style="font-size:16px;">{{Heading}}</h2>
<p>{{Intro}}</p>
<div class="card">{{Rows}}</div>
{{Extra}}
<p><a href="{{CtaUrl}}" class="btn">{{CtaLabel}}</a></p>
</div>
<div class="footer"><p>Automated message from the Finance Ticketing System.</p><p>Reply to this email to add a note to the ticket.</p></div>
</div></body></html>';

IF NOT EXISTS (SELECT 1 FROM dbo.Finance_EmailTemplate WHERE TemplateKey='TaskAssigned')
    EXEC dbo.usp_FinanceEmailTemplate_Upsert 'TaskAssigned', N'Task assigned: {{TaskTitle}}', @Body, 1, 'seed';
IF NOT EXISTS (SELECT 1 FROM dbo.Finance_EmailTemplate WHERE TemplateKey='ApprovalRequired')
    EXEC dbo.usp_FinanceEmailTemplate_Upsert 'ApprovalRequired', N'Approval needed: {{TaskTitle}}', @Body, 1, 'seed';
IF NOT EXISTS (SELECT 1 FROM dbo.Finance_EmailTemplate WHERE TemplateKey='TaskApproved')
    EXEC dbo.usp_FinanceEmailTemplate_Upsert 'TaskApproved', N'Task approved: {{TaskTitle}}', @Body, 1, 'seed';
IF NOT EXISTS (SELECT 1 FROM dbo.Finance_EmailTemplate WHERE TemplateKey='TaskRejected')
    EXEC dbo.usp_FinanceEmailTemplate_Upsert 'TaskRejected', N'Task sent back: {{TaskTitle}}', @Body, 1, 'seed';
IF NOT EXISTS (SELECT 1 FROM dbo.Finance_EmailTemplate WHERE TemplateKey='TicketAssigned')
    EXEC dbo.usp_FinanceEmailTemplate_Upsert 'TicketAssigned', N'Ticket assigned: {{TicketTitle}}', @Body, 1, 'seed';
IF NOT EXISTS (SELECT 1 FROM dbo.Finance_EmailTemplate WHERE TemplateKey='TicketResolved')
    EXEC dbo.usp_FinanceEmailTemplate_Upsert 'TicketResolved', N'Ticket resolved: {{TicketTitle}}', @Body, 1, 'seed';
IF NOT EXISTS (SELECT 1 FROM dbo.Finance_EmailTemplate WHERE TemplateKey='TicketStatusChanged')
    EXEC dbo.usp_FinanceEmailTemplate_Upsert 'TicketStatusChanged', N'Ticket #{{TicketId}} status updated: {{Status}}', @Body, 1, 'seed';
GO
