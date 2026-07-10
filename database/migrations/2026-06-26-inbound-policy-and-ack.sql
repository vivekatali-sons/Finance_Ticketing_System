-- 2026-06-26  Inbound: DB-driven sender policy + same-thread dedup + acknowledgement
-- Changes to the email->ticket create path (poller "NoMatch" branch):
--   1. Finance_PollerSetting: key/value config the SP reads so the rule for WHICH
--      senders may open a ticket is changeable on the fly (no redeploy).
--        InboundCreatePolicy : 'all' (default) | 'external' | 'internal'
--        InternalDomains     : comma-separated domains treated as internal
--   2. fn_NormalizeSubject: strips Re:/Fw:/Fwd: prefixes for subject matching.
--   3. usp_FinanceEmail_CreateUnassignedTicket:
--      a. honours the DB policy above (returns 'Skipped' when excluded),
--      b. if the SAME sender already has an OPEN ticket (not Completed/Resolved/
--         Cancelled) with the SAME subject, threads the email onto it and returns
--         'Threaded' instead of opening a duplicate,
--      c. otherwise creates the Unassigned ticket and queues an acknowledgement
--         email to the sender, atomically, sent async by the outbox worker.
-- Every inbound email is already recorded in Finance_EmailIngestionLog (decision +
-- reason) by the poller, so created/threaded/skipped/duplicate are all tally-able.

IF OBJECT_ID('dbo.Finance_PollerSetting', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.Finance_PollerSetting (
        SettingKey   NVARCHAR(100)  NOT NULL PRIMARY KEY,
        SettingValue NVARCHAR(MAX)  NULL,
        UpdatedAt    DATETIME2      NOT NULL CONSTRAINT DF_Finance_PollerSetting_UpdatedAt DEFAULT SYSUTCDATETIME()
    );
END
GO

IF NOT EXISTS (SELECT 1 FROM dbo.Finance_PollerSetting WHERE SettingKey = 'InboundCreatePolicy')
    INSERT INTO dbo.Finance_PollerSetting (SettingKey, SettingValue) VALUES ('InboundCreatePolicy', 'all');
IF NOT EXISTS (SELECT 1 FROM dbo.Finance_PollerSetting WHERE SettingKey = 'InternalDomains')
    INSERT INTO dbo.Finance_PollerSetting (SettingKey, SettingValue) VALUES ('InternalDomains', 'ali-sons.com');
GO

-- Strip leading Re:/Fw:/Fwd: (repeatedly) and lowercase, for subject equality match.
CREATE OR ALTER FUNCTION dbo.fn_NormalizeSubject(@s NVARCHAR(1000))
RETURNS NVARCHAR(1000)
AS
BEGIN
    DECLARE @r NVARCHAR(1000) = LTRIM(RTRIM(ISNULL(@s, N'')));
    DECLARE @changed BIT = 1;
    WHILE @changed = 1
    BEGIN
        SET @changed = 0;
        IF    @r LIKE 'RE:%'  BEGIN SET @r = LTRIM(STUFF(@r, 1, 3, N'')); SET @changed = 1; END
        ELSE IF @r LIKE 'FWD:%' BEGIN SET @r = LTRIM(STUFF(@r, 1, 4, N'')); SET @changed = 1; END
        ELSE IF @r LIKE 'FW:%'  BEGIN SET @r = LTRIM(STUFF(@r, 1, 3, N'')); SET @changed = 1; END
    END
    RETURN LOWER(@r);
END
GO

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

    DECLARE @body      NVARCHAR(MAX) = COALESCE(NULLIF(@bodyHtml, N''), @bodyText, N'');
    DECLARE @title     VARCHAR(1000) = LEFT(ISNULL(NULLIF(@subject, N''), N'(no subject)'), 1000);
    DECLARE @by        VARCHAR(50)   = LEFT(ISNULL(@fromEmail, 'email'), 50);
    DECLARE @when      DATETIME      = ISNULL(CONVERT(DATETIME, @receivedAt), GETDATE());
    DECLARE @normInput NVARCHAR(1000) = dbo.fn_NormalizeSubject(@subject);

    -- 1b. DB-driven sender policy (updatable on the fly via Finance_PollerSetting).
    --     Default 'all' => every sender (internal or external) opens a ticket.
    DECLARE @policy NVARCHAR(50) =
        LOWER(ISNULL((SELECT TOP 1 SettingValue FROM dbo.Finance_PollerSetting WHERE SettingKey = 'InboundCreatePolicy'), 'all'));
    DECLARE @internalDomains NVARCHAR(MAX) =
        LOWER(ISNULL((SELECT TOP 1 SettingValue FROM dbo.Finance_PollerSetting WHERE SettingKey = 'InternalDomains'), 'ali-sons.com'));
    DECLARE @domain NVARCHAR(320) =
        CASE WHEN CHARINDEX('@', ISNULL(@fromEmail, '')) > 0
             THEN LOWER(SUBSTRING(@fromEmail, CHARINDEX('@', @fromEmail) + 1, 320)) END;
    DECLARE @isInternal BIT =
        CASE WHEN @domain IS NOT NULL
              AND ',' + REPLACE(@internalDomains, ' ', '') + ',' LIKE '%,' + @domain + ',%'
             THEN 1 ELSE 0 END;

    IF (@policy = 'external' AND @isInternal = 1) OR (@policy = 'internal' AND @isInternal = 0)
    BEGIN
        SELECT 'Skipped' AS result, CAST(NULL AS BIGINT) AS workOrderId, CAST(NULL AS BIGINT) AS conversationId;
        RETURN;
    END

    -- 1c. Same sender + same subject + still-open ticket => thread onto it instead
    --     of opening a duplicate. Open = not Completed(3)/Resolved(4)/Cancelled(602).
    DECLARE @matchReqId BIGINT =
        (SELECT TOP 1 RequesterId FROM dbo.Requester WHERE Email_Address = @fromEmail ORDER BY RequesterId);
    DECLARE @existingWOID BIGINT = NULL;
    IF @fromEmail IS NOT NULL AND LEN(@fromEmail) > 0
        SELECT TOP 1 @existingWOID = w.WORKORDERID
        FROM dbo.WorkOrder w
        WHERE w.STATUSID NOT IN (3, 4, 602)
          AND (w.ExternalRequesterEmail = @fromEmail OR (@matchReqId IS NOT NULL AND w.REQUESTERID = @matchReqId))
          AND dbo.fn_NormalizeSubject(w.TITLE) = @normInput
        ORDER BY w.WORKORDERID DESC;

    BEGIN TRY
        BEGIN TRAN;

        -- 1c (cont). Thread onto the existing open ticket and return.
        IF @existingWOID IS NOT NULL
        BEGIN
            INSERT INTO dbo.WO_Conversation (WOID, Conv_To, Conv_CC, Conv_Title, [Description], Created_By, Created_On, ExternalMessageId)
            VALUES (@existingWOID, LEFT(ISNULL(@toRecipients, ''), 1000), LEFT(ISNULL(@ccRecipients, ''), 1000),
                    @title, @body, @by, @when, @messageId);
            DECLARE @threadConv BIGINT = SCOPE_IDENTITY();
            UPDATE dbo.WO_Conversation SET recieved_emailid = @threadConv WHERE Id = @threadConv;  -- incoming

            INSERT INTO dbo.WO_update_history (WOID, Field_name, Old_value, New_nValue, Updated_by, Updated_on)
            VALUES (@existingWOID, N'Email', N'', N'Reply threaded from ' + ISNULL(@fromEmail, N'') + N' (same subject, open ticket)', @by, @when);

            COMMIT TRAN;
            SELECT 'Threaded' AS result, @existingWOID AS workOrderId, @threadConv AS conversationId;
            RETURN;
        END

        -- 2. Resolve the sender to an external requester (find-or-create by email).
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
        VALUES (@WOID, N'Created', N'', N'Unassigned ticket created from inbound email ' + ISNULL(@fromEmail, N''), @by, @when);

        -- 7. Acknowledge the sender: queue a confirmation email, sent async by the
        --    outbox worker. [FIN-{id}] in the subject threads the sender's reply back.
        IF @fromEmail IS NOT NULL AND LEN(@fromEmail) > 0
        BEGIN
            DECLARE @ackSubject NVARCHAR(1000) =
                LEFT(N'Re: ' + CONVERT(NVARCHAR(MAX), @title) + N' [FIN-' + CAST(@WOID AS NVARCHAR(20)) + N']', 1000);
            DECLARE @ackBody NVARCHAR(MAX) =
                  N'<p>Dear ' + ISNULL(NULLIF(@fromName, N''), N'there') + N',</p>'
                + N'<p>Thank you for contacting Ali &amp; Sons Finance. We have received your email and created ticket '
                + N'<strong>#' + CAST(@WOID AS NVARCHAR(20)) + N'</strong>. Our team will review it and respond shortly.</p>'
                + N'<p><strong>Subject:</strong> ' + CONVERT(NVARCHAR(MAX), @title) + N'</p>'
                + N'<p style="color:#888;font-size:12px">You can reply to this email to add more information to your request.</p>';

            INSERT INTO dbo.Finance_EmailOutbox (workOrderId, mode, toEmail, ccEmail, bccEmail, subject, htmlBody, inReplyTo, attachmentIds, status)
            VALUES (@WOID, N'ack', @fromEmail, NULL, NULL, @ackSubject, @ackBody, NULL, NULL, N'queued');
        END

        COMMIT TRAN;
        SELECT 'Created' AS result, @WOID AS workOrderId, @newConv AS conversationId;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRAN;
        THROW;
    END CATCH
END
GO
