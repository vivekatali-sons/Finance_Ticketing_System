-- ============================================================================
-- DB-driven attachment search roots — so the folders the download endpoint
-- looks in can be changed on the fly (no redeploy). WorkOrderController
-- .DownloadAttachment reads these (cached ~60s) and probes each root for both
-- the stored relative path and a flat filename.
--
-- Paths are relative to the API app root unless absolute (e.g. a UNC share).
-- Edit dbo.Finance_AttachmentRoot to add/disable/re-point folders live.
-- Seeded with where files actually live today:
--   uploads/Workorder      → WO_Attachments (flat "<woid>_<name>.ext")
--   uploads/Request        → WO_Conversation_Attachment (~/fileattachment/Request/<id>/..)
--   Uploads/req_attachments → new-system default upload folder
-- Idempotent.
-- ============================================================================
IF OBJECT_ID('dbo.Finance_AttachmentRoot') IS NULL
CREATE TABLE dbo.Finance_AttachmentRoot (
    RootId    INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    RootPath  NVARCHAR(400) NOT NULL,
    SortOrder INT           NOT NULL DEFAULT 0,
    IsActive  BIT           NOT NULL DEFAULT 1,
    CONSTRAINT UQ_Finance_AttachmentRoot UNIQUE (RootPath)
);
GO

MERGE dbo.Finance_AttachmentRoot AS t
USING (VALUES
        (N'uploads/Workorder',       1),
        (N'uploads/Request',         2),
        (N'Uploads/req_attachments', 3),
        (N'fileattachment',          4)
      ) AS s (RootPath, SortOrder)
   ON t.RootPath = s.RootPath
WHEN NOT MATCHED THEN INSERT (RootPath, SortOrder, IsActive) VALUES (s.RootPath, s.SortOrder, 1);
GO

CREATE OR ALTER PROCEDURE dbo.usp_FinanceAttachment_GetRoots
AS
BEGIN
    SET NOCOUNT ON;
    SELECT RootPath FROM dbo.Finance_AttachmentRoot WHERE IsActive = 1 ORDER BY SortOrder, RootId;
END
GO
