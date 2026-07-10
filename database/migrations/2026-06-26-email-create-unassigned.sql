-- 2026-06-26  usp_FinanceEmail_CreateUnassignedTicket
-- When an inbound external-vendor email matches NO existing ticket (poller got
-- 'NoMatch' from usp_FinanceEmail_IngestReply), create an Unassigned ticket
-- (status 600, no taxonomy) so a finance admin can triage it. Mirrors the
-- conversation-thread insert used by the reply path. Idempotent on @messageId.
CREATE OR ALTER PROCEDURE dbo.usp_FinanceEmail_CreateUnassignedTicket
    @messageId      NVARCHAR(255),
    @conversationId NVARCHAR(255) = NULL,
    @subject        NVARCHAR(1000) = NULL,
    @fromEmail      NVARCHAR(320) = NULL,
    @fromName       NVARCHAR(320) = NULL,
    @bodyText       NVARCHAR(MAX) = NULL,
    @bodyHtml       NVARCHAR(MAX) = NULL,
    @ccRecipients   NVARCHAR(MAX) = NULL,
    @toRecipients   NVARCHAR(MAX) = NULL,
    @receivedAt     DATETIMEOFFSET = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    -- 1. Dedup on the Graph message id (idempotent across live + reconcile runs).
    IF EXISTS (SELECT 1 FROM dbo.WO_Conversation WHERE ExternalMessageId = @messageId)
    BEGIN
        SELECT 'Duplicate' AS result,
               (SELECT TOP 1 WOID FROM dbo.WO_Conversation WHERE ExternalMessageId = @messageId) AS workOrderId,
               (SELECT TOP 1 Id   FROM dbo.WO_Conversation WHERE ExternalMessageId = @messageId) AS conversationId;
        RETURN;
    END

    DECLARE @body  NVARCHAR(MAX) = COALESCE(NULLIF(@bodyHtml, N''), @bodyText, N'');
    DECLARE @title VARCHAR(1000) = LEFT(ISNULL(NULLIF(@subject, N''), N'(no subject)'), 1000);
    DECLARE @by    VARCHAR(50)   = LEFT(ISNULL(@fromEmail, 'email'), 50);
    DECLARE @when  DATETIME      = ISNULL(CONVERT(DATETIME, @receivedAt), GETDATE());

    BEGIN TRY
        BEGIN TRAN;

        -- 2. Resolve the vendor to an external requester (find-or-create by email),
        --    so the ticket shows who it's from even though they have no Users row.
        DECLARE @reqId BIGINT = NULL;
        IF @fromEmail IS NOT NULL AND LEN(@fromEmail) > 0
        BEGIN
            SELECT TOP 1 @reqId = RequesterId FROM dbo.Ext_Requester WHERE Email_Address = @fromEmail ORDER BY RequesterId;
            IF @reqId IS NULL
            BEGIN
                INSERT INTO dbo.Ext_Requester (First_Name, Last_Name, Ad_user, Logon_Name, Email_Address, Account_Status)
                VALUES (LEFT(ISNULL(NULLIF(@fromName, N''), @fromEmail), 100), N'', NULL, NULL, @fromEmail, N'Enabled');
                SET @reqId = SCOPE_IDENTITY();
            END
        END

        -- 3. Create the Unassigned ticket (status 600, no taxonomy / section / assignee).
        INSERT INTO dbo.WorkOrder (TITLE, DESCRIPTION, REQUESTERID, STATUSID, CREATEDTIME, ISPARENT,
                                   ExternalRequesterEmail, ExternalRequesterName)
        VALUES (@title, @body, @reqId, 600, @when, 0, @fromEmail, @fromName);
        DECLARE @WOID BIGINT = CAST(SCOPE_IDENTITY() AS BIGINT);

        -- 4. Seed the conversation thread with the original inbound email (incoming).
        INSERT INTO dbo.WO_Conversation (WOID, Conv_To, Conv_CC, Conv_Title, [Description], Created_By, Created_On, ExternalMessageId)
        VALUES (@WOID, LEFT(ISNULL(@toRecipients, ''), 1000), LEFT(ISNULL(@ccRecipients, ''), 1000), @title, @body, @by, @when, @messageId);
        DECLARE @newConv BIGINT = SCOPE_IDENTITY();
        UPDATE dbo.WO_Conversation SET recieved_emailid = @newConv WHERE Id = @newConv;  -- marks incoming

        -- 5. Remember the Graph conversation -> ticket mapping so later replies thread on.
        IF @conversationId IS NOT NULL AND LEN(@conversationId) > 0
            MERGE dbo.Finance_EmailThread AS t
            USING (SELECT @conversationId AS cid, @WOID AS wo) AS s ON t.graphConversationId = s.cid
            WHEN MATCHED THEN UPDATE SET workOrderId = s.wo, updatedAt = SYSUTCDATETIME()
            WHEN NOT MATCHED THEN INSERT (graphConversationId, workOrderId) VALUES (s.cid, s.wo);

        -- 6. Timeline.
        INSERT INTO dbo.WO_update_history (WOID, Field_name, Old_value, New_nValue, Updated_by, Updated_on)
        VALUES (@WOID, N'Created', N'', N'Unassigned ticket created from vendor email ' + ISNULL(@fromEmail, N''), @by, @when);

        COMMIT TRAN;
        SELECT 'Created' AS result, @WOID AS workOrderId, @newConv AS conversationId;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRAN;
        THROW;
    END CATCH
END
