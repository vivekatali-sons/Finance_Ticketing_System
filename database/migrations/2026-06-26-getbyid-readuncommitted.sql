-- ============================================================================
-- usp_WorkOrder_GetById: read-only ticket-detail SP set to READ UNCOMMITTED so the
-- detail SELECT never blocks on writers (poller resume / on-hold-on-email UPDATEs on
-- WorkOrder), which was causing intermittent 30s command-timeout 500s on the ticket
-- page. Dirty reads are fine for a display. Idempotent (CREATE OR ALTER). Captured from
-- the live patched SP on 2026-06-26.
-- ============================================================================
-- =============================================
-- Stored Procedure: usp_WorkOrder_GetById
-- Description: Gets detailed work order information by ID
-- =============================================
CREATE   PROCEDURE [dbo].[usp_WorkOrder_GetById]
    @WorkOrderId BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;

    SELECT
        w.WORKORDERID AS WorkOrderId,
        w.TITLE AS Title,
        COALESCE(w.DESCRIPTION, (SELECT lo.DESCRIPTION FROM FSS_ServiceDesk.dbo.WorkOrder lo WHERE lo.WORKORDERID = w.WORKORDERID)) AS Description,
        COALESCE(w.RESOLUTION, (SELECT lo.Resolution FROM FSS_ServiceDesk.dbo.WorkOrder lo WHERE lo.WORKORDERID = w.WORKORDERID)) AS Resolution,
        w.OnHoldReason AS OnHoldReason,

        -- Requester Info
        w.REQUESTERID AS RequesterId,
        COALESCE(Cont.Emp_name, r.Full_Name) AS RequesterName,
        COALESCE(Cont.email, r.Email_Address) AS RequesterEmail,
        cnt.mobile_number AS RequesterPhone,
        COALESCE(cont.department, r.Department) AS RequesterDepartment,
        Cont.company_name AS RequesterLocation,

        -- Status & Priority
        w.STATUSID AS StatusId,
        s.STATUSNAME AS StatusName,
        w.PRIORITYID AS PriorityId,
        p.PRIORITYNAME AS PriorityName,

        -- Category Info
        w.CATEGORYID AS CategoryId,
        COALESCE(cat.CATEGORYNAME, ft.MainCatName) AS CategoryName,
        w.SUBCATEGORYID AS SubCategoryId,
        COALESCE(subcat.NAME, ft.SubCatName) AS SubCategoryName,

        w.SectionId AS SectionId,
        fsec.Code AS SectionCode,
        fsec.Name AS SectionName,
        w.FinanceTaxonomyId AS FinanceTaxonomyId,
        w.BusinessUnitId AS BusinessUnitId,
        bu.BUCode AS BUCode,
        bu.BusinessUnitName AS BusinessUnitName,

        -- Technician/Assignment
        w.TECHNICIANID AS TechnicianId,
        COALESCE(Temp.emp_name, Tec.[TECHNICIAN_NAME]) AS TechnicianName,
        COALESCE(Temp.email, Tec.[Emp_EmailID]) AS TechnicianEmail,
        w.TECHNICIANGROUPID AS TechnicianGroupId,
        tgd.TECHNICIANGROUPNAME AS TechnicianGroupName,

        -- Site & Location
        w.SITEID AS SiteId,
        sd.SITENAME AS SiteName,
        w.UsersupportlocationID AS UserSupportLocationId,
        usl.SITENAME AS UserSupportLocationName,

        -- SLA & Dates
        w.SLAID AS SLAId,
        -- SLA shown to users includes the time added by MANDATORY sub-tasks for
        -- this taxonomy node (e.g. Payments carries a mandatory Vendor Reconciliation /
        -- Invoice Booking task). The ticket due date already reflects this; the label now
        -- matches it instead of showing only the sub-category SLA.
        COALESCE(
            SLA.SLANAME,
            CASE WHEN w.FinanceTaxonomyId IS NOT NULL AND ISNULL(mt.TaskDays,0) > 0
                 THEN CONVERT(NVARCHAR(10), ISNULL(ft.SlaDays,0) + mt.TaskDays)
                      + N' Day' + CASE WHEN (ISNULL(ft.SlaDays,0) + mt.TaskDays) = 1 THEN N'' ELSE N's' END
                      + N' (incl. ' + CONVERT(NVARCHAR(10), mt.TaskDays) + N'd mandatory task'
                      + CASE WHEN mt.TaskCnt = 1 THEN N'' ELSE N's' END + N')'
                 ELSE ft.SlaText END
        ) AS SLAName,
        w.CREATEDTIME AS CreatedDate,
        w.DUEBYTIME AS DueDate,
        w.RESOLVEDTIME AS ResolvedDate,
        w.COMPLETEDTIME AS ClosedDate,
        w.RESPONDEDTIME AS FirstResponseDate,

        -- Other
        w.REQUESTTYPEID AS RequestTypeId,
        rtd.NAME AS RequestTypeName,
        w.MODEID AS ModeId,
        Md.MODENAME AS ModeName,
        w.ITEMID AS ItemId,
        COALESCE(Item.NAME, ft.ItemName) AS ItemName,
        w.ServiceCategoryID AS ServiceCategoryId,
        scat.ServiceCategory_name AS ServiceCategoryName

    FROM dbo.WorkOrder w
    LEFT JOIN dbo.Requester AS r ON w.REQUESTERID = r.RequesterId
    LEFT OUTER JOIN dbo.StatusDefinition AS s ON w.STATUSID = s.STATUSID
    LEFT OUTER JOIN dbo.PriorityDefinition AS p ON w.PRIORITYID = p.PRIORITYID
    LEFT OUTER JOIN dbo.SiteDefinition AS sd ON w.SITEID = sd.SITEID
    LEFT OUTER JOIN dbo.TechnicianGroupDefinition AS tgd ON w.TECHNICIANGROUPID = tgd.TECHNICIANGROUPID
    LEFT OUTER JOIN dbo.SiteDefinition AS usl ON usl.SITEID = w.UsersupportlocationID
    LEFT OUTER JOIN dbo.RequestTypeDefinition AS rtd ON rtd.REQUESTTYPEID = w.REQUESTTYPEID
    LEFT OUTER JOIN dbo.ModeDefinition AS Md ON Md.MODEID = w.MODEID
    LEFT OUTER JOIN dbo.CategoryDefinition AS cat ON cat.CATEGORYID = w.CATEGORYID
    LEFT OUTER JOIN dbo.SubCategoryDefinition AS subcat ON subcat.SUBCATEGORYID = w.SUBCATEGORYID
    LEFT OUTER JOIN dbo.Technicians AS Tec ON Tec.TECHNICIANID = w.TECHNICIANID
    LEFT OUTER JOIN dbo.EMPLOYEE_LIST AS Temp ON Tec.TECHNICIAN_EMPID = Temp.emp_id
    LEFT OUTER JOIN dbo.ItemDefinition AS Item ON Item.ITEMID = w.ITEMID
    LEFT OUTER JOIN dbo.SLADefinition AS SLA ON w.SLAID = SLA.SLAID
    LEFT OUTER JOIN dbo.ServiceCategoryDefinition AS scat ON scat.ServiceCategoryID = w.ServiceCategoryID
    LEFT OUTER JOIN dbo.EMPLOYEE_LIST AS Cont ON r.Email_Address = Cont.email
    left outer join dbo.tbl_employee_contact_detail cnt on cont.emp_id=cnt.Emp_id
    LEFT OUTER JOIN dbo.Finance_Taxonomy AS ft ON ft.TaxonomyId = w.FinanceTaxonomyId
    OUTER APPLY (
        SELECT SUM(ISNULL(pt.SlaDays,0)) AS TaskDays, COUNT(*) AS TaskCnt
        FROM dbo.Finance_PredefinedTask pt
        WHERE pt.TaxonomyId = w.FinanceTaxonomyId AND pt.IsMandatory = 1 AND pt.IsActive = 1
    ) mt
    LEFT OUTER JOIN dbo.Finance_Section AS fsec ON fsec.SectionId = w.SectionId
    LEFT OUTER JOIN dbo.BusinessUnitDefinition AS bu ON bu.BusinessUnitId = w.BusinessUnitId
    WHERE w.WORKORDERID = @WorkOrderId;
END
GO
