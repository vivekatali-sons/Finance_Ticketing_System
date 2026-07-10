-- ============================================================================
-- SP-based management of attachment search roots, so the folders the download
-- endpoint looks in can be added / re-pointed / disabled LIVE, with NO redeploy.
-- WorkOrderController.DownloadAttachment reads usp_FinanceAttachment_GetRoots
-- (cached ~60s) and probes each root for the stored path at several depths.
--
--   EXEC usp_FinanceAttachment_SetRoot    @RootPath=N'D:\inetpub\FinanceApi\uploads\Request';  -- add (absolute)
--   EXEC usp_FinanceAttachment_SetRoot    @RootPath=N'uploads/Request', @SortOrder=2, @IsActive=1; -- update
--   EXEC usp_FinanceAttachment_RemoveRoot @RootPath=N'fileattachment';   -- soft-disable (IsActive=0)
--   EXEC usp_FinanceAttachment_ListRoots;                                -- see all (incl. disabled)
--   EXEC usp_FinanceAttachment_GetRoots;                                 -- what the app actually probes
--
-- Relative paths resolve against the API app folder; absolute paths (drive/UNC)
-- are used as-is. SP-only, GET/POST style only (soft-delete, no PUT/PATCH/DELETE).
-- Idempotent.
-- ============================================================================

CREATE OR ALTER PROCEDURE dbo.usp_FinanceAttachment_SetRoot
    @RootPath  NVARCHAR(400),
    @SortOrder INT = NULL,
    @IsActive  BIT = 1
AS
BEGIN
    SET NOCOUNT ON;
    SET @RootPath = LTRIM(RTRIM(@RootPath));
    IF @RootPath IS NULL OR LEN(@RootPath) = 0 RETURN;

    IF EXISTS (SELECT 1 FROM dbo.Finance_AttachmentRoot WHERE RootPath = @RootPath)
        UPDATE dbo.Finance_AttachmentRoot
           SET SortOrder = ISNULL(@SortOrder, SortOrder),
               IsActive  = @IsActive
         WHERE RootPath = @RootPath;
    ELSE
        INSERT INTO dbo.Finance_AttachmentRoot (RootPath, SortOrder, IsActive)
        VALUES (@RootPath,
                ISNULL(@SortOrder, (SELECT ISNULL(MAX(SortOrder), 0) + 1 FROM dbo.Finance_AttachmentRoot)),
                @IsActive);

    SELECT RootId, RootPath, SortOrder, IsActive
    FROM dbo.Finance_AttachmentRoot WHERE RootPath = @RootPath;
END
GO

CREATE OR ALTER PROCEDURE dbo.usp_FinanceAttachment_RemoveRoot
    @RootPath NVARCHAR(400)
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE dbo.Finance_AttachmentRoot SET IsActive = 0 WHERE RootPath = LTRIM(RTRIM(@RootPath));
END
GO

CREATE OR ALTER PROCEDURE dbo.usp_FinanceAttachment_ListRoots
AS
BEGIN
    SET NOCOUNT ON;
    SELECT RootId, RootPath, SortOrder, IsActive
    FROM dbo.Finance_AttachmentRoot ORDER BY SortOrder, RootId;
END
GO
