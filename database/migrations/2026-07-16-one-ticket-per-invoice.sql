-- 2026-07-16 | One ticket per invoice: automated senders bypass the same-subject merge.
-- Oracle Fusion 'FYI: Invoice Created for LPO' emails share ONE subject, so ~600 distinct
-- invoices were collapsing onto ~9 tickets. Senders in Finance_PollerSetting
-- 'NoSubjectMergeSenders' now bypass the merge (each email = own ticket); graphMessageId
-- dedup still blocks true re-fetches. Human same-subject emails still thread (verified).
-- ALSO MIRRORED in poller/Finance.GraphPoller/database/sp_financepoller.sql (boot re-apply).
-- APPLIED LIVE 2026-07-16.

IF NOT EXISTS (SELECT 1 FROM dbo.Finance_PollerSetting WHERE SettingKey='NoSubjectMergeSenders')
  INSERT INTO dbo.Finance_PollerSetting (SettingKey,SettingValue,UpdatedAt) VALUES ('NoSubjectMergeSenders','evjm.fa.sender@workflow.mail.em2.cloud.oracle.com',GETDATE());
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
    DECLARE @when      DATETIME      = ISNULL(CONVERT(DATETIME, SWITCHOFFSET(@receivedAt, DATEPART(TZOFFSET, SYSDATETIMEOFFSET()))), GETDATE());
    DECLARE @normInput NVARCHAR(1000) = dbo.fn_NormalizeSubject(@subject);

    -- 1b. DB-driven sender policy. Default 'all' => every sender opens a ticket.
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
    -- Automated senders (e.g. Oracle Fusion invoice notifications) reuse ONE subject for every
    -- distinct invoice; the same-subject merge below would otherwise collapse them all onto one
    -- ticket. Senders matched by Finance_PollerSetting 'NoSubjectMergeSenders' bypass the merge so
    -- each email opens its own ticket. graphMessageId dedup (top of SP) still blocks true re-fetches.
    DECLARE @noMerge NVARCHAR(MAX) = LOWER(ISNULL((SELECT TOP 1 SettingValue FROM dbo.Finance_PollerSetting WHERE SettingKey = 'NoSubjectMergeSenders'), ''));
    DECLARE @skipMerge BIT = CASE WHEN @noMerge <> '' AND EXISTS (
        SELECT 1 FROM STRING_SPLIT(@noMerge, ',') s
        WHERE LTRIM(RTRIM(s.value)) <> '' AND LOWER(ISNULL(@fromEmail, '')) LIKE '%' + LTRIM(RTRIM(s.value)) + '%'
    ) THEN 1 ELSE 0 END;
    IF @skipMerge = 0 AND @fromEmail IS NOT NULL AND LEN(@fromEmail) > 0
        SELECT TOP 1 @existingWOID = w.WORKORDERID
        FROM dbo.WorkOrder w
        WHERE w.STATUSID NOT IN (3, 4, 602)
          AND (w.ExternalRequesterEmail = @fromEmail OR (@matchReqId IS NOT NULL AND w.REQUESTERID = @matchReqId))
          AND dbo.fn_NormalizeSubject(w.TITLE) = @normInput
        ORDER BY w.WORKORDERID DESC;

    BEGIN TRY
        BEGIN TRAN;

        IF @existingWOID IS NOT NULL
        BEGIN
            INSERT INTO dbo.WO_Conversation (WOID, Conv_To, Conv_CC, Conv_Title, [Description], Created_By, Created_On, ExternalMessageId)
            VALUES (@existingWOID, LEFT(ISNULL(@toRecipients, ''), 1000), LEFT(ISNULL(@ccRecipients, ''), 1000),
                    @title, @body, @by, @when, @messageId);
            DECLARE @threadConv BIGINT = SCOPE_IDENTITY();
            UPDATE dbo.WO_Conversation SET recieved_emailid = @threadConv WHERE Id = @threadConv;

            INSERT INTO dbo.WO_update_history (WOID, Field_name, Old_value, New_nValue, Updated_by, Updated_on)
            VALUES (@existingWOID, N'Email', N'', N'Reply threaded from ' + ISNULL(@fromEmail, N'') + N' (same subject, open ticket)', @by, @when);

            COMMIT TRAN;
            SELECT 'Threaded' AS result, @existingWOID AS workOrderId, @threadConv AS conversationId;
            RETURN;
        END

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

        INSERT INTO dbo.WorkOrder (TITLE, DESCRIPTION, REQUESTERID, STATUSID, CREATEDTIME, ISPARENT,
                                   ExternalRequesterEmail, ExternalRequesterName)
        VALUES (@title, @body, @reqId, 600, @when, 0, @fromEmail, @fromName);
        DECLARE @WOID BIGINT = CAST(SCOPE_IDENTITY() AS BIGINT);

        INSERT INTO dbo.WO_Conversation (WOID, Conv_To, Conv_CC, Conv_Title, [Description], Created_By, Created_On, ExternalMessageId)
        VALUES (@WOID, LEFT(ISNULL(@toRecipients, ''), 1000), LEFT(ISNULL(@ccRecipients, ''), 1000), @title, @body, @by, @when, @messageId);
        DECLARE @newConv BIGINT = SCOPE_IDENTITY();
        UPDATE dbo.WO_Conversation SET recieved_emailid = @newConv WHERE Id = @newConv;

        IF @conversationId IS NOT NULL AND LEN(@conversationId) > 0
            MERGE dbo.Finance_EmailThread AS t
            USING (SELECT @conversationId AS cid, @WOID AS wo) AS s ON t.graphConversationId = s.cid
            WHEN MATCHED THEN UPDATE SET workOrderId = s.wo, updatedAt = SYSUTCDATETIME()
            WHEN NOT MATCHED THEN INSERT (graphConversationId, workOrderId) VALUES (s.cid, s.wo);

        INSERT INTO dbo.WO_update_history (WOID, Field_name, Old_value, New_nValue, Updated_by, Updated_on)
        VALUES (@WOID, N'Created', N'', N'Unassigned ticket created from inbound email ' + ISNULL(@fromEmail, N''), @by, @when);

        -- Acknowledge the sender (async via the outbox worker). [FIN-{id}] threads replies.
        IF @fromEmail IS NOT NULL AND LEN(@fromEmail) > 0
        BEGIN
            DECLARE @ackSubject NVARCHAR(1000) =
                LEFT(N'Re: ' + CONVERT(NVARCHAR(MAX), @title) + N' [FIN-' + CAST(@WOID AS NVARCHAR(20)) + N']', 1000);
            -- Inner fragment only; OutboxWorker wraps it in the Ali & Sons letterhead
            -- (header/footer + logo) at send time, so no chrome/sign-off here.
            DECLARE @ackBody NVARCHAR(MAX) =
                  N'<h2>We have received your email</h2>'
                + N'<p>Dear ' + ISNULL(NULLIF(@fromName, N''), N'there') + N',</p>'
                + N'<p>Thank you for contacting Ali &amp; Sons Finance. We have received your email and created ticket '
                + N'<strong>#' + CAST(@WOID AS NVARCHAR(20)) + N'</strong>. Our team will review it and respond shortly.</p>'
                + N'<p><strong>Subject:</strong> ' + CONVERT(NVARCHAR(MAX), @title) + N'</p>';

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
