CREATE OR ALTER PROCEDURE [dbo].[usp_Conversation_ListByWorkOrderId]
    @WorkOrderId BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        c.Id AS ConversationId,
        c.Conv_Title AS ConvTitle,
        c.Created_On AS CreatedOn,
        c.Conv_To AS ConvTo,
        c.Created_By AS CreatedBy,
        COALESCE(re.Email_from, u.FullName, e.Emp_name, 'Unknown') AS SenderName,
        CAST(CASE WHEN c.recieved_emailid IS NOT NULL AND c.recieved_emailid <> '' THEN 1 ELSE 0 END AS BIT) AS IsIncoming
    FROM dbo.WO_Conversation c
    LEFT JOIN dbo.EWS_received_emails re ON TRY_CAST(c.recieved_emailid AS BIGINT) = re.SLNO
    LEFT JOIN dbo.Users u ON u.UserId = TRY_CAST(c.Created_By AS BIGINT)
    LEFT JOIN dbo.EMPLOYEE_LIST e ON c.Created_By = e.AD_User
    WHERE c.WOID = @WorkOrderId
    ORDER BY c.Created_On DESC;
END