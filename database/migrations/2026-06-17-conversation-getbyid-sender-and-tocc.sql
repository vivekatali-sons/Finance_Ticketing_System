CREATE OR ALTER PROCEDURE [dbo].[usp_Conversation_GetById]
    @ConversationId BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        c.Id AS ConversationId,
        c.WOID AS WorkOrderId,
        c.Conv_Title AS ConvTitle,
        c.[Description] AS ConvBody,
        c.recieved_emailid AS ReceivedEmailId,
        COALESCE(re.Email_from, u.FullName, e.emp_name, 'Unknown') AS SenderName,
        COALESCE(re.Email_from, u.Email, e.email) AS SenderEmail,
        c.Conv_To AS ConvTo,
        c.Conv_CC AS ConvCc,
        c.Created_On AS CreatedOn,
        CAST(NULL AS NVARCHAR(500)) AS AttachmentPath,
        CAST(CASE WHEN c.recieved_emailid IS NOT NULL AND c.recieved_emailid <> '' THEN 1 ELSE 0 END AS BIT) AS IsIncoming
    FROM dbo.WO_Conversation c WITH (NOLOCK)
    LEFT JOIN EWS_received_emails re WITH (NOLOCK) ON TRY_CAST(c.recieved_emailid AS BIGINT) = re.SLNO
    LEFT JOIN dbo.Users u ON u.UserId = TRY_CAST(c.Created_By AS BIGINT)
    LEFT JOIN dbo.EMPLOYEE_LIST e ON c.Created_By = e.AD_User
    WHERE c.Id = @ConversationId;
END