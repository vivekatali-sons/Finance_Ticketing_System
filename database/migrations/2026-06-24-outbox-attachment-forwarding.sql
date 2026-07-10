-- ============================================================================
-- Forward "Send Email" attachments through the Graph outbox. The poller already
-- reads Finance_EmailOutboxAttachment (usp_FinanceOutbox_GetAttachments) and ships
-- them as Graph fileAttachments; the only missing piece was the backend staging
-- the bytes. This adds the insert SP the backend calls per attachment; it returns
-- the new id, and the backend passes the CSV id list to usp_FinanceOutbox_Enqueue.
-- (Canonical copy also mirrored into the poller's sp_financepoller.sql.)
-- ============================================================================
IF OBJECT_ID('dbo.Finance_EmailOutboxAttachment') IS NULL
CREATE TABLE dbo.Finance_EmailOutboxAttachment (
    id            INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    originalName  NVARCHAR(400)  NULL,
    mimetype      NVARCHAR(200)  NULL,
    contentBase64 NVARCHAR(MAX)  NULL,
    createdAt     DATETIME2      NOT NULL DEFAULT SYSUTCDATETIME()
);
GO

CREATE OR ALTER PROCEDURE dbo.usp_FinanceOutbox_AddAttachment
    @originalName  NVARCHAR(400),
    @mimetype      NVARCHAR(200) = NULL,
    @contentBase64 NVARCHAR(MAX)
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO dbo.Finance_EmailOutboxAttachment (originalName, mimetype, contentBase64)
    VALUES (@originalName, @mimetype, @contentBase64);
    SELECT CAST(SCOPE_IDENTITY() AS INT) AS id;
END
GO
