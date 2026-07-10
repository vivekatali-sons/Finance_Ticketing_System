-- ============================================================================
-- Distinguish task attachments by source so the UI can label them:
--   'Completion' — evidence uploaded by the assignee who completed the task
--   'Approval'   — the signed/approved copy uploaded by the approver
-- Existing rows default to 'Completion' (they were all assignee uploads until the
-- approve flow started staging the signed copy). Insert SP gains @AttachmentType;
-- List SP returns it. Idempotent.
-- ============================================================================
IF COL_LENGTH('dbo.Finance_TaskAttachments', 'AttachmentType') IS NULL
    ALTER TABLE dbo.Finance_TaskAttachments ADD AttachmentType NVARCHAR(30) NULL;
GO

UPDATE dbo.Finance_TaskAttachments SET AttachmentType = 'Completion' WHERE AttachmentType IS NULL;
GO

CREATE OR ALTER PROCEDURE dbo.usp_FinanceTaskAttachment_Insert
    @TaskId            BIGINT,
    @FileName          NVARCHAR(500),
    @StoredFileName    NVARCHAR(500),
    @UploadedByUserId  INT = NULL,
    @AttachmentType    NVARCHAR(30) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO dbo.Finance_TaskAttachments (TaskId, FileName, StoredFileName, UploadedByUserId, AttachmentType)
    VALUES (@TaskId, @FileName, @StoredFileName, @UploadedByUserId, ISNULL(@AttachmentType, N'Completion'));
END
GO

CREATE OR ALTER PROCEDURE dbo.usp_FinanceTaskAttachment_ListByTask
    @TaskId BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        a.AttachmentId, a.TaskId, a.FileName, a.StoredFileName,
        a.UploadedByUserId, u.FullName AS UploadedByName,
        a.UploadedDate, a.AttachmentType
    FROM dbo.Finance_TaskAttachments a
    LEFT JOIN dbo.Users u ON a.UploadedByUserId = u.UserId
    WHERE a.TaskId = @TaskId
    ORDER BY a.UploadedDate ASC;
END
GO
