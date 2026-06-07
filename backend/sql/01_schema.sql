-- ============================================================
-- TicketingSystem Database Schema
-- Contains: table creation, stored procedures, functions,
--           views, indexes, and constraints
-- Split from schema_and_seed.sql
-- ============================================================

-- ============================================================
-- TicketingSystem Database Schema Export
-- Generated automatically
-- ============================================================

-- ============================================================
-- SECTION 1: TABLE LIST
-- ============================================================

-- AssetHistoryDetail
-- AssetTypeMaster
-- bkp_SLA_EscalationMatrix_14032025
-- BKP_WorkOrder_30062025_LGL
-- CategoryAssignmentTracker
-- CategoryConsultantMapping
-- CategoryDefinition
-- Change_Request
-- Change_Request_Attachments
-- Change_Request_Biz_Approvers
-- Change_Request_CAB_Members
-- Change_Request_Config
-- Change_Request_Implementation_Steps
-- Change_Request_RB_Plan
-- Change_Request_Types
-- Change_Request_UAT_Users
-- ContractHistoryDetail
-- ContractStatus
-- CR_email_errorlog
-- DepartmentDefinition
-- DepartmentMaster
-- Email_formats
-- EWS_received_emails
-- EWS_received_emails_backup
-- EWS_received_emails_purging
-- EWS_received_toaddress
-- Ext_Requester
-- Holidays
-- ImpactDefinition
-- Issue_category
-- ISTAssetMaster
-- ISTContractRenewalDetail
-- ItemDefinition
-- Knowledge_Issues
-- LocationMaster
-- ModeDefinition
-- Old_SD_ChangeDetail
-- Old_SD_History
-- OldWOID_Ref
-- Permission
-- Preventive_Maint_Task
-- PriorityDefinition
-- ProjectDefinition
-- RequestTypeDefinition
-- RoleDefinition
-- RolePermission
-- SD_Asset_List
-- SD_Asset_Technician
-- SD_AssetList_CheckList
-- SD_blocked_Emails_to_create_WO
-- SD_controlfile
-- SD_controlfile_bkp
-- SD_Dashboard_Access_Matrix
-- SD_email_errorlog
-- SD_email_message
-- SD_email_message_archive
-- SD_main_menu
-- SD_Meeting_rooms
-- SD_Meetingroom_checklist
-- SD_users_menu_access
-- SDeskAttachment
-- Service_TemplateList
-- ServiceCatalog
-- ServiceCategoryDefinition
-- SiteDefinition
-- SLA_EscalationLevels
-- SLA_EscalationMatrix
-- SLA_workorder_notification_history
-- SLADefinition
-- StatusDefinition
-- StatusMaster
-- StatusReasonDefinition
-- SubCategoryDefinition
-- SupplierMaster
-- Support_Feedback
-- TaskDetails
-- TaskTemplateDetails
-- TaskTypeDefinition
-- tbl_ea_employees_migrated_as
-- Team_Master
-- Technician_group_mapping
-- TechnicianGroupDefinition
-- Technicians
-- temp_pmtask
-- temp_upld_asset
-- TenderType
-- tmp_PODetail
-- tmp_SW_Contract_Detail
-- tmp_users
-- tmp_wo_sep22
-- UrgencyDefinition
-- Users
-- Usersupport_location_Definition
-- VendorMaster
-- WO_approvals
-- WO_Attachments
-- WO_Conversation
-- WO_conversation_924
-- WO_Conversation_Attachment
-- WO_Conversation_Backup_4697
-- WO_onhold_history
-- Wo_reopen_history
-- WO_update_history
-- WorkingHours
-- WorkOrder
-- WorkOrder_Backup_20260119
-- WorkOrder_Backup_20260119_2
-- WorkOrder_duedate_flag
-- Workorder_notes
-- WorkOrder_OnHoldHistory
-- WorkOrder_ReopenHistory
-- WorkOrder_stage_wise
-- WorkOrder_Update_History
-- WorkOrder_UpdateHistory

-- EMPLOYEE_LIST
-- tbl_employee_contact_detail
-- tbl_token_redirect

-- Total tables: 117

-- ============================================================
-- SECTION 2: CREATE TABLE STATEMENTS
-- ============================================================

-- Table: AssetHistoryDetail
CREATE TABLE [dbo].[AssetHistoryDetail] (
    [ID] bigint IDENTITY(1,1) NOT NULL,
    [AssetID] bigint NULL,
    [FieldName] varchar(300) NULL,
    [FromValue] varchar(MAX) NULL,
    [ToValue] varchar(MAX) NULL,
    [UpdatedDate] datetime NULL,
    [UpdatedBy] varchar(300) NULL,
    CONSTRAINT [PK_AssetHistoryDetail] PRIMARY KEY CLUSTERED ([ID])
);
GO

-- Table: AssetTypeMaster
CREATE TABLE [dbo].[AssetTypeMaster] (
    [ID] bigint IDENTITY(1,1) NOT NULL,
    [AssetType] nvarchar(100) NULL,
    CONSTRAINT [PK_AssetTypeMaster] PRIMARY KEY CLUSTERED ([ID])
);
GO

-- Table: bkp_SLA_EscalationMatrix_14032025
CREATE TABLE [dbo].[bkp_SLA_EscalationMatrix_14032025] (
    [SLNO] bigint IDENTITY(1,1) NOT NULL,
    [Technician_id] bigint NULL,
    [SLA_Level] int NULL,
    [Escalate_to] bigint NULL
);
GO

-- Table: BKP_WorkOrder_30062025_LGL
CREATE TABLE [dbo].[BKP_WorkOrder_30062025_LGL] (
    [WORKORDERID] bigint IDENTITY(1,1) NOT NULL,
    [REQUESTERID] bigint NULL,
    [CREATEDBYID] varchar(20) NULL,
    [CREATEDTIME] datetime NOT NULL,
    [RESPONDEDTIME] datetime NULL,
    [DUEBYTIME] datetime NULL,
    [COMPLETEDTIME] datetime NULL,
    [TIMESPENTONREQ] bigint NULL,
    [TITLE] varchar(1000) NULL,
    [DESCRIPTION] nvarchar(MAX) NULL,
    [AUTOCLOSETIME] datetime NULL,
    [ISPARENT] bit NULL,
    [FR_DUETIME] datetime NULL,
    [RESOLVEDTIME] datetime NULL,
    [REQUESTTYPEID] bigint NULL,
    [IMPACTID] bigint NULL,
    [URGENCYID] bigint NULL,
    [PRIORITYID] bigint NULL,
    [STATUSID] bigint NULL,
    [MODEID] bigint NULL,
    [ISSUECATEGORYID] bigint NULL,
    [SLAID] bigint NULL,
    [SITEID] bigint NULL,
    [CATEGORYID] bigint NULL,
    [SUBCATEGORYID] bigint NULL,
    [ITEMID] bigint NULL,
    [TECHNICIANGROUPID] bigint NULL,
    [TECHNICIANID] bigint NULL,
    [ServiceCategoryID] bigint NULL,
    [UsersupportlocationID] bigint NULL,
    [ProjectID] bigint NULL,
    [Contact_number] varchar(20) NULL,
    [Resolution] nvarchar(MAX) NULL,
    [Reason_for_update] nvarchar(250) NULL,
    [Attachment] nvarchar(250) NULL,
    [Email_requestid] bigint NULL,
    [Worklog_hourstaken] int NULL,
    [Worklog_Minutestaken] int NULL,
    [TemplateID] bigint NULL,
    [Modify_by] varchar(50) NULL,
    [Modify_on] datetime NULL,
    [is_unread] bit NULL,
    [is_ack_sent] bit NULL,
    [WO_Close_mode] varchar(10) NULL,
    [IsScalated] bit NULL,
    [On_Hold_Reason] nvarchar(MAX) NULL,
    [is_duedate_updated] bit NULL,
    [isroom_check_task] bit NULL,
    [IsYardCheckList] bit NULL,
    [User_survey_rating] varchar(30) NULL,
    [User_survey_comments] varchar(500) NULL,
    [Is_user_feedback_email_send] bit NULL,
    [is_waiting_clrfc] bit NULL,
    [sla_violate_alert1] bit NULL,
    [sla_violate_alert2] bit NULL
);
GO

-- Table: CategoryAssignmentTracker
CREATE TABLE [dbo].[CategoryAssignmentTracker] (
    [CategoryId] bigint NOT NULL,
    [LastAssignedTechnicianId] bigint NULL,
    [LastAssignedDate] datetime NULL,
    CONSTRAINT [PK_CategoryAssignmentTracker] PRIMARY KEY CLUSTERED ([CategoryId])
);
GO

-- Table: CategoryConsultantMapping
CREATE TABLE [dbo].[CategoryConsultantMapping] (
    [Id] int IDENTITY(1,1) NOT NULL,
    [CategoryId] bigint NOT NULL,
    [TechnicianId] bigint NOT NULL,
    [AssignmentOrder] int NOT NULL DEFAULT ((1)),
    [IsActive] bit NULL DEFAULT ((1)),
    CONSTRAINT [PK_CategoryConsultantMapping] PRIMARY KEY CLUSTERED ([Id])
);
GO

ALTER TABLE [dbo].[CategoryConsultantMapping] ADD CONSTRAINT [UQ_CategoryTechnician] UNIQUE ([CategoryId], [TechnicianId]);
GO

CREATE INDEX [IX_CategoryConsultantMapping_Category] ON [dbo].[CategoryConsultantMapping] (CategoryId);
GO

-- Table: CategoryDefinition
CREATE TABLE [dbo].[CategoryDefinition] (
    [CATEGORYID] bigint NOT NULL,
    [CATEGORYNAME] nvarchar(100) NOT NULL,
    [CATEGORYDESCRIPTION] nvarchar(250) NULL,
    [ISDELETED] bit NULL DEFAULT ('0'),
    CONSTRAINT [PK_CategoryDefinition] PRIMARY KEY CLUSTERED ([CATEGORYID])
);
GO

ALTER TABLE [dbo].[CategoryDefinition] ADD CONSTRAINT [CategoryDefinition_UK1] UNIQUE ([CATEGORYNAME]);
GO

-- Table: Change_Request
CREATE TABLE [dbo].[Change_Request] (
    [CR_NO] int IDENTITY(1,1) NOT NULL,
    [REQUESTERID] varchar(20) NULL,
    [CREATEDBYID] varchar(20) NULL,
    [CREATEDTIME] datetime NULL,
    [IMPACT] int NULL,
    [PRIORITY] int NULL,
    [URGENCY] int NULL,
    [CATEGORY] int NULL,
    [SUBCATEGORY] int NULL,
    [ITEM] int NULL,
    [GROUP_ID] int NULL,
    [CHANGE_APPROVER] int NULL,
    [SD_TICKET_NO] varchar(15) NULL,
    [SUBJECT] nvarchar(250) NULL,
    [CURRENT_PROCESS] ntext NULL,
    [REQUIREMENT] ntext NULL,
    [PROPOSED_PROCESS] ntext NULL,
    [IMPLEMENTATION_STEPS] ntext NULL,
    [TIMELINE] nvarchar(4000) NULL,
    [CR_STATUS] varchar(20) NULL,
    [CR_Approval_Status] varchar(15) NULL DEFAULT (''),
    [CR_Reviewer] varchar(15) NULL DEFAULT (''),
    [CR_Approval_Comments] nvarchar(4000) NULL DEFAULT (''),
    [CR_Approval_updated_on] datetime NULL DEFAULT (NULL),
    [CR_Approval_updated_by] varchar(15) NULL DEFAULT (''),
    [CR_Type] varchar(15) NULL DEFAULT (''),
    [Reviewer_Comments] nvarchar(4000) NULL DEFAULT (''),
    [Review_updated_on] datetime NULL DEFAULT (NULL),
    [Review_updated_by] varchar(15) NULL DEFAULT (''),
    [plan_updated_by] varchar(15) NULL DEFAULT (''),
    [plan_updated_on] datetime NULL DEFAULT (NULL),
    [Implementer_ID] varchar(15) NULL DEFAULT (''),
    [implementation_status] bit NULL,
    [implementation_comments] text NULL,
    [impl_updated_on] datetime NULL DEFAULT (NULL),
    [impl_updated_by] varchar(20) NULL DEFAULT (NULL),
    [completion_status] bit NULL DEFAULT ((0)),
    [completion_comments] nvarchar(4000) NULL DEFAULT (''),
    [completion_updated_on] datetime NULL DEFAULT (NULL),
    [completion_updated_by] varchar(15) NULL DEFAULT (''),
    [cr_stage] varchar(15) NULL DEFAULT ('new'),
    [CAB_Meeting_Date] date NULL DEFAULT (NULL),
    [CAB_meeting_details] nvarchar(4000) NULL DEFAULT (''),
    [CAB_mtng_updated_on] datetime NULL DEFAULT (NULL),
    [CAB_mtng_updated_by] int NULL DEFAULT ((0)),
    [Business_Impact_1] varchar(20) NULL DEFAULT (''),
    [Business_Impact_2] varchar(20) NULL DEFAULT (''),
    [Business_Impact_3] varchar(20) NULL DEFAULT (''),
    [Technical_Impact_1] varchar(20) NULL DEFAULT (''),
    [Technical_Impact_2] varchar(20) NULL DEFAULT (''),
    [Technical_Impact_3] varchar(20) NULL DEFAULT (''),
    [CR_Purpose] text NULL DEFAULT (NULL),
    [cr_category] int NULL DEFAULT ((0)),
    [moved_to_live] varchar(20) NULL DEFAULT (''),
    [moved_to_live_comments] varchar(4000) NULL DEFAULT (''),
    [moved_to_live_updated_on] datetime NULL DEFAULT (NULL),
    [moved_to_live_updated_by] varchar(20) NULL DEFAULT (''),
    [ORA_Tech_Required] varchar(20) NULL DEFAULT (''),
    [ORA_Tech_Approver] varchar(20) NULL DEFAULT (''),
    [Live_Implementer] varchar(20) NULL DEFAULT (''),
    [created_tech_id] int NOT NULL DEFAULT ((0))
);
GO

-- Table: Change_Request_Attachments
CREATE TABLE [dbo].[Change_Request_Attachments] (
    [ID] int IDENTITY(1,1) NOT NULL,
    [CR_NO] int NULL,
    [File_Title] nvarchar(250) NULL,
    [File_Name] nvarchar(250) NULL,
    [Added_By] int NULL,
    [Added_On] datetime NULL
);
GO

-- Table: Change_Request_Biz_Approvers
CREATE TABLE [dbo].[Change_Request_Biz_Approvers] (
    [rec_id] int IDENTITY(1,1) NOT NULL,
    [cr_no] int NULL,
    [member_id] int NULL,
    [Emp_ID] varchar(15) NULL DEFAULT (''),
    [Emp_Name] varchar(150) NULL DEFAULT (''),
    [Emp_Email] varchar(150) NULL DEFAULT (''),
    [added_by] int NULL DEFAULT ((0)),
    [added_on] datetime NULL DEFAULT (NULL),
    [approval_status] varchar(15) NULL,
    [actioned_on] datetime NULL,
    [approver_comments] varchar(4000) NULL
);
GO

-- Table: Change_Request_CAB_Members
CREATE TABLE [dbo].[Change_Request_CAB_Members] (
    [rec_id] int IDENTITY(1,1) NOT NULL,
    [cr_no] int NULL,
    [member_id] int NULL,
    [Emp_ID] varchar(15) NULL DEFAULT (''),
    [Emp_Name] varchar(150) NULL DEFAULT (''),
    [Emp_Email] varchar(150) NULL DEFAULT (''),
    [added_by] int NULL DEFAULT ((0)),
    [added_on] datetime NULL DEFAULT (NULL),
    [CAB_Meeting_Date] date NULL DEFAULT (NULL)
);
GO

-- Table: Change_Request_Config
CREATE TABLE [dbo].[Change_Request_Config] (
    [IST_VP_ID] varchar(5) NULL,
    [IST_VP_approval_required] bit NULL,
    [IST_VP_Name] varchar(125) NULL,
    [IST_VP_Email_ID] varchar(125) NULL
);
GO

-- Table: Change_Request_Implementation_Steps
CREATE TABLE [dbo].[Change_Request_Implementation_Steps] (
    [ID] int IDENTITY(1,1) NOT NULL,
    [PLAN_DETAILS] nvarchar(4000) NULL,
    [completion_date] date NULL,
    [added_by] int NULL,
    [added_on] datetime NULL,
    [REQUEST_ID] int NULL
);
GO

-- Table: Change_Request_RB_Plan
CREATE TABLE [dbo].[Change_Request_RB_Plan] (
    [ID] int IDENTITY(1,1) NOT NULL,
    [plan_details] nvarchar(4000) NULL,
    [plan_start_date] datetime NULL,
    [plan_finish_date] datetime NULL,
    [plan_owner] varchar(200) NULL,
    [added_by] varchar(200) NULL,
    [added_on] datetime NULL,
    [RB_Type] char(1) NULL,
    [request_id] int NULL
);
GO

-- Table: Change_Request_Types
CREATE TABLE [dbo].[Change_Request_Types] (
    [cr_id] int IDENTITY(1,1) NOT NULL,
    [cr_type_name] varchar(100) NULL,
    [is_active] bit NULL
);
GO

-- Table: Change_Request_UAT_Users
CREATE TABLE [dbo].[Change_Request_UAT_Users] (
    [rec_id] int IDENTITY(1,1) NOT NULL,
    [cr_no] int NULL,
    [member_id] int NULL,
    [Emp_ID] varchar(15) NULL DEFAULT (''),
    [Emp_Name] varchar(150) NULL DEFAULT (''),
    [Emp_Email] varchar(150) NULL DEFAULT (''),
    [added_by] int NULL DEFAULT ((0)),
    [added_on] datetime NULL DEFAULT (NULL),
    [uat_status] varchar(15) NULL,
    [actioned_on] datetime NULL,
    [uat_comments] varchar(4000) NULL
);
GO

-- Table: ContractHistoryDetail
CREATE TABLE [dbo].[ContractHistoryDetail] (
    [ID] bigint IDENTITY(1,1) NOT NULL,
    [ContractID] bigint NULL,
    [FieldName] varchar(300) NULL,
    [FromValue] varchar(MAX) NULL,
    [ToValue] varchar(MAX) NULL,
    [UpdatedDate] datetime NULL,
    [UpdatedBy] varchar(300) NULL,
    CONSTRAINT [PK_ContractHistoryDetail] PRIMARY KEY CLUSTERED ([ID])
);
GO

-- Table: ContractStatus
CREATE TABLE [dbo].[ContractStatus] (
    [ID] bigint IDENTITY(1,1) NOT NULL,
    [Status] varchar(100) NULL,
    CONSTRAINT [PK_ContractStatus] PRIMARY KEY CLUSTERED ([ID])
);
GO

-- Table: CR_email_errorlog
CREATE TABLE [dbo].[CR_email_errorlog] (
    [SLNO] bigint IDENTITY(1,1) NOT NULL,
    [email_rowid] bigint NULL,
    [error_time] datetime NULL,
    [error_msg] varchar(MAX) NULL
);
GO

-- Table: DepartmentDefinition
CREATE TABLE [dbo].[DepartmentDefinition] (
    [DEPTID] bigint NOT NULL,
    [DEPTNAME] nvarchar(100) NOT NULL,
    [DEPTHEADID] bigint NULL,
    [PHONENO] nvarchar(50) NULL,
    [FAX] nvarchar(50) NULL,
    [SITEID] bigint NULL,
    [DEPTDESC] nvarchar(250) NULL,
    [ISDELETED] bit NULL DEFAULT ('0'),
    [CIID] bigint NOT NULL,
    CONSTRAINT [PK_DepartmentDefinition] PRIMARY KEY CLUSTERED ([DEPTID])
);
GO

ALTER TABLE [dbo].[DepartmentDefinition] ADD CONSTRAINT [DepartmentDefinition_UK] UNIQUE ([DEPTNAME], [SITEID]);
GO
ALTER TABLE [dbo].[DepartmentDefinition] ADD CONSTRAINT [DepartmentDefinition_UK1] UNIQUE ([CIID]);
GO

-- Table: DepartmentMaster
CREATE TABLE [dbo].[DepartmentMaster] (
    [ID] bigint IDENTITY(1,1) NOT NULL,
    [Department] nvarchar(100) NULL,
    [HOD_ID] varchar(50) NULL,
    [HOD_Name] varchar(300) NULL,
    CONSTRAINT [PK_DepartmentMaster] PRIMARY KEY CLUSTERED ([ID])
);
GO

-- Table: Email_formats
CREATE TABLE [dbo].[Email_formats] (
    [SLNO] bigint IDENTITY(1,1) NOT NULL,
    [Format_name] varchar(100) NULL,
    [Email_Content] varchar(MAX) NULL,
    [Email_Subject] varchar(500) NULL,
    [Created_by] varchar(100) NULL,
    [Created_on] datetime NULL,
    [Modify_by] varchar(100) NULL,
    [Modify_on] datetime NULL,
    CONSTRAINT [PK_Email_formats] PRIMARY KEY CLUSTERED ([SLNO])
);
GO

-- Table: EWS_received_emails
CREATE TABLE [dbo].[EWS_received_emails] (
    [SLNO] bigint IDENTITY(1,1) NOT NULL,
    [Email_from] varchar(500) NULL,
    [Email_subject] varchar(5000) NULL,
    [Email_body] varchar(MAX) NULL,
    [Email_received_on] datetime NULL,
    [Is_ticket_created] bit NULL DEFAULT ((0)),
    [message_ews_id] varchar(1000) NULL,
    CONSTRAINT [PK_EWS_received_emails] PRIMARY KEY CLUSTERED ([SLNO])
);
GO

-- Table: EWS_received_emails_backup
CREATE TABLE [dbo].[EWS_received_emails_backup] (
    [SLNO] bigint IDENTITY(1,1) NOT NULL,
    [Email_from] varchar(500) NULL,
    [Email_subject] varchar(5000) NULL,
    [Email_body] varchar(MAX) NULL,
    [Email_received_on] datetime NULL,
    [Is_ticket_created] bit NULL
);
GO

-- Table: EWS_received_emails_purging
CREATE TABLE [dbo].[EWS_received_emails_purging] (
    [SLNO] bigint NOT NULL,
    [Email_from] varchar(500) NULL,
    [Email_subject] varchar(5000) NULL,
    [Email_body] varchar(MAX) NULL,
    [Email_received_on] datetime NULL,
    [Is_ticket_created] bit NULL DEFAULT ((0)),
    [message_ews_id] varchar(1000) NULL,
    CONSTRAINT [PK_EWS_received_emails_purging] PRIMARY KEY CLUSTERED ([SLNO])
);
GO

-- Table: EWS_received_toaddress
CREATE TABLE [dbo].[EWS_received_toaddress] (
    [SLNO] bigint IDENTITY(1,1) NOT NULL,
    [HSLNO] bigint NULL,
    [Email_add] varchar(500) NULL,
    [TO_CC] varchar(10) NULL,
    CONSTRAINT [PK_EWS_received_toaddress] PRIMARY KEY CLUSTERED ([SLNO])
);
GO

-- Table: EMPLOYEE_LIST (local substitute for dbo.EMPLOYEE_LIST / V_EMPLOYEE_list)
CREATE TABLE [dbo].[EMPLOYEE_LIST] (
    [emp_id] bigint NOT NULL,
    [emp_name] nvarchar(300) NULL,
    [email] nvarchar(200) NULL,
    [department] nvarchar(200) NULL,
    [company_name] nvarchar(200) NULL,
    [AD_User] nvarchar(100) NULL,
    [Status] char(1) NULL DEFAULT 'A',
    [telephone_number] nvarchar(50) NULL,
    [Mobile_number] nvarchar(50) NULL,
    [reporting_to_id] bigint NULL,
    [user_emailid] nvarchar(200) NULL,
    CONSTRAINT [PK_EMPLOYEE_LIST] PRIMARY KEY CLUSTERED ([emp_id])
);
GO

-- Table: Ext_Requester
CREATE TABLE [dbo].[Ext_Requester] (
    [RequesterId] bigint IDENTITY(999900,1) NOT NULL,
    [First_Name] varchar(200) NULL,
    [Last_Name] varchar(200) NULL,
    [Ad_user] varchar(100) NULL,
    [Logon_Name] varchar(100) NULL,
    [Email_Address] varchar(100) NULL,
    [Account_Status] varchar(100) NULL
);
GO

-- Table: Holidays
CREATE TABLE [dbo].[Holidays] (
    [HolidayId] int IDENTITY(1,1) NOT NULL,
    [HolidayDate] date NOT NULL,
    [Description] nvarchar(200) NULL,
    [CreatedDate] datetime NULL DEFAULT (getdate()),
    CONSTRAINT [PK_Holidays] PRIMARY KEY CLUSTERED ([HolidayId])
);
GO

CREATE INDEX [IX_Holidays_Date] ON [dbo].[Holidays] (HolidayDate);
GO

-- Table: ImpactDefinition
CREATE TABLE [dbo].[ImpactDefinition] (
    [IMPACTID] bigint NOT NULL,
    [NAME] nvarchar(100) NOT NULL,
    [DESCRIPTION] nvarchar(250) NULL,
    [ISDELETED] bit NULL DEFAULT ('0'),
    CONSTRAINT [PK_ImpactDefinition] PRIMARY KEY CLUSTERED ([IMPACTID])
);
GO

ALTER TABLE [dbo].[ImpactDefinition] ADD CONSTRAINT [ImpactDefinition_UK1] UNIQUE ([NAME]);
GO

-- Table: Issue_category
CREATE TABLE [dbo].[Issue_category] (
    [ISSUECATEGORYID] bigint IDENTITY(1,1) NOT NULL,
    [NAME] varchar(100) NULL,
    [order_by] int NULL,
    [ISDELETED] bit NULL,
    CONSTRAINT [PK_Issue_category] PRIMARY KEY CLUSTERED ([ISSUECATEGORYID])
);
GO

-- Table: ISTAssetMaster
CREATE TABLE [dbo].[ISTAssetMaster] (
    [AssetID] bigint IDENTITY(1,1) NOT NULL,
    [SDRequestID] nvarchar(100) NULL,
    [AssetName] nvarchar(100) NULL,
    [AssetTypeID] bigint NULL,
    [ProductName] nvarchar(100) NULL,
    [SerialNo] nvarchar(100) NULL,
    [AssetUserName] nvarchar(100) NULL,
    [DepartmentID] bigint NULL,
    [LocationID] bigint NULL,
    [StatusID] bigint NULL,
    [Price] numeric(18,2) NULL,
    [MRNo] nvarchar(100) NULL,
    [PONo] nvarchar(100) NULL,
    [PODate] datetime NULL,
    [SupplierID] bigint NULL,
    [LeaseStartDate] datetime NULL,
    [LeaseFinishDate] datetime NULL,
    [Remarks] nvarchar(MAX) NULL,
    [AD_ID] varchar(50) NULL,
    [Emp_ID] varchar(50) NULL,
    [is_QRcode_print_required] bit NULL DEFAULT ((0)),
    [last_update_by] varchar(100) NULL,
    [last_update_on] datetime NULL,
    [added_on] datetime NULL,
    [added_by] varchar(100) NULL,
    CONSTRAINT [PK_ISTAssetMaster] PRIMARY KEY CLUSTERED ([AssetID])
);
GO

-- Table: ISTContractRenewalDetail
CREATE TABLE [dbo].[ISTContractRenewalDetail] (
    [ContractID] bigint IDENTITY(1,1) NOT NULL,
    [ContractNumber] varchar(250) NULL,
    [ContractName] varchar(250) NULL,
    [Description] varchar(250) NULL,
    [VendorID] bigint NULL,
    [NumberOfLicense] varchar(50) NULL,
    [StatusID] bigint NULL,
    [TenderTypeID] bigint NULL,
    [ITContactPerson] bigint NULL,
    [ValidFrom] datetime NULL,
    [ActiveTill] datetime NULL,
    [Remarks] varchar(MAX) NULL,
    CONSTRAINT [PK_ISTContractRenewalDetail] PRIMARY KEY CLUSTERED ([ContractID])
);
GO

-- Table: ItemDefinition
CREATE TABLE [dbo].[ItemDefinition] (
    [ITEMID] bigint NOT NULL,
    [SUBCATEGORYID] bigint NOT NULL,
    [NAME] nvarchar(100) NOT NULL,
    [DESCRIPTION] nvarchar(250) NULL,
    [ISDELETED] bit NULL DEFAULT ('0'),
    CONSTRAINT [PK_ItemDefinition] PRIMARY KEY CLUSTERED ([ITEMID])
);
GO

ALTER TABLE [dbo].[ItemDefinition] ADD CONSTRAINT [IemDefinition_UK] UNIQUE ([SUBCATEGORYID], [NAME]);
GO

-- Table: Knowledge_Issues
CREATE TABLE [dbo].[Knowledge_Issues] (
    [Id] int IDENTITY(1,1) NOT NULL,
    [title] varchar(1000) NULL,
    [description] varchar(MAX) NULL,
    [solution_type] varchar(50) NULL,
    [keywords] varchar(250) NULL,
    [author] varchar(50) NULL,
    [created_by] varchar(50) NULL,
    [created_on] datetime NULL,
    [Original_Name] nvarchar(250) NULL,
    [Attachment_Path] nvarchar(250) NULL,
    [CATEGORYID] bigint NULL,
    [SUBCATEGORYID] bigint NULL,
    [REF_WORKORDERID] bigint NULL,
    [modified_by] varchar(50) NULL,
    [modified_on] datetime NULL,
    CONSTRAINT [PK_Knowledge_Issues] PRIMARY KEY CLUSTERED ([Id])
);
GO

-- Table: LocationMaster
CREATE TABLE [dbo].[LocationMaster] (
    [ID] bigint IDENTITY(1,1) NOT NULL,
    [Location] nvarchar(100) NULL,
    CONSTRAINT [PK_LocationMaster] PRIMARY KEY CLUSTERED ([ID])
);
GO

-- Table: ModeDefinition
CREATE TABLE [dbo].[ModeDefinition] (
    [MODEID] bigint NOT NULL,
    [MODENAME] nvarchar(100) NOT NULL,
    [MODEDESCRIPTION] nvarchar(250) NULL,
    [ISDELETED] bit NULL DEFAULT ('0'),
    CONSTRAINT [PK_ModeDefinition] PRIMARY KEY CLUSTERED ([MODEID])
);
GO

ALTER TABLE [dbo].[ModeDefinition] ADD CONSTRAINT [ModeDefinition_UK1] UNIQUE ([MODENAME]);
GO

-- Table: Old_SD_ChangeDetail
CREATE TABLE [dbo].[Old_SD_ChangeDetail] (
    [CHANGEID] bigint NOT NULL,
    [TECHNICIAN] nvarchar(200) NULL,
    [CATEGORY_NAME] nvarchar(100) NULL,
    [SUBCATEGORY_NAME] nvarchar(100) NULL,
    [ITEM_NAME] nvarchar(100) NULL,
    [PRIORITY_NAME] nvarchar(100) NULL,
    [CHANGETYPE] nvarchar(100) NULL,
    [REQUESTED_BY] nvarchar(200) NULL,
    [CREATED_DATE] datetime NULL,
    [END_DATE] datetime NULL,
    [CHANGE_STATUS] nvarchar(100) NULL,
    [Team_Lead] varchar(200) NULL
);
GO

-- Table: Old_SD_History
CREATE TABLE [dbo].[Old_SD_History] (
    [Request_ID] bigint NULL,
    [Sitename ] nvarchar(100) NULL,
    [Department] nvarchar(100) NULL,
    [Priority] nvarchar(100) NULL,
    [RequestType] nvarchar(100) NULL,
    [Technician] nvarchar(200) NULL,
    [Created_Date] datetime NULL,
    [Responded_Date] varchar(19) NULL,
    [Due_date] datetime NULL,
    [completed_Date] varchar(19) NULL,
    [status] nvarchar(100) NULL,
    [Mode] nvarchar(100) NULL,
    [Requester] nvarchar(200) NULL,
    [Impact] nvarchar(100) NULL,
    [Urgency] nvarchar(100) NULL,
    [Category] nvarchar(100) NULL,
    [Subcategory_Name] nvarchar(100) NULL,
    [Item] nvarchar(100) NULL,
    [Queue] nvarchar(50) NULL,
    [Resolution_Breach] bit NULL,
    [First_Response_Breach] bit NULL,
    [Title] nvarchar(250) NULL,
    [Time_Spent] varchar(36) NULL,
    [Time_Spent_Created_Time] datetime NULL,
    [Time_Spent_Technician] nvarchar(200) NULL,
    [SLA_Violations] varchar(10) NULL,
    [ResolvedDate] datetime NULL
);
GO

-- Table: OldWOID_Ref
CREATE TABLE [dbo].[OldWOID_Ref] (
    [WorkOrderID] bigint NULL,
    [NewWOID] bigint NULL,
    [is_sent] bit NULL DEFAULT ((0))
);
GO

-- Table: Permission
CREATE TABLE [dbo].[Permission] (
    [PermissionId] int IDENTITY(1,1) NOT NULL,
    [PermissionKey] nvarchar(100) NOT NULL,
    [Module] nvarchar(50) NOT NULL,
    [DisplayName] nvarchar(200) NOT NULL,
    [DisplayOrder] int NOT NULL DEFAULT ((0)),
    CONSTRAINT [PK_Permission] PRIMARY KEY CLUSTERED ([PermissionId])
);
GO

ALTER TABLE [dbo].[Permission] ADD CONSTRAINT [UQ__Permissi__8884ABD48008BDD0] UNIQUE ([PermissionKey]);
GO

-- Table: Preventive_Maint_Task
CREATE TABLE [dbo].[Preventive_Maint_Task] (
    [REQUESTERID] bigint NULL,
    [CREATEDBYID] varchar(20) NULL,
    [Hours_SLA] int NULL,
    [TITLE] nvarchar(250) NULL,
    [DESCRIPTION] nvarchar(MAX) NULL,
    [REQUESTTYPEID] bigint NULL,
    [PRIORITYID] bigint NULL,
    [STATUSID] bigint NULL,
    [MODEID] bigint NULL,
    [UsersupportlocationID] bigint NULL,
    [SITEID] bigint NULL,
    [ISSUECATEGORYID] bigint NULL,
    [SLAID] bigint NULL,
    [CATEGORYID] bigint NULL,
    [SUBCATEGORYID] bigint NULL,
    [ITEMID] bigint NULL,
    [TECHNICIANGROUPID] bigint NULL,
    [TECHNICIANID] bigint NULL,
    [ServiceCategoryID] bigint NULL,
    [TemplateID] bigint NULL,
    [sch] varchar(50) NULL,
    [time] int NULL,
    [SLNO] bigint IDENTITY(1,1) NOT NULL,
    [day_name] varchar(10) NULL,
    [is_roomcheck] bit NULL,
    [IsYardCheckList] bit NULL,
    [IMPACTID] bigint NULL,
    [URGENCYID] bigint NULL,
    [ISPARENT] bit NULL DEFAULT ((0))
);
GO

-- Table: PriorityDefinition
CREATE TABLE [dbo].[PriorityDefinition] (
    [PRIORITYID] bigint NOT NULL,
    [PRIORITYNAME] nvarchar(100) NOT NULL,
    [PRIORITYCOLOR] nvarchar(100) NULL,
    [PRIORITYORDER] bigint NOT NULL,
    [PRIORITYDESCRIPTION] nvarchar(250) NULL,
    [ISDELETED] bit NULL DEFAULT ('0'),
    CONSTRAINT [PK_PriorityDefinition] PRIMARY KEY CLUSTERED ([PRIORITYID])
);
GO

ALTER TABLE [dbo].[PriorityDefinition] ADD CONSTRAINT [PriorityDefinition_UK1] UNIQUE ([PRIORITYNAME]);
GO
ALTER TABLE [dbo].[PriorityDefinition] ADD CONSTRAINT [PriorityDefinition_UK2] UNIQUE ([PRIORITYORDER]);
GO

-- Table: ProjectDefinition
CREATE TABLE [dbo].[ProjectDefinition] (
    [ProjectID] bigint IDENTITY(1,1) NOT NULL,
    [Project_name] varchar(100) NULL,
    [ORDER_BY] int NULL,
    [ISDELETED] bit NULL,
    CONSTRAINT [PK_ProjectDefinition] PRIMARY KEY CLUSTERED ([ProjectID])
);
GO

-- Table: RequestTypeDefinition
CREATE TABLE [dbo].[RequestTypeDefinition] (
    [REQUESTTYPEID] bigint NOT NULL,
    [NAME] nvarchar(100) NOT NULL,
    [DESCRIPTION] nvarchar(250) NULL,
    [ISDELETED] bit NULL DEFAULT ('0'),
    CONSTRAINT [PK_RequestTypeDefinition] PRIMARY KEY CLUSTERED ([REQUESTTYPEID])
);
GO

ALTER TABLE [dbo].[RequestTypeDefinition] ADD CONSTRAINT [RequestTypeDefinition_UK1] UNIQUE ([NAME]);
GO

-- Table: RoleDefinition
CREATE TABLE [dbo].[RoleDefinition] (
    [RoleId] int IDENTITY(1,1) NOT NULL,
    [RoleName] nvarchar(50) NOT NULL,
    [Description] nvarchar(200) NULL,
    [IsActive] bit NOT NULL DEFAULT ((1)),
    [CreatedDate] datetime NOT NULL DEFAULT (getdate()),
    [TicketScope] nvarchar(20) NOT NULL DEFAULT ('all'),
    CONSTRAINT [PK_RoleDefinition] PRIMARY KEY CLUSTERED ([RoleId])
);
GO

ALTER TABLE [dbo].[RoleDefinition] ADD CONSTRAINT [UQ__RoleDefi__8A2B616043DB0C40] UNIQUE ([RoleName]);
GO

-- Table: RolePermission
CREATE TABLE [dbo].[RolePermission] (
    [RoleId] int NOT NULL,
    [PermissionId] int NOT NULL,
    CONSTRAINT [PK_RolePermission] PRIMARY KEY CLUSTERED ([RoleId], [PermissionId])
);
GO

ALTER TABLE [dbo].[RolePermission] ADD CONSTRAINT [FK_RolePermission_Role]
    FOREIGN KEY ([RoleId]) REFERENCES [dbo].[RoleDefinition] ([RoleId]);
GO
ALTER TABLE [dbo].[RolePermission] ADD CONSTRAINT [FK_RolePermission_Permission]
    FOREIGN KEY ([PermissionId]) REFERENCES [dbo].[Permission] ([PermissionId]);
GO

-- Table: SD_Asset_List
CREATE TABLE [dbo].[SD_Asset_List] (
    [SLNO] bigint NOT NULL,
    [AssetID] nvarchar(100) NULL,
    [Location] nvarchar(100) NULL,
    [Facility] nvarchar(100) NULL,
    CONSTRAINT [PK_SD_Asset_List] PRIMARY KEY CLUSTERED ([SLNO])
);
GO

-- Table: SD_Asset_Technician
CREATE TABLE [dbo].[SD_Asset_Technician] (
    [TechnicianID] bigint NOT NULL,
    [OrderBy] bigint NULL,
    CONSTRAINT [PK_SD_Asset_Technician] PRIMARY KEY CLUSTERED ([TechnicianID])
);
GO

-- Table: SD_AssetList_CheckList
CREATE TABLE [dbo].[SD_AssetList_CheckList] (
    [SLNO] bigint IDENTITY(1,1) NOT NULL,
    [WOID] bigint NULL,
    [AssetID] nvarchar(100) NULL,
    [WindowsUpdate] bit NULL,
    [McafeeUpdate] bit NULL,
    [SystemMaintenace] bit NULL,
    [CableOrNetworkTest] bit NULL,
    [Remarks] nvarchar(MAX) NULL,
    CONSTRAINT [PK_SD_AssetList_CheckList] PRIMARY KEY CLUSTERED ([SLNO])
);
GO

-- Table: SD_blocked_Emails_to_create_WO
CREATE TABLE [dbo].[SD_blocked_Emails_to_create_WO] (
    [SLNO] bigint IDENTITY(1,1) NOT NULL,
    [Blocked_email] varchar(200) NULL
);
GO

-- Table: SD_controlfile
CREATE TABLE [dbo].[SD_controlfile] (
    [Email_id] varchar(100) NULL,
    [password] varchar(200) NULL,
    [Host] varchar(200) NULL,
    [port] int NULL,
    [Error_alert] varchar(500) NULL,
    [App_internal_path] varchar(200) NULL,
    [App_external_path] varchar(200) NULL,
    [Support_email_id] varchar(100) NULL,
    [Support_email_Domain] varchar(100) NULL,
    [Support_email_password] varchar(200) NULL,
    [EWS_URL] varchar(500) NULL,
    [Default_SLA] varchar(10) NULL,
    [newrequest_alertemail] varchar(500) NULL,
    [resolved_alertemail] varchar(200) NULL,
    [AppID] varchar(500) NULL,
    [ClientID] varchar(500) NULL,
    [TenantID] varchar(500) NULL
);
GO

-- Table: SD_controlfile_bkp
CREATE TABLE [dbo].[SD_controlfile_bkp] (
    [Email_id] varchar(100) NULL,
    [password] varchar(200) NULL,
    [Host] varchar(200) NULL,
    [port] int NULL,
    [Error_alert] varchar(500) NULL,
    [App_internal_path] varchar(200) NULL,
    [App_external_path] varchar(200) NULL,
    [Support_email_id] varchar(100) NULL,
    [Support_email_Domain] varchar(100) NULL,
    [Support_email_password] varchar(200) NULL,
    [EWS_URL] varchar(500) NULL,
    [Default_SLA] varchar(10) NULL,
    [newrequest_alertemail] varchar(500) NULL,
    [resolved_alertemail] varchar(200) NULL,
    [AppID] varchar(500) NULL,
    [ClientID] varchar(500) NULL,
    [TenantID] varchar(500) NULL
);
GO

-- Table: SD_Dashboard_Access_Matrix
CREATE TABLE [dbo].[SD_Dashboard_Access_Matrix] (
    [Emp_ID] varchar(50) NULL,
    [AD_User] varchar(100) NULL,
    [BU_Name] varchar(100) NULL,
    [Dept_Name] varchar(100) NULL
);
GO

-- Table: SD_email_errorlog
CREATE TABLE [dbo].[SD_email_errorlog] (
    [SLNO] bigint IDENTITY(1,1) NOT NULL,
    [email_rowid] bigint NULL,
    [error_time] datetime NULL,
    [error_msg] varchar(MAX) NULL
);
GO

-- Table: SD_email_message
CREATE TABLE [dbo].[SD_email_message] (
    [row_id] numeric(18,0) IDENTITY(1,1) NOT NULL,
    [msg_to] varchar(1000) NULL,
    [msg_subject] nvarchar(500) NULL,
    [msgbody] nvarchar(MAX) NULL,
    [is_send] bit NOT NULL DEFAULT ((0)),
    [msg_group] tinyint NULL,
    [meeting_location] varchar(50) NULL,
    [meeting_from] datetime NULL,
    [meeting_to] datetime NULL,
    [scheduled_to] datetime NULL DEFAULT (getdate()),
    [send_on] datetime NULL,
    [created_on] date NULL DEFAULT (getdate()),
    [msg_Attachment] varchar(5000) NULL,
    [Image_path] varchar(500) NULL,
    [Approval_SLNO] bigint NULL,
    [Process_flag] varchar(1) NULL,
    [msg_cc] varchar(1000) NULL,
    [msg_type] varchar(20) NULL,
    [Attachment_filename] varchar(5000) NULL,
    CONSTRAINT [PK_SD_email_message] PRIMARY KEY CLUSTERED ([row_id])
);
GO

CREATE INDEX [indx_email_snd_flg_to_cc] ON [dbo].[SD_email_message] (msg_to, msg_cc, is_send, Process_flag);
GO

-- Table: SD_email_message_archive
CREATE TABLE [dbo].[SD_email_message_archive] (
    [row_id] numeric(18,0) IDENTITY(1,1) NOT NULL,
    [msg_to] varchar(1000) NULL,
    [msg_subject] nvarchar(500) NULL,
    [msgbody] nvarchar(MAX) NULL,
    [is_send] bit NOT NULL,
    [msg_group] tinyint NULL,
    [meeting_location] varchar(50) NULL,
    [meeting_from] datetime NULL,
    [meeting_to] datetime NULL,
    [scheduled_to] datetime NULL,
    [send_on] datetime NULL,
    [created_on] date NULL,
    [msg_Attachment] nvarchar(1000) NULL,
    [Image_path] varchar(500) NULL,
    [Approval_SLNO] bigint NULL,
    [Process_flag] varchar(1) NULL,
    [msg_cc] varchar(1000) NULL,
    [msg_type] varchar(20) NULL
);
GO

-- Table: SD_main_menu
CREATE TABLE [dbo].[SD_main_menu] (
    [menu_id] int IDENTITY(1,1) NOT NULL,
    [menu_title] varchar(150) NULL,
    [script_name] varchar(150) NULL,
    [previous_id] int NULL,
    [is_active] char(1) NULL,
    [sort_order] int NULL,
    [menu_icon] varchar(20) NULL,
    [IsFreemenu] bit NOT NULL DEFAULT ((0)),
    CONSTRAINT [PK_SD_main_menu] PRIMARY KEY CLUSTERED ([menu_id])
);
GO

-- Table: SD_Meeting_rooms
CREATE TABLE [dbo].[SD_Meeting_rooms] (
    [SLNO] bigint IDENTITY(1,1) NOT NULL,
    [MeetingRoom] varchar(100) NULL,
    [Facility] varchar(100) NULL,
    CONSTRAINT [PK_SD_Meeting_rooms] PRIMARY KEY CLUSTERED ([SLNO])
);
GO

-- Table: SD_Meetingroom_checklist
CREATE TABLE [dbo].[SD_Meetingroom_checklist] (
    [SLNO] bigint IDENTITY(1,1) NOT NULL,
    [WOID] bigint NULL,
    [RoomID] bigint NULL,
    [MiniD_to_VGA] bit NULL,
    [VGA_to_HDMI] bit NULL,
    [Dis_to_VGA] bit NULL,
    [HDMI_to_Dport] bit NULL,
    [MiniD_to_HDMI] bit NULL,
    [Audio_cable] bit NULL,
    [create_by] varchar(100) NULL,
    [Created_on] datetime NULL,
    [Modify_by] varchar(100) NULL,
    [Modify_on] datetime NULL,
    CONSTRAINT [PK_SD_Meetingroom_checklist] PRIMARY KEY CLUSTERED ([SLNO])
);
GO

-- Table: SD_users_menu_access
CREATE TABLE [dbo].[SD_users_menu_access] (
    [u_id] varchar(60) NOT NULL,
    [menu_id] int NOT NULL,
    CONSTRAINT [PK_SD_users_menu_access] PRIMARY KEY CLUSTERED ([u_id], [menu_id])
);
GO

-- Table: SDeskAttachment
CREATE TABLE [dbo].[SDeskAttachment] (
    [ATTACHMENTID] bigint IDENTITY(1,1) NOT NULL,
    [ATTACHMENTNAME] nvarchar(MAX) NOT NULL,
    [ATTACHMENTPATH] nvarchar(MAX) NOT NULL,
    [ATTACHMENTSIZE] bigint NOT NULL,
    [DESCRIPTION] nvarchar(250) NULL,
    [ISDELETED] bit NOT NULL DEFAULT ('0'),
    [Email_id] bigint NULL,
    [isInline] bit NULL,
    CONSTRAINT [PK_SDeskAttachment] PRIMARY KEY CLUSTERED ([ATTACHMENTID])
);
GO

CREATE INDEX [indx_SDAttch_emailid] ON [dbo].[SDeskAttachment] (ATTACHMENTNAME, ATTACHMENTPATH, ATTACHMENTSIZE, isInline, Email_id);
GO

-- Table: Service_TemplateList
CREATE TABLE [dbo].[Service_TemplateList] (
    [TEMPLATEID] bigint NOT NULL,
    [TEMPLATENAME] nvarchar(250) NOT NULL,
    [PARENT_SERVICE] bigint NULL,
    [SLAID] bigint NULL,
    [ISDELETED] bit NOT NULL
);
GO

-- Table: ServiceCatalog
CREATE TABLE [dbo].[ServiceCatalog] (
    [SERVICEID] bigint NOT NULL,
    [ServiceName] nvarchar(100) NOT NULL,
    [ISDELETED] bit NULL,
    [CIID] bigint NULL
);
GO

-- Table: ServiceCategoryDefinition
CREATE TABLE [dbo].[ServiceCategoryDefinition] (
    [ServiceCategoryID] bigint IDENTITY(1,1) NOT NULL,
    [ServiceCategory_name] varchar(100) NULL,
    [ORDER_BY] int NULL,
    [ISDELETED] bit NULL,
    CONSTRAINT [PK_ServiceCategoryDefinition] PRIMARY KEY CLUSTERED ([ServiceCategoryID])
);
GO

-- Table: SiteDefinition
CREATE TABLE [dbo].[SiteDefinition] (
    [SITEID] bigint IDENTITY(1,1) NOT NULL,
    [SITENAME] varchar(200) NULL,
    [ORDER_BY] int NULL,
    [ISDELETED] bit NULL,
    CONSTRAINT [PK_SiteDefinition] PRIMARY KEY CLUSTERED ([SITEID])
);
GO

-- Table: SLA_EscalationLevels
CREATE TABLE [dbo].[SLA_EscalationLevels] (
    [SLNO] bigint IDENTITY(1,1) NOT NULL,
    [SLA_Level] int NULL,
    [Minitues_before] int NULL,
    CONSTRAINT [PK_SLA_EscalationLevels] PRIMARY KEY CLUSTERED ([SLNO])
);
GO

-- Table: SLA_EscalationMatrix
CREATE TABLE [dbo].[SLA_EscalationMatrix] (
    [SLNO] bigint IDENTITY(1,1) NOT NULL,
    [Technician_id] bigint NULL,
    [SLA_Level] int NULL,
    [Escalate_to] bigint NULL,
    CONSTRAINT [PK_SLA_EscalationMatrix] PRIMARY KEY CLUSTERED ([SLNO])
);
GO

-- Table: SLA_workorder_notification_history
CREATE TABLE [dbo].[SLA_workorder_notification_history] (
    [SLNO] bigint IDENTITY(1,1) NOT NULL,
    [WORKORDERID] bigint NULL,
    [LEVELID] bigint NULL,
    CONSTRAINT [PK_SLA_workorder_notification_history] PRIMARY KEY CLUSTERED ([SLNO])
);
GO

-- Table: SLADefinition
CREATE TABLE [dbo].[SLADefinition] (
    [SLAID] bigint NOT NULL,
    [SLANAME] nvarchar(100) NOT NULL,
    [DUEBYDAYS] bigint NOT NULL,
    [DUEBYHOURS] bigint NOT NULL,
    [ISDELETED] bit NULL DEFAULT ((0)),
    [PRIORITYID] bigint NULL,
    [GroupID] bigint NULL,
    [CatalogID] bigint NULL,
    [TemplateID] bigint NULL,
    [CREATEDTIME] datetime NULL,
    [SUBCATEGORYID] bigint NULL,
    [MODIFIEDTIME] datetime NULL,
    [IsActive] bit NOT NULL DEFAULT ((1))
);
GO

-- Table: StatusDefinition
CREATE TABLE [dbo].[StatusDefinition] (
    [STATUSID] bigint NOT NULL,
    [STATUSNAME] nvarchar(100) NOT NULL,
    [ISPENDING] bit NOT NULL DEFAULT ('1'),
    [STATUSSTOPCLOCK] bit NOT NULL DEFAULT ('0'),
    [STATUSDESCRIPTION] nvarchar(250) NULL,
    [ISDELETED] bit NULL DEFAULT ('0'),
    [STATUSCOLOR] nvarchar(100) NULL,
    CONSTRAINT [PK_StatusDefinition] PRIMARY KEY CLUSTERED ([STATUSID])
);
GO

ALTER TABLE [dbo].[StatusDefinition] ADD CONSTRAINT [StatusDefinition_UK1] UNIQUE ([STATUSNAME]);
GO

-- Table: StatusMaster
CREATE TABLE [dbo].[StatusMaster] (
    [ID] bigint IDENTITY(1,1) NOT NULL,
    [AssetStatus] nvarchar(100) NULL,
    CONSTRAINT [PK_StatusMaster] PRIMARY KEY CLUSTERED ([ID])
);
GO

-- Table: StatusReasonDefinition
CREATE TABLE [dbo].[StatusReasonDefinition] (
    [Id] bigint IDENTITY(1,1) NOT NULL,
    [StatusId] bigint NOT NULL,
    [ReasonText] nvarchar(500) NOT NULL,
    [DisplayOrder] int NOT NULL DEFAULT ((0)),
    [IsActive] bit NOT NULL DEFAULT ((1)),
    [CreatedDate] datetime NOT NULL DEFAULT (getdate()),
    CONSTRAINT [PK_StatusReasonDefinition] PRIMARY KEY CLUSTERED ([Id])
);
GO

-- Table: SubCategoryDefinition
CREATE TABLE [dbo].[SubCategoryDefinition] (
    [SUBCATEGORYID] bigint NOT NULL,
    [CATEGORYID] bigint NOT NULL,
    [NAME] nvarchar(100) NOT NULL,
    [DESCRIPTION] nvarchar(250) NULL,
    [ISDELETED] bit NULL DEFAULT ('0'),
    CONSTRAINT [PK_SubCategoryDefinition] PRIMARY KEY CLUSTERED ([SUBCATEGORYID])
);
GO

ALTER TABLE [dbo].[SubCategoryDefinition] ADD CONSTRAINT [SCD_PK1]
    FOREIGN KEY ([CATEGORYID]) REFERENCES [dbo].[CategoryDefinition] ([CATEGORYID]);
GO

ALTER TABLE [dbo].[SubCategoryDefinition] ADD CONSTRAINT [SubCategoryDefinition_UK] UNIQUE ([CATEGORYID], [NAME]);
GO

-- Table: SupplierMaster
CREATE TABLE [dbo].[SupplierMaster] (
    [ID] bigint IDENTITY(1,1) NOT NULL,
    [SupplierName] nvarchar(100) NULL,
    CONSTRAINT [PK_SupplierMaster] PRIMARY KEY CLUSTERED ([ID])
);
GO

-- Table: Support_Feedback
CREATE TABLE [dbo].[Support_Feedback] (
    [workorderid] bigint NULL,
    [rating] int NULL,
    [updated_on] datetime NULL,
    [updated_by] varchar(80) NULL,
    [user_comments] varchar(3000) NULL
);
GO

-- Table: TaskDetails
CREATE TABLE [dbo].[TaskDetails] (
    [TASKID] bigint IDENTITY(1,1) NOT NULL,
    [WOID] bigint NOT NULL,
    [Created_on] datetime NULL,
    [Created_by] varchar(100) NULL,
    [Task_templateID] bigint NULL,
    [Task_title] varchar(500) NULL,
    [Task_Statusid] bigint NULL,
    [Task_description] varchar(MAX) NULL,
    [GroupID] bigint NULL,
    [OwnerID] bigint NULL,
    [PriorityID] bigint NULL,
    [TaskTypeID] bigint NULL,
    [Comments] varchar(MAX) NULL,
    [Modify_by] varchar(100) NULL,
    [Modify_on] datetime NULL,
    [Timetaken_resolve_hours] int NULL,
    [Timetaken_resolve_minutes] int NULL,
    [Resolved_time] datetime NULL,
    [Resolved_by] varchar(100) NULL,
    CONSTRAINT [PK_TaskDetails] PRIMARY KEY CLUSTERED ([TASKID])
);
GO

-- Table: TaskTemplateDetails
CREATE TABLE [dbo].[TaskTemplateDetails] (
    [TEMPLATEID] bigint IDENTITY(1,1) NOT NULL,
    [TITLE] varchar(200) NULL,
    [DESCRIPTION] varchar(MAX) NULL,
    [COMMENTS] varchar(MAX) NULL,
    [GROUPID] bigint NULL,
    [STATUSID] bigint NULL,
    [Created_by] varchar(100) NULL,
    [Created_on] datetime NULL,
    CONSTRAINT [PK_TaskTemplateDetails] PRIMARY KEY CLUSTERED ([TEMPLATEID])
);
GO

ALTER TABLE [dbo].[TaskTemplateDetails] ADD CONSTRAINT [TaskTemplateDetails_UK1] UNIQUE ([TITLE]);
GO

-- Table: TaskTypeDefinition
CREATE TABLE [dbo].[TaskTypeDefinition] (
    [TASKTYPEID] bigint IDENTITY(1,1) NOT NULL,
    [TASKTYPENAME] nvarchar(50) NOT NULL,
    [TASKTYPECOLOR] nvarchar(25) NULL,
    [DESCRIPTION] nvarchar(250) NULL,
    [ISDELETED] bit NULL DEFAULT ('0'),
    CONSTRAINT [PK_TaskTypeDefinition] PRIMARY KEY CLUSTERED ([TASKTYPEID])
);
GO

ALTER TABLE [dbo].[TaskTypeDefinition] ADD CONSTRAINT [TaskTypeDefinition_UK1] UNIQUE ([TASKTYPENAME]);
GO

-- Table: tbl_ea_employees_migrated_as
CREATE TABLE [dbo].[tbl_ea_employees_migrated_as] (
    [slno] bigint IDENTITY(1,1) NOT NULL,
    [as_Ad_user] varchar(50) NULL,
    [ea_empid] varchar(50) NULL
);
GO

-- Table: tbl_employee_contact_detail (local substitute for dbo.tbl_employee_contact_detail)
CREATE TABLE [dbo].[tbl_employee_contact_detail] (
    [Emp_id] bigint NOT NULL,
    [mobile_number] nvarchar(50) NULL,
    [telephone_number] nvarchar(50) NULL,
    CONSTRAINT [PK_tbl_employee_contact_detail] PRIMARY KEY CLUSTERED ([Emp_id])
);
GO

-- Table: tbl_token_redirect (local substitute for intranet_live..tbl_token_redirect)
CREATE TABLE [dbo].[tbl_token_redirect] (
    [slno] bigint IDENTITY(1,1) NOT NULL,
    [tokenid] nvarchar(500) NULL,
    [userid] nvarchar(100) NULL,
    [userempid] nvarchar(20) NULL,
    [username] nvarchar(200) NULL,
    [redirecturl] nvarchar(500) NULL,
    [isexpired] bit NULL DEFAULT 0,
    [create_time] datetime NULL,
    CONSTRAINT [PK_tbl_token_redirect] PRIMARY KEY CLUSTERED ([slno])
);
GO

-- Table: Team_Master
CREATE TABLE [dbo].[Team_Master] (
    [EmpID] varchar(50) NULL,
    [Technician_Name] varchar(200) NULL,
    [Team_Lead] varchar(200) NULL,
    [Team_lead_empid] varchar(10) NULL
);
GO

-- Table: Technician_group_mapping
CREATE TABLE [dbo].[Technician_group_mapping] (
    [TECHNICIANID] bigint NOT NULL,
    [TECHNICIANGROUPID] bigint NOT NULL,
    CONSTRAINT [PK_Technician_group_mapping] PRIMARY KEY CLUSTERED ([TECHNICIANID], [TECHNICIANGROUPID])
);
GO

-- Table: TechnicianGroupDefinition
CREATE TABLE [dbo].[TechnicianGroupDefinition] (
    [TECHNICIANGROUPID] bigint IDENTITY(1,1) NOT NULL,
    [TECHNICIANGROUPNAME] varchar(200) NULL,
    [ORDER_BY] int NULL,
    [ISDELETED] bit NULL,
    CONSTRAINT [PK_TechnicianGroupDefinition] PRIMARY KEY CLUSTERED ([TECHNICIANGROUPID])
);
GO

-- Table: Technicians
CREATE TABLE [dbo].[Technicians] (
    [TECHNICIANID] bigint IDENTITY(1,1) NOT NULL,
    [TECHNICIAN_EMPID] varchar(10) NULL,
    [ORDER_BY] int NULL,
    [ISDELETED] bit NULL,
    [user_type] varchar(50) NULL,
    [Add_user] varchar(100) NULL,
    [Emp_EmailID] varchar(200) NULL,
    [TECHNICIAN_NAME] varchar(300) NULL,
    [TECHNICIANGROUPID] bigint NULL,
    CONSTRAINT [PK_Technicians] PRIMARY KEY CLUSTERED ([TECHNICIANID])
);
GO

-- Table: temp_pmtask
CREATE TABLE [dbo].[temp_pmtask] (
    [_period] varchar(50) NULL,
    [_req] varchar(50) NULL,
    [_technician] varchar(500) NULL,
    [_subject] varchar(1000) NULL,
    [_desc] varchar(MAX) NULL,
    [TechnicianID] varchar(10) NULL,
    [schedule] varchar(50) NULL,
    [time] varchar(10) NULL,
    [day_name] varchar(10) NULL
);
GO

-- Table: temp_upld_asset
CREATE TABLE [dbo].[temp_upld_asset] (
    [AssetName] varchar(200) NULL,
    [AssetType] varchar(200) NULL,
    [ProductName] varchar(500) NULL,
    [SerialNo] varchar(500) NULL,
    [ad_user] varchar(500) NULL,
    [Location] varchar(500) NULL,
    [AssetStatus] varchar(500) NULL,
    [MRNo] varchar(500) NULL,
    [PONo] varchar(500) NULL,
    [Purchase_Date] varchar(500) NULL
);
GO

-- Table: TenderType
CREATE TABLE [dbo].[TenderType] (
    [TenderTypeID] bigint IDENTITY(1,1) NOT NULL,
    [TenderType] varchar(50) NULL,
    CONSTRAINT [PK_TenderType] PRIMARY KEY CLUSTERED ([TenderTypeID])
);
GO

-- Table: tmp_PODetail
CREATE TABLE [dbo].[tmp_PODetail] (
    [AssetID] varchar(50) NULL,
    [PODate] date NULL
);
GO

-- Table: tmp_SW_Contract_Detail
CREATE TABLE [dbo].[tmp_SW_Contract_Detail] (
    [Contract_Name] varchar(200) NULL,
    [Vendor_Name] varchar(200) NULL,
    [C_Priority] varchar(50) NULL,
    [Tender_Type] varchar(100) NULL,
    [C_Asset_Name] varchar(200) NULL,
    [IT_Contact_Person] varchar(100) NULL,
    [Valid_From] date NULL,
    [Expiry_Date] date NULL,
    [Contract_Status] varchar(100) NULL,
    [Remarks] varchar(500) NULL
);
GO

-- Table: tmp_users
CREATE TABLE [dbo].[tmp_users] (
    [UserId] int IDENTITY(1,1) NOT NULL,
    [Username] nvarchar(100) NOT NULL,
    [PasswordHash] nvarchar(500) NOT NULL,
    [Email] nvarchar(200) NULL,
    [FullName] nvarchar(200) NULL,
    [Role] nvarchar(50) NULL,
    [IsActive] bit NULL,
    [CreatedDate] datetime NULL,
    [RoleId] int NULL
);
GO

-- Table: tmp_wo_sep22
CREATE TABLE [dbo].[tmp_wo_sep22] (
    [WORKORDERID] bigint IDENTITY(1,1) NOT NULL,
    [REQUESTERID] bigint NULL,
    [CREATEDBYID] varchar(20) NULL,
    [CREATEDTIME] datetime NOT NULL,
    [RESPONDEDTIME] datetime NULL,
    [DUEBYTIME] datetime NULL,
    [COMPLETEDTIME] datetime NULL,
    [TIMESPENTONREQ] bigint NULL,
    [TITLE] nvarchar(250) NULL,
    [DESCRIPTION] nvarchar(MAX) NULL,
    [AUTOCLOSETIME] datetime NULL,
    [ISPARENT] bit NULL,
    [FR_DUETIME] datetime NULL,
    [RESOLVEDTIME] datetime NULL,
    [REQUESTTYPEID] bigint NULL,
    [IMPACTID] bigint NULL,
    [URGENCYID] bigint NULL,
    [PRIORITYID] bigint NULL,
    [STATUSID] bigint NULL,
    [MODEID] bigint NULL,
    [ISSUECATEGORYID] bigint NULL,
    [SLAID] bigint NULL,
    [SITEID] bigint NULL,
    [CATEGORYID] bigint NULL,
    [SUBCATEGORYID] bigint NULL,
    [ITEMID] bigint NULL,
    [TECHNICIANGROUPID] bigint NULL,
    [TECHNICIANID] bigint NULL,
    [ServiceCategoryID] bigint NULL,
    [UsersupportlocationID] bigint NULL,
    [ProjectID] bigint NULL,
    [Contact_number] varchar(20) NULL,
    [Resolution] nvarchar(MAX) NULL,
    [Reason_for_update] nvarchar(250) NULL,
    [Attachment] nvarchar(250) NULL,
    [Email_requestid] bigint NULL,
    [Worklog_hourstaken] int NULL,
    [Worklog_Minutestaken] int NULL,
    [TemplateID] bigint NULL,
    [Modify_by] varchar(50) NULL,
    [Modify_on] datetime NULL,
    [is_unread] bit NULL,
    [is_ack_sent] bit NULL,
    [WO_Close_mode] varchar(10) NULL,
    [IsScalated] bit NULL,
    [On_Hold_Reason] nvarchar(MAX) NULL,
    [is_duedate_updated] bit NULL,
    [isroom_check_task] bit NULL,
    [IsYardCheckList] bit NULL,
    [User_survey_rating] varchar(30) NULL,
    [User_survey_comments] varchar(500) NULL,
    [Is_user_feedback_email_send] bit NULL,
    [is_waiting_clrfc] bit NULL,
    [sla_violate_alert1] bit NULL,
    [sla_violate_alert2] bit NULL
);
GO

-- Table: UrgencyDefinition
CREATE TABLE [dbo].[UrgencyDefinition] (
    [URGENCYID] bigint NOT NULL,
    [NAME] nvarchar(100) NOT NULL,
    [DESCRIPTION] nvarchar(MAX) NULL,
    [ISDELETED] bit NULL DEFAULT ('0'),
    CONSTRAINT [PK_UrgencyDefinition] PRIMARY KEY CLUSTERED ([URGENCYID])
);
GO

ALTER TABLE [dbo].[UrgencyDefinition] ADD CONSTRAINT [UrgencyDefinition_UK1] UNIQUE ([NAME]);
GO

-- Table: Users
CREATE TABLE [dbo].[Users] (
    [UserId] int IDENTITY(1,1) NOT NULL,
    [Username] nvarchar(100) NOT NULL,
    [PasswordHash] nvarchar(500) NOT NULL,
    [Email] nvarchar(200) NULL,
    [FullName] nvarchar(200) NULL,
    [Role] nvarchar(50) NULL DEFAULT ('User'),
    [IsActive] bit NULL DEFAULT ((1)),
    [CreatedDate] datetime NULL DEFAULT (getdate()),
    [RoleId] int NULL,
    CONSTRAINT [PK_Users] PRIMARY KEY CLUSTERED ([UserId])
);
GO

ALTER TABLE [dbo].[Users] ADD CONSTRAINT [UQ__Users__536C85E44E2AA990] UNIQUE ([Username]);
GO

-- Table: Usersupport_location_Definition
CREATE TABLE [dbo].[Usersupport_location_Definition] (
    [UsersupportlocationID] bigint IDENTITY(1,1) NOT NULL,
    [Usersupport_location_name] varchar(100) NULL,
    [ORDER_BY] int NULL,
    [ISDELETED] bit NULL,
    CONSTRAINT [PK_Usersupport_location_Definition] PRIMARY KEY CLUSTERED ([UsersupportlocationID])
);
GO

-- Table: VendorMaster
CREATE TABLE [dbo].[VendorMaster] (
    [VendorID] bigint IDENTITY(1,1) NOT NULL,
    [VendorName] varchar(50) NULL,
    CONSTRAINT [PK_VendorMaster] PRIMARY KEY CLUSTERED ([VendorID])
);
GO

-- Table: WO_approvals
CREATE TABLE [dbo].[WO_approvals] (
    [SLNO] bigint IDENTITY(1,1) NOT NULL,
    [WOID] bigint NULL,
    [Approver_email] nvarchar(500) NULL,
    [Approval_stage] int NULL,
    [Approval_status] varchar(1) NULL,
    [Approve_date] datetime NULL,
    [Is_email_sent] bit NULL,
    [Reminder_count] int NULL,
    [Alert_date] datetime NULL,
    [Approver_remarks] varchar(500) NULL,
    [Alert_sent_by] varchar(100) NULL,
    [Last_reminder_date] datetime NULL,
    [ApproverID] bigint NULL,
    [ApproverName] nvarchar(500) NULL,
    [EmailBody] nvarchar(MAX) NULL,
    [CreatedBy] varchar(100) NULL,
    [CreatedOn] datetime NULL,
    [IsActive] bit NULL DEFAULT ((1)),
    [Status] nvarchar(50) NULL,
    [ApproverComments] varchar(500) NULL,
    CONSTRAINT [PK_WO_approvals] PRIMARY KEY CLUSTERED ([SLNO])
);
GO

-- Table: WO_Attachments
CREATE TABLE [dbo].[WO_Attachments] (
    [Id] bigint IDENTITY(1,1) NOT NULL,
    [WOID] varchar(20) NULL,
    [Attachment_Path] nvarchar(100) NULL,
    [Original_Name] nvarchar(250) NULL,
    [Created_By] varchar(20) NULL,
    CONSTRAINT [PK_WO_Attachments] PRIMARY KEY CLUSTERED ([Id])
);
GO

-- Table: WO_Conversation
CREATE TABLE [dbo].[WO_Conversation] (
    [Id] bigint IDENTITY(1,1) NOT NULL,
    [WOID] bigint NULL,
    [Conv_To] varchar(1000) NULL,
    [Conv_CC] varchar(1000) NULL,
    [Conv_Title] varchar(1000) NULL,
    [Description] nvarchar(MAX) NULL,
    [Created_By] varchar(50) NULL,
    [Created_On] datetime NULL,
    [recieved_emailid] bigint NULL,
    CONSTRAINT [PK_WO_Conversation] PRIMARY KEY CLUSTERED ([Id])
);
GO

CREATE INDEX [indx_WO_Conv_receivemail] ON [dbo].[WO_Conversation] (recieved_emailid);
GO
CREATE INDEX [indx_WO_Conversation_Created_By1] ON [dbo].[WO_Conversation] (Created_By);
GO
CREATE INDEX [indx_WO_Conversation_woid1] ON [dbo].[WO_Conversation] (WOID);
GO

-- Table: WO_conversation_924
CREATE TABLE [dbo].[WO_conversation_924] (
    [Id] bigint IDENTITY(1,1) NOT NULL,
    [WOID] bigint NULL,
    [Conv_To] varchar(1000) NULL,
    [Conv_CC] varchar(1000) NULL,
    [Conv_Title] varchar(1000) NULL,
    [Description] nvarchar(MAX) NULL,
    [Created_By] varchar(50) NULL,
    [Created_On] datetime NULL,
    [recieved_emailid] bigint NULL
);
GO

-- Table: WO_Conversation_Attachment
CREATE TABLE [dbo].[WO_Conversation_Attachment] (
    [Id] int IDENTITY(1,1) NOT NULL,
    [WoId] int NULL,
    [Conversation_Id] int NULL,
    [Attachment_Path] nvarchar(250) NULL,
    [Original_Path] nvarchar(250) NULL,
    CONSTRAINT [PK_WO_Conversation_Attachment] PRIMARY KEY CLUSTERED ([Id])
);
GO

-- Table: WO_Conversation_Backup_4697
CREATE TABLE [dbo].[WO_Conversation_Backup_4697] (
    [Id] bigint IDENTITY(1,1) NOT NULL,
    [WOID] bigint NULL,
    [Conv_To] varchar(1000) NULL,
    [Conv_CC] varchar(1000) NULL,
    [Conv_Title] varchar(1000) NULL,
    [Description] nvarchar(MAX) NULL,
    [Created_By] varchar(50) NULL,
    [Created_On] datetime NULL,
    [recieved_emailid] bigint NULL
);
GO

-- Table: WO_onhold_history
CREATE TABLE [dbo].[WO_onhold_history] (
    [SLNO] bigint IDENTITY(1,1) NOT NULL,
    [WOID] bigint NULL,
    [Hold_start_time] datetime NULL,
    [Hold_end_time] datetime NULL,
    [Onhold_by] varchar(100) NULL,
    [On_Hold_Reason] nvarchar(MAX) NULL,
    CONSTRAINT [PK_WO_onhold_history] PRIMARY KEY CLUSTERED ([SLNO])
);
GO

CREATE INDEX [indx_WO_onhold_history1] ON [dbo].[WO_onhold_history] (WOID);
GO

-- Table: Wo_reopen_history
CREATE TABLE [dbo].[Wo_reopen_history] (
    [SLNO] bigint IDENTITY(1,1) NOT NULL,
    [WOID] bigint NULL,
    [REQUESTERID] bigint NULL,
    [Email_from] varchar(200) NULL,
    [EmailSLNO] bigint NULL,
    [reopened_on] datetime NULL
);
GO

-- Table: WO_update_history
CREATE TABLE [dbo].[WO_update_history] (
    [SLNO] bigint IDENTITY(1,1) NOT NULL,
    [WOID] bigint NULL,
    [Field_name] varchar(300) NULL,
    [Field_desc] varchar(300) NULL,
    [Old_value] varchar(300) NULL,
    [New_nValue] varchar(300) NULL,
    [Updated_by] varchar(300) NULL,
    [Updated_on] datetime NULL,
    CONSTRAINT [PK_WO_update_history] PRIMARY KEY CLUSTERED ([SLNO])
);
GO

CREATE INDEX [indx_WOHist_WOID] ON [dbo].[WO_update_history] (WOID);
GO

-- Table: WorkingHours
CREATE TABLE [dbo].[WorkingHours] (
    [Id] int IDENTITY(1,1) NOT NULL,
    [StartTime] time NOT NULL DEFAULT ('09:00:00'),
    [EndTime] time NOT NULL DEFAULT ('18:00:00'),
    [MondayWorking] bit NULL DEFAULT ((1)),
    [TuesdayWorking] bit NULL DEFAULT ((1)),
    [WednesdayWorking] bit NULL DEFAULT ((1)),
    [ThursdayWorking] bit NULL DEFAULT ((1)),
    [FridayWorking] bit NULL DEFAULT ((1)),
    [SaturdayWorking] bit NULL DEFAULT ((0)),
    [SundayWorking] bit NULL DEFAULT ((0)),
    CONSTRAINT [PK_WorkingHours] PRIMARY KEY CLUSTERED ([Id])
);
GO

-- Table: WorkOrder
CREATE TABLE [dbo].[WorkOrder] (
    [WORKORDERID] bigint IDENTITY(1,1) NOT NULL,
    [REQUESTERID] bigint NULL,
    [CREATEDBYID] varchar(20) NULL,
    [CREATEDTIME] datetime NOT NULL,
    [RESPONDEDTIME] datetime NULL,
    [DUEBYTIME] datetime NULL,
    [COMPLETEDTIME] datetime NULL,
    [TIMESPENTONREQ] bigint NULL,
    [TITLE] varchar(1000) NULL,
    [DESCRIPTION] nvarchar(MAX) NULL,
    [AUTOCLOSETIME] datetime NULL,
    [ISPARENT] bit NULL,
    [FR_DUETIME] datetime NULL,
    [RESOLVEDTIME] datetime NULL,
    [REQUESTTYPEID] bigint NULL,
    [IMPACTID] bigint NULL,
    [URGENCYID] bigint NULL,
    [PRIORITYID] bigint NULL,
    [STATUSID] bigint NULL,
    [MODEID] bigint NULL,
    [ISSUECATEGORYID] bigint NULL,
    [SLAID] bigint NULL,
    [SITEID] bigint NULL,
    [CATEGORYID] bigint NULL,
    [SUBCATEGORYID] bigint NULL,
    [ITEMID] bigint NULL,
    [TECHNICIANGROUPID] bigint NULL,
    [TECHNICIANID] bigint NULL,
    [ServiceCategoryID] bigint NULL,
    [UsersupportlocationID] bigint NULL,
    [ProjectID] bigint NULL,
    [Contact_number] varchar(20) NULL,
    [Resolution] nvarchar(MAX) NULL,
    [Reason_for_update] nvarchar(250) NULL,
    [Attachment] nvarchar(250) NULL,
    [Email_requestid] bigint NULL,
    [Worklog_hourstaken] int NULL,
    [Worklog_Minutestaken] int NULL,
    [TemplateID] bigint NULL,
    [Modify_by] varchar(50) NULL,
    [Modify_on] datetime NULL,
    [is_unread] bit NULL DEFAULT ((0)),
    [is_ack_sent] bit NULL,
    [WO_Close_mode] varchar(10) NULL,
    [IsScalated] bit NULL DEFAULT ((0)),
    [On_Hold_Reason] nvarchar(MAX) NULL,
    [is_duedate_updated] bit NULL DEFAULT ((0)),
    [isroom_check_task] bit NULL,
    [IsYardCheckList] bit NULL,
    [User_survey_rating] varchar(30) NULL,
    [User_survey_comments] varchar(500) NULL,
    [Is_user_feedback_email_send] bit NULL DEFAULT ((0)),
    [is_waiting_clrfc] bit NULL,
    [sla_violate_alert1] bit NULL,
    [sla_violate_alert2] bit NULL,
    [OnHoldReason] nvarchar(MAX) NULL,
    [MODIFIEDTIME] datetime NULL,
    [MODIFIEDBY] varchar(100) NULL,
    [CancelledReason] nvarchar(MAX) NULL,
    CONSTRAINT [PK_WorkOrder] PRIMARY KEY CLUSTERED ([WORKORDERID])
);
GO

CREATE INDEX [_indx_WorkOrder_REQUESTERID_1] ON [dbo].[WorkOrder] (REQUESTERID);
GO
CREATE INDEX [_indx_WorkOrder_STATUSID_1] ON [dbo].[WorkOrder] (STATUSID);
GO
CREATE INDEX [_indx_WorkOrder_TECHNICIANID_1] ON [dbo].[WorkOrder] (TECHNICIANID);
GO
CREATE INDEX [indx_createdate_wo] ON [dbo].[WorkOrder] (CREATEDTIME);
GO
CREATE INDEX [indx_IsScalated] ON [dbo].[WorkOrder] (IsScalated, DUEBYTIME);
GO
CREATE INDEX [indx_IsScalated_status] ON [dbo].[WorkOrder] (STATUSID, DUEBYTIME);
GO
CREATE INDEX [indx_WO_DueDtd] ON [dbo].[WorkOrder] (WORKORDERID, STATUSID, DUEBYTIME);
GO
CREATE INDEX [indx_wo_email] ON [dbo].[WorkOrder] (Email_requestid);
GO
CREATE INDEX [indx_WORKORDERID1] ON [dbo].[WorkOrder] (WORKORDERID, is_duedate_updated);
GO

-- Table: WorkOrder_Backup_20260119
CREATE TABLE [dbo].[WorkOrder_Backup_20260119] (
    [WORKORDERID] bigint IDENTITY(1,1) NOT NULL,
    [REQUESTERID] bigint NULL,
    [CREATEDBYID] varchar(20) NULL,
    [CREATEDTIME] datetime NOT NULL,
    [RESPONDEDTIME] datetime NULL,
    [DUEBYTIME] datetime NULL,
    [COMPLETEDTIME] datetime NULL,
    [TIMESPENTONREQ] bigint NULL,
    [TITLE] varchar(1000) NULL,
    [DESCRIPTION] nvarchar(MAX) NULL,
    [AUTOCLOSETIME] datetime NULL,
    [ISPARENT] bit NULL,
    [FR_DUETIME] datetime NULL,
    [RESOLVEDTIME] datetime NULL,
    [REQUESTTYPEID] bigint NULL,
    [IMPACTID] bigint NULL,
    [URGENCYID] bigint NULL,
    [PRIORITYID] bigint NULL,
    [STATUSID] bigint NULL,
    [MODEID] bigint NULL,
    [ISSUECATEGORYID] bigint NULL,
    [SLAID] bigint NULL,
    [SITEID] bigint NULL,
    [CATEGORYID] bigint NULL,
    [SUBCATEGORYID] bigint NULL,
    [ITEMID] bigint NULL,
    [TECHNICIANGROUPID] bigint NULL,
    [TECHNICIANID] bigint NULL,
    [ServiceCategoryID] bigint NULL,
    [UsersupportlocationID] bigint NULL,
    [ProjectID] bigint NULL,
    [Contact_number] varchar(20) NULL,
    [Resolution] nvarchar(MAX) NULL,
    [Reason_for_update] nvarchar(250) NULL,
    [Attachment] nvarchar(250) NULL,
    [Email_requestid] bigint NULL,
    [Worklog_hourstaken] int NULL,
    [Worklog_Minutestaken] int NULL,
    [TemplateID] bigint NULL,
    [Modify_by] varchar(50) NULL,
    [Modify_on] datetime NULL,
    [is_unread] bit NULL,
    [is_ack_sent] bit NULL,
    [WO_Close_mode] varchar(10) NULL,
    [IsScalated] bit NULL,
    [On_Hold_Reason] nvarchar(MAX) NULL,
    [is_duedate_updated] bit NULL,
    [isroom_check_task] bit NULL,
    [IsYardCheckList] bit NULL,
    [User_survey_rating] varchar(30) NULL,
    [User_survey_comments] varchar(500) NULL,
    [Is_user_feedback_email_send] bit NULL,
    [is_waiting_clrfc] bit NULL,
    [sla_violate_alert1] bit NULL,
    [sla_violate_alert2] bit NULL
);
GO

-- Table: WorkOrder_Backup_20260119_2
CREATE TABLE [dbo].[WorkOrder_Backup_20260119_2] (
    [WORKORDERID] bigint IDENTITY(1,1) NOT NULL,
    [REQUESTERID] bigint NULL,
    [CREATEDBYID] varchar(20) NULL,
    [CREATEDTIME] datetime NOT NULL,
    [RESPONDEDTIME] datetime NULL,
    [DUEBYTIME] datetime NULL,
    [COMPLETEDTIME] datetime NULL,
    [TIMESPENTONREQ] bigint NULL,
    [TITLE] varchar(1000) NULL,
    [DESCRIPTION] nvarchar(MAX) NULL,
    [AUTOCLOSETIME] datetime NULL,
    [ISPARENT] bit NULL,
    [FR_DUETIME] datetime NULL,
    [RESOLVEDTIME] datetime NULL,
    [REQUESTTYPEID] bigint NULL,
    [IMPACTID] bigint NULL,
    [URGENCYID] bigint NULL,
    [PRIORITYID] bigint NULL,
    [STATUSID] bigint NULL,
    [MODEID] bigint NULL,
    [ISSUECATEGORYID] bigint NULL,
    [SLAID] bigint NULL,
    [SITEID] bigint NULL,
    [CATEGORYID] bigint NULL,
    [SUBCATEGORYID] bigint NULL,
    [ITEMID] bigint NULL,
    [TECHNICIANGROUPID] bigint NULL,
    [TECHNICIANID] bigint NULL,
    [ServiceCategoryID] bigint NULL,
    [UsersupportlocationID] bigint NULL,
    [ProjectID] bigint NULL,
    [Contact_number] varchar(20) NULL,
    [Resolution] nvarchar(MAX) NULL,
    [Reason_for_update] nvarchar(250) NULL,
    [Attachment] nvarchar(250) NULL,
    [Email_requestid] bigint NULL,
    [Worklog_hourstaken] int NULL,
    [Worklog_Minutestaken] int NULL,
    [TemplateID] bigint NULL,
    [Modify_by] varchar(50) NULL,
    [Modify_on] datetime NULL,
    [is_unread] bit NULL,
    [is_ack_sent] bit NULL,
    [WO_Close_mode] varchar(10) NULL,
    [IsScalated] bit NULL,
    [On_Hold_Reason] nvarchar(MAX) NULL,
    [is_duedate_updated] bit NULL,
    [isroom_check_task] bit NULL,
    [IsYardCheckList] bit NULL,
    [User_survey_rating] varchar(30) NULL,
    [User_survey_comments] varchar(500) NULL,
    [Is_user_feedback_email_send] bit NULL,
    [is_waiting_clrfc] bit NULL,
    [sla_violate_alert1] bit NULL,
    [sla_violate_alert2] bit NULL
);
GO

-- Table: WorkOrder_duedate_flag
CREATE TABLE [dbo].[WorkOrder_duedate_flag] (
    [App_status] varchar(50) NULL,
    [WORKORDERID] bigint IDENTITY(1,1) NOT NULL,
    [REQUESTERID] bigint NULL,
    [CREATEDBYID] varchar(20) NULL,
    [CREATEDTIME] datetime NOT NULL,
    [RESPONDEDTIME] datetime NULL,
    [DUEBYTIME] datetime NULL,
    [COMPLETEDTIME] datetime NULL,
    [TIMESPENTONREQ] bigint NULL,
    [TITLE] nvarchar(250) NULL,
    [DESCRIPTION] nvarchar(MAX) NULL,
    [AUTOCLOSETIME] datetime NULL,
    [ISPARENT] bit NULL,
    [FR_DUETIME] datetime NULL,
    [RESOLVEDTIME] datetime NULL,
    [REQUESTTYPEID] bigint NULL,
    [IMPACTID] bigint NULL,
    [URGENCYID] bigint NULL,
    [PRIORITYID] bigint NULL,
    [STATUSID] bigint NULL,
    [MODEID] bigint NULL,
    [ISSUECATEGORYID] bigint NULL,
    [SLAID] bigint NULL,
    [SITEID] bigint NULL,
    [CATEGORYID] bigint NULL,
    [SUBCATEGORYID] bigint NULL,
    [ITEMID] bigint NULL,
    [TECHNICIANGROUPID] bigint NULL,
    [TECHNICIANID] bigint NULL,
    [ServiceCategoryID] bigint NULL,
    [UsersupportlocationID] bigint NULL,
    [ProjectID] bigint NULL,
    [Contact_number] varchar(20) NULL,
    [Resolution] nvarchar(MAX) NULL,
    [Reason_for_update] nvarchar(250) NULL,
    [Attachment] nvarchar(250) NULL,
    [Email_requestid] bigint NULL,
    [Worklog_hourstaken] int NULL,
    [Worklog_Minutestaken] int NULL,
    [TemplateID] bigint NULL,
    [Modify_by] varchar(50) NULL,
    [Modify_on] datetime NULL,
    [is_unread] bit NULL,
    [is_ack_sent] bit NULL,
    [WO_Close_mode] varchar(10) NULL,
    [IsScalated] bit NULL,
    [On_Hold_Reason] nvarchar(MAX) NULL,
    [is_duedate_updated] bit NULL
);
GO

-- Table: Workorder_notes
CREATE TABLE [dbo].[Workorder_notes] (
    [SLNO] bigint IDENTITY(1,1) NOT NULL,
    [WOID] bigint NOT NULL,
    [Note_created_on] datetime NULL,
    [Note_created_by] varchar(100) NULL,
    [Note_text] varchar(500) NULL,
    [Note_visible_requester] bit NULL,
    [Note_modify_by] varchar(100) NULL,
    [Note_modify_on] datetime NULL,
    CONSTRAINT [PK_Workorder_notes] PRIMARY KEY CLUSTERED ([SLNO])
);
GO

-- Table: WorkOrder_OnHoldHistory
CREATE TABLE [dbo].[WorkOrder_OnHoldHistory] (
    [Id] bigint IDENTITY(1,1) NOT NULL,
    [WorkOrderId] bigint NOT NULL,
    [HoldStartTime] datetime NOT NULL DEFAULT (getdate()),
    [HoldEndTime] datetime NULL,
    [HoldDurationMinutes] int NULL,
    [Reason] nvarchar(MAX) NOT NULL,
    [HeldByUserId] bigint NULL,
    [ResumedByUserId] bigint NULL,
    [CreatedDate] datetime NOT NULL DEFAULT (getdate()),
    CONSTRAINT [PK_WorkOrder_OnHoldHistory] PRIMARY KEY CLUSTERED ([Id])
);
GO

ALTER TABLE [dbo].[WorkOrder_OnHoldHistory] ADD CONSTRAINT [FK_WorkOrder_OnHoldHistory_WorkOrder]
    FOREIGN KEY ([WorkOrderId]) REFERENCES [dbo].[WorkOrder] ([WORKORDERID]);
GO

CREATE INDEX [IX_WorkOrder_OnHoldHistory_HoldStartTime] ON [dbo].[WorkOrder_OnHoldHistory] (HoldStartTime);
GO
CREATE INDEX [IX_WorkOrder_OnHoldHistory_WorkOrderId] ON [dbo].[WorkOrder_OnHoldHistory] (WorkOrderId);
GO

-- Table: WorkOrder_ReopenHistory
CREATE TABLE [dbo].[WorkOrder_ReopenHistory] (
    [Id] bigint IDENTITY(1,1) NOT NULL,
    [WorkOrderId] bigint NOT NULL,
    [ReopenedDateTime] datetime NOT NULL DEFAULT (getdate()),
    [ReopenedByUserId] bigint NULL,
    [PreviousStatusId] bigint NOT NULL,
    [NewStatusId] bigint NOT NULL,
    [Reason] nvarchar(MAX) NULL,
    [CreatedDate] datetime NOT NULL DEFAULT (getdate()),
    CONSTRAINT [PK_WorkOrder_ReopenHistory] PRIMARY KEY CLUSTERED ([Id])
);
GO

ALTER TABLE [dbo].[WorkOrder_ReopenHistory] ADD CONSTRAINT [FK_WorkOrder_ReopenHistory_WorkOrder]
    FOREIGN KEY ([WorkOrderId]) REFERENCES [dbo].[WorkOrder] ([WORKORDERID]);
GO

CREATE INDEX [IX_WorkOrder_ReopenHistory_ReopenedDateTime] ON [dbo].[WorkOrder_ReopenHistory] (ReopenedDateTime);
GO
CREATE INDEX [IX_WorkOrder_ReopenHistory_WorkOrderId] ON [dbo].[WorkOrder_ReopenHistory] (WorkOrderId);
GO

-- Table: WorkOrder_stage_wise
CREATE TABLE [dbo].[WorkOrder_stage_wise] (
    [slno] bigint IDENTITY(1,1) NOT NULL,
    [WorkorderID] bigint NULL,
    [StageID] bigint NULL,
    [Stagename] varchar(100) NULL,
    [Starttime] datetime NULL,
    [Endtime] datetime NULL,
    [TotalMinutes] bigint NULL
);
GO

-- Table: WorkOrder_Update_History
CREATE TABLE [dbo].[WorkOrder_Update_History] (
    [WORKORDERID] bigint NOT NULL,
    [UPDATE_DATE] datetime NULL,
    [OLD_MODENAME] nvarchar(300) NULL,
    [NEW_MODENAME] nvarchar(300) NULL,
    [OLD_REQUESTTYPE_NAME] nvarchar(300) NULL,
    [NEW_REQUESTTYPE_NAME] nvarchar(300) NULL,
    [OLD_STATUSNAME] nvarchar(300) NULL,
    [NEW_STATUSNAME] nvarchar(300) NULL,
    [OLD_CATEGORYNAME] nvarchar(300) NULL,
    [NEW_CATEGORYNAME] nvarchar(300) NULL,
    [OLD_TECHNICIANGROUPNAME] varchar(300) NULL,
    [NEW_TECHNICIANGROUPNAME] varchar(300) NULL,
    [OLD_SUBCATEGORYNAME] nvarchar(300) NULL,
    [NEW_SUBCATEGORYNAME] nvarchar(300) NULL,
    [OLD_TECHNICIAN] varchar(400) NULL,
    [NEW_TECHNICIAN] varchar(400) NULL,
    [OLD_ITEMNAME] nvarchar(300) NULL,
    [NEW_ITEMNAME] nvarchar(300) NULL,
    [OLD_PRIORITYNAME] nvarchar(300) NULL,
    [NEW_PRIORITYNAME] nvarchar(300) NULL,
    [OLD_ISSUECATEGORYNAME] varchar(300) NULL,
    [NEW_ISSUECATEGORYNAME] varchar(300) NULL,
    [OLD_SLANAME] nvarchar(300) NULL,
    [NEW_SLANAME] nvarchar(300) NULL,
    [OLD_SITENAME] varchar(300) NULL,
    [NEW_SITENAME] varchar(300) NULL,
    [OLD_Usersupport_location_name] varchar(300) NULL,
    [NEW_Usersupport_location_name] varchar(300) NULL,
    [OLD_SERVICECATEGORY_NAME] varchar(300) NULL,
    [NEW_ServiceCategory_name] varchar(300) NULL,
    [OLD_TEMPLATENAME] nvarchar(400) NULL,
    [NEW_TEMPLATENAME] nvarchar(400) NULL
);
GO

-- Table: WorkOrder_UpdateHistory
CREATE TABLE [dbo].[WorkOrder_UpdateHistory] (
    [Id] bigint IDENTITY(1,1) NOT NULL,
    [WorkOrderId] bigint NOT NULL,
    [FieldName] nvarchar(100) NOT NULL,
    [OldValue] nvarchar(MAX) NULL,
    [NewValue] nvarchar(MAX) NULL,
    [ChangedByUserId] bigint NULL,
    [ChangedDateTime] datetime NOT NULL DEFAULT (getdate()),
    CONSTRAINT [PK_WorkOrder_UpdateHistory] PRIMARY KEY CLUSTERED ([Id])
);
GO

ALTER TABLE [dbo].[WorkOrder_UpdateHistory] ADD CONSTRAINT [FK_WorkOrder_UpdateHistory_WorkOrder]
    FOREIGN KEY ([WorkOrderId]) REFERENCES [dbo].[WorkOrder] ([WORKORDERID]);
GO

CREATE INDEX [IX_WorkOrder_UpdateHistory_ChangedDateTime] ON [dbo].[WorkOrder_UpdateHistory] (ChangedDateTime);
GO
CREATE INDEX [IX_WorkOrder_UpdateHistory_FieldName] ON [dbo].[WorkOrder_UpdateHistory] (FieldName);
GO
CREATE INDEX [IX_WorkOrder_UpdateHistory_WorkOrderId] ON [dbo].[WorkOrder_UpdateHistory] (WorkOrderId);
GO

-- ============================================================
-- SECTION 3: STORED PROCEDURES
-- ============================================================

-- Total stored procedures: 130

-- Stored Procedure: bkp_sp_servicedesk_dashboard_0652025
GO

  
--  Exec [sp_servicedesk_dashboard] 'dash_summary', '00000247', '2021'  
-- Exec [sp_servicedesk_dashboard] 'survey_summary', 'sathish.kumar', '2021'  
--  Exec [sp_servicedesk_dashboard] 'servicedesk_det', 'sathish.kumar', '2021'  
--  Exec [sp_servicedesk_dashboard] 'changereq_det', 'sathish.kumar', '2021'  
  
  
CREATE PROCEDURE [dbo].[bkp_sp_servicedesk_dashboard_0652025]    
 @chartTyp   varchar(50) = null,    
 @struser   varchar(20),  
 @stryear   int  
AS    
BEGIN    
SET NOCOUNT ON;    
    
  if(@chartTyp = 'dash_summary')    
  Begin    
  
  Declare @changereq_cnt as bigint;  
  Declare @changereqclosed_cnt as bigint;  
  Declare @changereqawait_cnt as bigint;  
  
  Select @changereqclosed_cnt=sum(case when isnull(CR_stage,'')='completed' then 1 else 0 end),  
   @changereq_cnt =sum(case when isnull(CR_stage,'') not in ('completed','bizapproval') then 1 else 0 end),  
   @changereqawait_cnt=sum(case when isnull(CR_stage,'')='bizapproval' then 1 else 0 end)  
  from Change_Request where   
  CREATEDTIME>=convert(date,convert(date,convert(varchar,year(getdate())) + '-01-01') )  
  
  
    
Declare @varCnt as bigint;  
Declare @varUsertyp as varchar(200);  
  
if exists (Select TECHNICIAN_EMPID from VW_technicians where TECHNICIAN_EMPID=@struser and isnull(ISDELETED,0)=0)  
   Begin  
   set @varCnt = isnull((Select count(WORKORDERID) from v_WorkDetail where technician_empid=@struser and STATUSID in (1,2) ),0)  
   if @varCnt=0  
  set @varUsertyp= 'No pending tickets';  
   else  
  set @varUsertyp= convert(varchar,isnull(@varCnt,0)) + ' Pending ' + (case when convert(varchar,isnull(@varCnt,0)) >1 then 'tickets' else 'ticket' end) ;  
   End  
else  
   Begin  
   set @varCnt = (Select count(WORKORDERID)  from v_WorkDetail where REQUESTER_Emp_ID=@struser and STATUSID in (1,2) )  
    
      if @varCnt=0  
   set @varUsertyp= '';  
   else  
   set @varUsertyp=  + 'Your ' + convert(varchar,isnull(@varCnt,0)) + (case when convert(varchar,isnull(@varCnt,0)) >1 then ' tickets are' else ' ticket is' end) + ' open';  
   End  
  
  
  Select   
   @stryear _year,  
   In_progress_cnt,  
   Onhold_cnt,  
   Resolved_cnt,  
   Closed_cnt,  
   Total_cnt,  
   @changereq_cnt as changereq_cnt,  
   @changereqclosed_cnt as changereqclosed_cnt,  
   @changereqawait_cnt as changereqawait_cnt,  
   round((Convert(float,In_progress_cnt)/Convert(float,Total_cnt))*100,2) as In_progress_per,  
   round((Convert(float,Onhold_cnt)/Convert(float,Total_cnt))*100,2) as Onhold_per,  
   round((Convert(float,Resolved_cnt)/Convert(float,Total_cnt))*100,2) as Resolved_per,  
   round((Convert(float,Closed_cnt)/Convert(float,Total_cnt))*100,2) as Closed_per,  
   @varUsertyp as homepage_count  
 from (Select sum(Case when (([STATUSNAME] ='Onhold' and dbo.Fun_getWO_approval_status(w.WORKORDERID)<>'Pending Approval' and isnull(is_waiting_clrfc,0)=0) or [STATUSNAME] ='In Progress' or [STATUSNAME] ='Resolved') then 1 else 0 end) as In_progress_cnt, 
 
    sum(Case when ([STATUSNAME] ='Onhold' and (dbo.Fun_getWO_approval_status(w.WORKORDERID)='Pending Approval' or isnull(is_waiting_clrfc,0)=1)) then 1 else 0 end) as Onhold_cnt,  
    sum(Case when STATUSNAME='Resolved' then 1 else 0 end) as Resolved_cnt,  
    sum(Case when STATUSNAME in ('Completed') then 1 else 0 end) as Closed_cnt,  
    sum(Case when STATUSNAME in ('Completed' ,'Resolved','Onhold', 'In Progress') then 1 else 0 end) Total_cnt  
   from [v_WorkDetail] w where   
   --year(CREATEDTIME)='2021'  
   convert(date,CREATEDTIME)>=convert(date,convert(date,convert(varchar,year(getdate())) + '-01-01') )  
   ) tbl  
  
  
  End  
  if(@chartTyp = 'survey_summary')    
  Begin  
  
  Select   
   @stryear _year,  
   Happy_cnt,   
   Unhappy_cnt,  
   Neutral_cnt,  
   total_cnt,  
   SLA_cnt,  
   round((Convert(float,Happy_cnt)/Convert(float,total_cnt))*100,2) as Happy_per,  
   round((Convert(float,Neutral_cnt)/Convert(float,total_cnt))*100,2) as Neutral_per,  
   round((Convert(float,Unhappy_cnt)/Convert(float,total_cnt))*100,2) as Unhappy_per,  
   round((Convert(float,SLA_cnt)/Convert(float,total_cnt_for_sla))*100,2) as SLA_per  
     
  from (  
  Select   
  sum(case when User_survey_rating='Happy' then 1 else 0 end) Happy_cnt,  
  sum(case when User_survey_rating='Unhappy' then 1 else 0 end) Unhappy_cnt,  
  sum(case when User_survey_rating='Neutral' then 1 else 0 end) Neutral_cnt,  
  sum(case when User_survey_rating is not null then 1 else 0 end) total_cnt,  
  --sum(case when CREATEDTIME>='2021-06-01' then 1 else 0 end) total_cnt_for_sla,  
  sum(case when TECHNICIAN_EMPID is not null then 1 else 0 end) total_cnt_for_sla,  
  sum(case when SLA_Violations='Y' and CREATEDTIME>='2021-06-01' then 1 else 0 end) SLA_cnt  
  from [v_WorkDetail]   
  where convert(date,CREATEDTIME)>=convert(date,convert(date,convert(varchar,year(getdate())) + '-01-01') )  
  ) tbl  
  
  End  
  if(@chartTyp = 'servicedesk_det')    
  Begin  
  
  select    
      [WORKORDERID]  
     ,[TITLE]  
     ,REQUESTERID  
     ,REQUESTERNAME  
     ,REQUESTER_EMAIL  
     ,isnull([REQUESTER_Department],Usersupport_location_name) as REQUESTER_Department  
     ,[REQUESTER_Emp_ID]  
     ,isnull([AssignedTo],'Not Assigned') as AssignedTo  
     ,isnull(SITENAME,'') as SITENAME  
     ,[DueDate]  
     ,(case when (([STATUSNAME] ='Onhold' and dbo.Fun_getWO_approval_status(w.WORKORDERID)<>'Pending Approval' and isnull(is_waiting_clrfc,0)=0) or [STATUSNAME] ='In Progress' or [STATUSNAME] ='Resolved')   
      then 'Open'   
      when ([STATUSNAME] ='Onhold' and (dbo.Fun_getWO_approval_status(w.WORKORDERID)='Pending Approval' or isnull(is_waiting_clrfc,0)=1)) then 'Waiting for Clarification'   
      when [STATUSNAME] ='Completed' then 'Closed' else [STATUSNAME] end) as STATUSNAME  
     ,[CREATEDBYID]  
     ,isnull([CREATEDBY_NAME],REQUESTERNAME) as CREATEDBY_NAME  
     ,[CREATEDTIME]  
     ,[PRIORITYNAME]  
     ,REQUESTTYPE_NAME  
     ,isnull(CATEGORYNAME,'Miscellaneous') as CATEGORYNAME  
     ,case when rtrim(ltrim(isnull(SUBCATEGORYNAME,'Miscellaneous')))='' then 'Miscellaneous' else isnull(SUBCATEGORYNAME,'Miscellaneous') end as SUBCATEGORYNAME  
     ,isnull(TEMPLATENAME,'Miscellaneous') as TEMPLATENAME  
     ,ResolvedDate  
     ,isnull(User_survey_rating,'') as User_survey_rating  
     ,User_survey_comments  
     ,technician_empid  
     ,isnull(SLA_Violations,'N') as SLA_Violations  
     ,isnull(STATUSNAME,'') Actual_status  
  from [v_WorkDetail] w where   
  convert(date,CREATEDTIME)>=convert(date,convert(date,convert(varchar,year(getdate())) + '-01-01') )  
  and [STATUSNAME] not in ('Moved to Change Request','Unassigned')  
  --and isnull(Usersupport_location_name,'')<>''  
  
  
  End  
  if(@chartTyp = 'changereq_det')    
  Begin  
  
   SELECT CR_NO as cr_no  
      ,[SUBJECT] as title  
      ,[CR_Type_Name] as cr_type_name  
      ,REQUESTERID as REQUESTERID  
      ,[REQUESTERNAME]  as REQUESTERNAME  
      ,[REQUESTER_EMAIL] as REQUESTER_EMAIL   
      ,[REQUESTER_Department] as REQUESTER_Department  
      ,[REQUESTER_Emp_ID] as REQUESTER_Emp_ID  
      ,isnull(t.Emp_Name,'Unassigned') as [AssignedTo]  
      ,t.TECHNICIAN_EMPID AssignedTo_EmpID  
      ,[CREATEDTIME] as CREATEDTIME   
      ,[PRIORITYNAME] as PRIORITYNAME  
      ,[URGENCY_DESCRIPTION]  
      ,[CATEGORYNAME]  
      ,[SUBCATEGORYNAME]  
      ,[ITEMNAME]  
      ,[SD_TICKET_NO]  
      ,[cr_stage_name] as STATUSNAME  
      ,[cr_technician_id]  
     FROM [dbo].[v_changeRequests] C  
     left join VW_technicians T on (C.cr_technician_id=T.TECHNICIANID)  
     where convert(date,CREATEDTIME)>=convert(date,convert(date,convert(varchar,year(getdate())) + '-01-01') )  
  
  End  
  if(@chartTyp = 'sd_closed_created')    
  Begin  
  
  Select   
  convert(varchar,Day(CREATEDTIME)) + '-' + datename(month,CREATEDTIME) _datename,  
  count(WORKORDERID) as cnt_created,  
  sum(case when convert(date,ResolvedDate)=convert(date,CREATEDTIME) then 1 else 0 end) as cnt_resolved  
  from v_WorkDetail where convert(date,CREATEDTIME)<=convert(date,getdate()) and   
  convert(date,CREATEDTIME)>=convert(date,dateadd(day,-29,getdate()))  
  Group by month(CREATEDTIME),Day(CREATEDTIME),datename(month,CREATEDTIME)  
  Order by month(CREATEDTIME),Day(CREATEDTIME)  
  
  End  
     
End  
  
GO

-- Stored Procedure: p_CalcDueDate
GO
---- Exec [p_CalcDueDate] '202332227'

--Select * from [WO_onhold_history] o 

--Select * from TicketingSystem.dbo.[WO_onhold_history] o 


Create Proc [dbo].[p_CalcDueDate](@WOID INT)
AS
BEGIN
SET NOCOUNT ON;

DECLARE @DueDate datetime,@WOCreateDtd as datetime
	   ,@SLA_Hr float,@SLA_Day int,@ReqType as Int,@SLAID as int,@CategoryID as bigint,@SubCategoryID as bigint,@TotHoldMinutes bigint=0


Select @TotHoldMinutes= sum([dbo].[CalculateWorkingHoldMinutes] (o.Hold_start_time, o.Hold_end_time,'07:30','17:00','09:00','15:00'))
from [WO_onhold_history] o 
	where o.WOID=@WOID and On_Hold_Reason in ('Approval_pending','UserAction_pending') 
	and o.Hold_start_time is not null and o.Hold_end_time is not null and o.Hold_end_time >o.Hold_start_time


Select @WOCreateDtd=w.CREATEDTIME
		,@ReqType=w.REQUESTTYPEID
		,@CategoryID=w.CATEGORYID
		,@SubCategoryID=w.SUBCATEGORYID
		,@SLAID=SLAID
from dbo.WorkOrder w 
where w.WORKORDERID=@WOID

if @CategoryID is not null and @SubCategoryID is not null 
		Select @SLA_Day=s.DUEBYDAYS
				,@SLA_Hr=s.DUEBYHOURS
				,@SLAID=s.SLAID
			from  dbo.SLADefinition s where  CatalogID=@CategoryID and 	TemplateID=@SubCategoryID
Else
	Select @SLA_Day=s.DUEBYDAYS
				,@SLA_Hr=s.DUEBYHOURS
				,@SLAID=s.SLAID
			from dbo.SLADefinition s  
			where s.SLAID=@SLAID

if (isnull(@SLA_Day,0)=0 and isnull(@SLA_Hr,0)=0)
Begin
	
	Select @SLA_Day=s.DUEBYDAYS
				,@SLA_Hr=s.DUEBYHOURS
				,@SLAID=s.SLAID
			from dbo.SLADefinition s  
			where s.SLAID=@SLAID
End

select @DueDate = dbo.FunCalculateDueDate(@WOCreateDtd,((isnull(@SLA_Day,0) * 9.5) + isnull(@SLA_Hr,0)),isnull(@TotHoldMinutes,0),'07:30','17:00','09:00','15:00')

Select @DueDate newduedate, @SLAID, ((isnull(@SLA_Day,0) * 9.5) + isnull(@SLA_Hr,0)) SLAhours, @WOID as WOID, isnull(@TotHoldMinutes,0) as TotHoldMinutes

update dbo.WorkOrder Set DUEBYTIME=@DueDate ,SLAID=@SLAID where WORKORDERID=@WOID and ISNULL(is_duedate_updated,0)=0;

End




GO

-- Stored Procedure: p_CalcDueDate_bkp
GO

CREATE Proc [dbo].[p_CalcDueDate](@WOID INT)
AS
BEGIN
SET NOCOUNT ON;

DECLARE 
@DueDate datetime,@WOCreateDtd as datetime
,@SLA_Hr float,@SLA_Day int,@ReqType as Int,@SLAID as int
,@TGroup as bigint,@Priority as bigint
,@SCatalog as bigint,@TemplateID as bigint
,@FlgDays Int,@AddDays Int,@cnt as int
,@FlgDate date,@FlgHrs as int,@AddHrs as float,@Ftime as time,@THrs as int
,@WStime1 as time,@WFtime1 as time,@WStime2 as time,@WFtime2 as time,@Difftime as int
,@holdmin as int,@sdtd as datetime,@fdtd as datetime,@hdaydiff as int,@hmin as int,@HStime as time,@HFtime as time,@hfri as int
,@tstdtd as datetime,@tsthrs as int,@hflg as int,@hdtd as datetime,@hflg2 as int

set @WStime1='16:30:59'
set @WFtime1='23:59:59'
set @WStime2='00:00:01'
set @WFtime2='07:29:59'

set @holdmin=0
set @hmin=0
Set @hfri=0
set @hdaydiff=0
set @hflg=0
set @hflg2=1

set @HStime='16:30:59'
set @HFtime='07:30:59'

---Work Order Detail reading ---------


Select @WOCreateDtd=w.CREATEDTIME
		,@Priority=w.PRIORITYID
		,@TGroup=w.TECHNICIANGROUPID
		,@ReqType=w.REQUESTTYPEID
		,@SCatalog=w.ServiceCategoryID
		,@TemplateID=w.TemplateID				
		,@SLAID=SLAID
from dbo.WorkOrder w 
where w.WORKORDERID=@WOID


--- Checking Request Type -----------
--IF @ReqType in (1,2,601)
--Begin
		if @Priority is not null and @TGroup is not null 
		Select @SLA_Day=[DUEBYDAYS]
				,@SLA_Hr=[DUEBYHOURS]
				,@SLAID=SLAID
			from .dbo.SLADefinition s 
			where s.PRIORITYID=@Priority and s.GroupID=@TGroup
		Else
		Select @SLA_Day=[DUEBYDAYS]
				,@SLA_Hr=[DUEBYHOURS]
				,@SLAID=SLAID
			from dbo.SLADefinition s 
			where s.SLAID=@SLAID
			
		
--End

--Else IF @ReqType =301
--Begin
	
--	if @TemplateID is not null and @SCatalog is not null 
--		Select @SLA_Day=s.DUEBYDAYS
--				,@SLA_Hr=s.DUEBYHOURS
--				,@SLAID=s.SLAID
--			from .dbo.[Service_TemplateList] t 
--			    inner join .dbo.SLADefinition s on t.SLAID=s.SLAID
--			where t.[TEMPLATEID]=@TemplateID and t.PARENT_SERVICE=@SCatalog	
--	Else
--	Select @SLA_Day=s.DUEBYDAYS
--				,@SLA_Hr=s.DUEBYHOURS
--				,@SLAID=s.SLAID
--			from .dbo.SLADefinition s  
--			where s.SLAID=@SLAID
			     
--End

--Select @SLA_Hr as SLA_Hr,@SLA_Day as SLA_Day;
					
------ Calculating the Hold time -----------------

		DECLARE WOCUSR_CALCDUE CURSOR FOR  
				Select o.Hold_start_time,o.Hold_end_time from [dbo].[WO_onhold_history] o where o.WOID=@WOID and On_Hold_Reason in ('Approval_pending','UserAction_pending') and o.Hold_start_time is not null and o.Hold_end_time is not null
		OPEN WOCUSR_CALCDUE
		FETCH NEXT FROM WOCUSR_CALCDUE INTO @sdtd,@fdtd

		WHILE @@FETCH_STATUS =0 
		BEGIN
		 										
	-----------------------
				
					--IF CONVERT(time,@sdtd) > @HStime and CONVERT(time,@sdtd) < @HFtime
					--	BEGIN
						
					--	SELECT @sdtd,1
						
					--		set @hmin=@hmin + DATEDIFF(MINUTE,@HStime,CONVERT(time,@sdtd))
					--		set @sdtd=DATEDIFF(MINUTE,(900-@hmin),@sdtd)
					--		set @hmin=0
					--	END

					--IF CONVERT(time,@fdtd)> @HStime and CONVERT(time,@sdtd) < @HFtime
					--	BEGIN
					--		set @hmin=@hmin + DATEDIFF(MINUTE,@HStime,CONVERT(time,@fdtd))
							
					--		set @fdtd=DATEDIFF(MINUTE,-@hmin,@fdtd)
					--		set @hmin=0
						
					--	END
					
---------------------------

				
-------- Hold Start Date Update--------------


			IF CONVERT(time,@sdtd) between @WStime1 and @WFtime1
				Begin
	
					Set @hmin=@hmin +DATEDIFF(MINUTE,@WStime1,CONVERT(time,@sdtd))			
					set @sdtd=DateAdd(MINUTE,(900-@hmin),@sdtd)
					set @hmin=0												
				End
				
			Else If CONVERT(time,@sdtd) between @WStime2 and @WFtime2
				Begin 
					Set @hmin=@hmin +DATEDIFF(MINUTE,@WStime2,CONVERT(time,@sdtd))
					set @sdtd=DateAdd(MINUTE,(450-@hmin),@sdtd)				
					set @hmin=0	
				End

			Else If CONVERT(time,@sdtd) between @WFtime2 and @WStime1 and CONVERT(date,@sdtd)<>CONVERT(date,@fdtd)
				Begin
					set @holdmin=@holdmin+DATEDIFF(MINUTE,Convert(time,@sdtd),@WStime1)
					Set @hmin=@hmin +DATEDIFF(MINUTE,Convert(time,@sdtd),@WStime1)
					set @sdtd=DateAdd(MINUTE,(@hmin+900),@sdtd)		
					
				End

--select @sdtd as sdtd ,@hmin,@WFtime2 as wftime2,@WStime1 as WStime1
									
-------- Hold End Date Update--------------

			IF CONVERT(time,@fdtd) between @WStime1 and @WFtime1
				Begin				
					Set @hmin=@hmin +DATEDIFF(MINUTE,@WStime1,CONVERT(time,@fdtd))
					set @fdtd=DateAdd(MINUTE,(-(@hmin+1)),@fdtd)
					
					set @hmin=0												
				End
				
			Else If CONVERT(time,@fdtd) between @WStime2 and @WFtime2
				Begin 
					Set @hmin=@hmin +DATEDIFF(MINUTE,@WStime2,CONVERT(time,@fdtd))
					set @fdtd=DateAdd(MINUTE,(-(480+@hmin+1)),@fdtd)
					set @hmin=0	
				End
				

----------------

--select @sdtd as sdtd,@fdtd as fdtd
					set @hfri=0
					
					set @hflg=(CASE WHEN CONVERT(date,@sdtd)=CONVERT(date,@fdtd) Then 1 Else DATEDIFF(D,@sdtd,@fdtd)+1 End)
					
					IF @hflg=1 
							Begin
							
--select DateName(DW,@sdtd) ,@hflg as hflg

								IF (DateName(DW,@sdtd) not in ('Sunday','Saturday') and (Select count(1) from TimeAttendance.dbo.Holiday_Master where convert(date,Hol_Date)=convert(date,@sdtd))=0)
									Begin
				
										set @holdmin=@holdmin+DATEDIFF(MINUTE,@sdtd,@fdtd)		
										
									End							
								Else 
									set @hfri=@hfri+1
									
							End
				
					
					IF @hflg>1
						Begin
						
--select DateName(DW,@sdtd) ,@hflg as hflg,@hflg2 as hflg2

								While @hflg2<=@hflg
									Begin
											
											IF @hflg2=@hflg
												Begin
												
														--select 'same',@hflg2 as hflg2,@hflg as hflg,@holdmin as holdmin	,@sdtd,@fdtd	
													IF (DateName(DW,@sdtd) not in ('Sunday','Saturday') and (Select count(1) from TimeAttendance.dbo.Holiday_Master where convert(date,Hol_Date)=convert(date,@sdtd))=0)
														Begin
															set @holdmin=@holdmin+DATEDIFF(MINUTE,@sdtd,@fdtd)
															Set @hflg2=@hflg2+1	
														--select 'same2',@hflg2,@holdmin,@sdtd,@fdtd															
														End
											
													Else
														Begin
															
																set @holdmin=@holdmin+DATEDIFF(MINUTE,@sdtd,@fdtd)
																set @hfri=@hfri+1
															
															Set @sdtd=DATEADD(D,1,@sdtd)
															Set @hflg2=@hflg2+1
															
--select 'same3',@hflg2,@holdmin as holdmin,DateName(DW,@sdtd)

														End
													
												
												End
												
											Else
												Begin	
--select 'in loop1',@hflg2,@holdmin,DateName(DW,@sdtd)												
													IF (DateName(DW,@sdtd) not in ('Sunday','Saturday') and (Select count(1) from TimeAttendance.dbo.Holiday_Master where convert(date,Hol_Date)=convert(date,@sdtd))=0)
														Begin
																																							
															Set @holdmin=@holdmin+(9*60)															
															Set @sdtd=DATEADD(D,1,@sdtd)
															Set @hflg2=@hflg2+1
--select 'in loop2',@hflg2,@holdmin,@sdtd															
														End	
													
													Else
														Begin
																Set @holdmin=@holdmin+(9*60)
																set @hfri=@hfri+1
																	
															Set @sdtd=DATEADD(D,1,@sdtd)
															Set @hflg2=@hflg2+1
															

--select 'holiday',@hflg2,DateName(DW,@sdtd),@holdmin																
											
														End
														

												End
												
									end
							End
							
			
			set @hmin=0
			set @hdaydiff=0

			
		 FETCH NEXT FROM WOCUSR_CALCDUE INTO @sdtd,@fdtd

		END                     

		CLOSE WOCUSR_CALCDUE
		DEALLOCATE  WOCUSR_CALCDUE   					
-------------------
		
	
		
		
IF @SLA_Day>0
	Begin
		Set @SLA_Hr=@SLA_Day * 9 
	End 
			

--select @sdtd as std,@fdtd as ftd ,@SLA_Hr as sla_hr,@holdmin as holdmin


---- Add on-hold hours ----------
Set @SLA_Hr=@SLA_Hr + (@holdmin/60.0)

--Select @SLA_Hr,(@holdmin/60)


IF @SLA_Hr>0
	Begin
			Set @FlgHrs=0
			Set @Difftime=0
			Set @AddHrs=0
			set @FlgDays=0
			Set @AddDays=0
			Set @cnt=1
			--SET @FlgDate=CONVERT(date,@WOCreateDtd)
			SET @Ftime=CONVERT(time,@WOCreateDtd)
			SET @AddHrs=@SLA_Hr

------------- Set the Start date and time -----------------------------------
set @DueDate=@WOCreateDtd

					IF @Ftime between @WStime1 and @WFtime1
						Begin
							Set @Difftime=@Difftime+DATEDIFF(MINUTE,@WStime1,@Ftime)						
							Set @Difftime=900-@Difftime
							--Set @FlgHrs=@Difftime+(@AddHrs*60)+(@FlgHrs*60)
									
						End
					Else If @Ftime between @WStime2 and @WFtime2
						Begin 
							Set @Difftime=@Difftime+DATEDIFF(MINUTE,@WStime2,@Ftime)
							Set @Difftime=450-@Difftime
							--Set @FlgHrs=@Difftime+(@AddHrs*60) +(@FlgHrs*60)
						End
			--select '2.1',@Difftime,@Ftime

			Set @DueDate=DATEADD(MINUTE,@Difftime,@DueDate)
			set @Ftime=CONVERT(time,@DueDate)
			
				
-------------------------------------------------------------------------------
			--Select @DueDate as duedate

			
			IF @SLA_Hr>9
				Begin
					Set @FlgDays=@FlgDays+@SLA_Hr/9
					
					--Set @FlgHrs=(@FlgDays *9) + (@FlgDays * 15)
					Set @AddHrs=@SLA_Hr-(@FlgDays*9)

--select @FlgDays as flgdays, @AddHrs as addrhs									

				End
				
				set @hflg2=0
				Set @tstdtd=@DueDate
				

			While @cnt<=@FlgDays
				Begin

--select @cnt as cnt				
						IF (DateName(DW,@tstdtd) in ('Sunday','Saturday') or (Select count(1) from TimeAttendance.dbo.Holiday_Master where convert(date,Hol_Date)=convert(date,@tstdtd))>0)
									Begin
										
										Set @hflg2=@hflg2+1
										
														
									End		
--select @tstdtd as 'tstdtd',@FlgDays
						
						Set @tstdtd=DATEADD(D,1,@tstdtd)
						set @cnt=@cnt+1
						
											
				End

--select @hflg2 as hflg2
				
				IF DateName(DW,@tstdtd)  in ('Saturday')
					Begin
						Set @hflg2=@hflg2+2
					End
				Else IF DateName(DW,@tstdtd)  in ('Sunday')
					Begin
						Set @hflg2=@hflg2+1
					End
				Else IF (Select count(1) from TimeAttendance.dbo.Holiday_Master where convert(date,Hol_Date)=convert(date,@tstdtd))>0
					Begin
						Set @hflg2=@hflg2+1
					End
	
				--select @tstdtd,@hflg2 as hflg2,DateName(DW,@tstdtd) ,@cnt as cnt
	
				
--				Set @DueDate=DATEADD(D,@FlgDays+@hflg2,@WOCreateDtd)
				
				--Select '1',@DueDate

				Set @DueDate=DATEADD(D,@FlgDays+@hflg2-@hfri,@DueDate)

--select @WOCreateDtd as createdate,@DueDate as duedate,@FlgDays as flgdays, @AddHrs as addhrs
				

			
					--IF @Ftime between @WStime1 and @WFtime1
					--	Begin
					--		Set @Difftime=@Difftime+DATEDIFF(MINUTE,@WStime1,@Ftime)
						

					--		Set @Difftime=900-@Difftime
					--		Set @FlgHrs=@Difftime+(@AddHrs*60)+(@FlgHrs*60)
									
					--	End
					--Else If @Ftime between @WStime2 and @WFtime2
					--	Begin 
					--		Set @Difftime=@Difftime+DATEDIFF(MINUTE,@WStime2,@Ftime)
					--		Set @Difftime=450-@Difftime
					--		Set @FlgHrs=@Difftime+(@AddHrs*60) +(@FlgHrs*60)
					--	End
					
--select @DueDate as duedate,@FlgHrs as flghrs,@Ftime as ftime,@WFtime2 as wfime2, @WStime1 as wstime1,@FlgHrs as flghrs
			
			IF @AddHrs>0
			
					begin						
							IF @Ftime between @WFtime2 and @WStime1
								Begin
									Set @Difftime=@Difftime+DATEDIFF(MINUTE,@Ftime,@WStime1)			

									Set @FlgHrs=@AddHrs*60 +(@FlgHrs*60)

--select @FlgHrs as flghrs,@Difftime as difftime	,@WStime1 as wstime1,@Ftime as ftime								

									IF @FlgHrs<=@Difftime
										Begin 
											Set @FlgHrs=@FlgHrs
										End
									Else
										Begin
								
											If @AddHrs=0
												Begin
													Set @FlgHrs=@FlgHrs--(@FlgHrs-@Difftime) +(900 + @Difftime)
												End
											Else
												Begin
													Set @FlgHrs=(@FlgHrs-@Difftime) +(900 + @Difftime)
												End
										End
								End
					End
			
			Else if @AddHrs=0 and @Ftime between @WStime2 and @HFtime
				Begin
				
					Set @DueDate=DATEADD(MINUTE,-900,@DueDate)	
					
				End


--		Set @DueDate=DATEADD(MINUTE,@FlgHrs,@WOCreateDtd)	

		Set @DueDate=DATEADD(MINUTE,@FlgHrs,@DueDate)	
		
		--select @DueDate,@FlgHrs;

		--Select @DueDate as duedate

		--- to check ---------
		--	set @tstdtd=@DueDate
		------------------------
		
		
	End
	
	--IF DateName(DW,@DueDate) in ('Sunday')
	--	Begin
	--		Set @DueDate=DATEADD(D,2,@DueDate)			
	--		--Set @DueDate=DATEADD(HOUR,@FlgDays*9,@DueDate)	
	--	End

	--	Else If DateName(DW,@DueDate) in ('Saturday')
	--	Begin
	--		Set @DueDate=DATEADD(D,1,@DueDate)		
	--		--Set @DueDate=DATEADD(HOUR,@FlgDays*9,@DueDate)			
			
	--	End
		
	--	While (Select COUNT(1) from TimeAttendance.dbo.Holiday_Master where convert(date,Hol_Date)=convert(date,@DueDate))>0
	--	Begin
	--		Set @DueDate=DATEADD(D,1,@DueDate)	
	--		--Set @DueDate=DATEADD(HOUR,@FlgDays*9,@DueDate)	
	--	End
	
		While (Select COUNT(1) from TimeAttendance.dbo.Holiday_Master where convert(date,Hol_Date)=convert(date,@DueDate))>0 or DateName(DW,@DueDate) in ('Sunday','Saturday')
		Begin
			Set @DueDate=DATEADD(D,1,@DueDate)	
		End


   -- Updating Due Date on Work Order Table ----------
   -- Select @WOID as woid,@WOCreateDtd as CreationDtd,@SLA_Day as SLADay,@SLA_Hr as SLAHr,@DueDate as duedate,@FlgHrs as flghrs
			--, @AddHrs as addhrs,@WFtime2 as wftime2, @WStime1 as wstime1,@Ftime as ftime,@Difftime as difftime,(@SLA_Day*900) as daysmin,@holdmin as holdmin
			--,@SLA_Day as sladay,@FlgDays as FlgDays
			--,@tstdtd as tstdate,@tsthrs as tstHrs,@hflg as hflg
	
	Select @DueDate,@SLAID

    update .dbo.WorkOrder Set DUEBYTIME=@DueDate ,SLAID=@SLAID where WORKORDERID=@WOID and ISNULL(is_duedate_updated,0)=0
	
END



GO

-- Stored Procedure: p_CalcDueDate_ramadan
GO
  
  
CREATE proc [dbo].[p_CalcDueDate_ramadan] (@WOID INT)  
AS  
BEGIN  
--SET NOCOUNT ON;  
  
DECLARE   
@DueDate datetime,@WOCreateDtd as datetime  
,@SLA_Hr float,@SLA_Day int,@ReqType as Int,@SLAID as int  
,@TGroup as bigint,@Priority as bigint  
,@SCatalog as bigint,@TemplateID as bigint  
,@FlgDays Int,@AddDays Int,@cnt as int  
,@FlgDate date,@FlgHrs as int,@AddHrs as float,@Ftime as time,@THrs as int  
,@WStime1 as time,@WFtime1 as time,@WStime2 as time,@WFtime2 as time,@Difftime as int  
,@holdmin as int,@sdtd as datetime,@fdtd as datetime,@hdaydiff as int,@hmin as int,@HStime as time,@HFtime as time,@hfri as int  
,@tstdtd as datetime,@tsthrs as int,@hflg as int,@hdtd as datetime,@hflg2 as int  
  
set @WStime1='15:00:59'  
set @WFtime1='23:59:59'  
set @WStime2='00:00:01'  
set @WFtime2='08:59:59'  
  
set @holdmin=0  
set @hmin=0  
Set @hfri=0  
set @hdaydiff=0  
set @hflg=0  
set @hflg2=1  
  
set @HStime='15:00:59'  
set @HFtime='08:59:59'  
  
---Work Order Detail reading ---------  
  
  
Select @WOCreateDtd=w.CREATEDTIME  
  ,@Priority=w.PRIORITYID  
  ,@TGroup=w.TECHNICIANGROUPID  
  ,@ReqType=w.REQUESTTYPEID  
  ,@SCatalog=w.ServiceCategoryID  
  ,@TemplateID=w.TemplateID      
  ,@SLAID=SLAID  
from dbo.WorkOrder w   
where w.WORKORDERID=@WOID  
  
  
--- Checking Request Type -----------  
IF @ReqType in (1,2,601)  
Begin  
  if @Priority is not null and @TGroup is not null   
  Select @SLA_Day=[DUEBYDAYS]  
    ,@SLA_Hr=[DUEBYHOURS]  
    ,@SLAID=SLAID  
   from dbo.SLADefinition s   
   where s.PRIORITYID=@Priority and s.GroupID=@TGroup  
  Else  
  Select @SLA_Day=[DUEBYDAYS]  
    ,@SLA_Hr=[DUEBYHOURS]  
    ,@SLAID=SLAID  
   from dbo.SLADefinition s   
   where s.SLAID=@SLAID  
     
    
End  
  
Else IF @ReqType =301  
Begin  
   
 if @TemplateID is not null and @SCatalog is not null   
  Select @SLA_Day=s.DUEBYDAYS  
    ,@SLA_Hr=s.DUEBYHOURS  
    ,@SLAID=s.SLAID  
   from dbo.[Service_TemplateList] t   
       inner join dbo.SLADefinition s on t.SLAID=s.SLAID  
   where t.[TEMPLATEID]=@TemplateID and t.PARENT_SERVICE=@SCatalog   
 Else  
 Select @SLA_Day=s.DUEBYDAYS  
    ,@SLA_Hr=s.DUEBYHOURS  
    ,@SLAID=s.SLAID  
   from dbo.SLADefinition s    
   where s.SLAID=@SLAID  
          
End  
  
--Select @SLA_Hr as SLA_Hr,@SLA_Day as SLA_Day;  
       
------ Calculating the Hold time -----------------  
  
  DECLARE WOCUSR_CALCDUE CURSOR FOR    
    Select o.Hold_start_time,o.Hold_end_time from [dbo].[WO_onhold_history] o where o.WOID=@WOID and On_Hold_Reason='Approval_pending' and o.Hold_start_time is not null and o.Hold_end_time is not null  
  OPEN WOCUSR_CALCDUE  
  FETCH NEXT FROM WOCUSR_CALCDUE INTO @sdtd,@fdtd  
  
  WHILE @@FETCH_STATUS =0   
  BEGIN  
               
 -----------------------  
      
     --IF CONVERT(time,@sdtd) > @HStime and CONVERT(time,@sdtd) < @HFtime  
     -- BEGIN  
        
     -- SELECT @sdtd,1  
        
     --  set @hmin=@hmin + DATEDIFF(MINUTE,@HStime,CONVERT(time,@sdtd))  
     --  set @sdtd=DATEDIFF(MINUTE,(1080-@hmin),@sdtd)  
     --  set @hmin=0  
     -- END  
  
     --IF CONVERT(time,@fdtd)> @HStime and CONVERT(time,@sdtd) < @HFtime  
     -- BEGIN  
     --  set @hmin=@hmin + DATEDIFF(MINUTE,@HStime,CONVERT(time,@fdtd))  
         
     --  set @fdtd=DATEDIFF(MINUTE,-@hmin,@fdtd)  
     --  set @hmin=0  
        
     -- END  
       
---------------------------  
  
      
-------- Hold Start Date Update--------------  
  
  
   IF CONVERT(time,@sdtd) between @WStime1 and @WFtime1  
    Begin  
   
     Set @hmin=@hmin +DATEDIFF(MINUTE,@WStime1,CONVERT(time,@sdtd))     
     set @sdtd=DateAdd(MINUTE,(1080-@hmin),@sdtd)  
     set @hmin=0              
    End  
      
   Else If CONVERT(time,@sdtd) between @WStime2 and @WFtime2  
    Begin   
     Set @hmin=@hmin +DATEDIFF(MINUTE,@WStime2,CONVERT(time,@sdtd))  
     set @sdtd=DateAdd(MINUTE,(360-@hmin),@sdtd)      
     set @hmin=0   
    End  
  
   Else If CONVERT(time,@sdtd) between @WFtime2 and @WStime1 and CONVERT(date,@sdtd)<>CONVERT(date,@fdtd)  
    Begin  
     set @holdmin=@holdmin+DATEDIFF(MINUTE,Convert(time,@sdtd),@WStime1)  
     Set @hmin=@hmin +DATEDIFF(MINUTE,Convert(time,@sdtd),@WStime1)  
     set @sdtd=DateAdd(MINUTE,(@hmin+1080),@sdtd)    
       
    End  
  
--select @sdtd as sdtd ,@hmin,@WFtime2 as wftime2,@WStime1 as WStime1  
           
-------- Hold End Date Update--------------  
  
   IF CONVERT(time,@fdtd) between @WStime1 and @WFtime1  
    Begin      
     Set @hmin=@hmin +DATEDIFF(MINUTE,@WStime1,CONVERT(time,@fdtd))  
     set @fdtd=DateAdd(MINUTE,(-(@hmin+1)),@fdtd)  
       
     set @hmin=0              
    End  
      
   Else If CONVERT(time,@fdtd) between @WStime2 and @WFtime2  
    Begin   
     Set @hmin=@hmin +DATEDIFF(MINUTE,@WStime2,CONVERT(time,@fdtd))  
     set @fdtd=DateAdd(MINUTE,(-(390+@hmin+1)),@fdtd)  
     set @hmin=0   
    End  
      
  
----------------  
  
--select @sdtd as sdtd,@fdtd as fdtd  
     set @hfri=0  
       
     set @hflg=(CASE WHEN CONVERT(date,@sdtd)=CONVERT(date,@fdtd) Then 1 Else DATEDIFF(D,@sdtd,@fdtd)+1 End)  
       
     IF @hflg=1   
       Begin  
         
--select DateName(DW,@sdtd) ,@hflg as hflg  
  
        IF (DateName(DW,@sdtd) not in ('Sunday','Saturday') and (Select count(1) from TimeAttendance.dbo.Holiday_Master where convert(date,Hol_Date)=convert(date,@sdtd))=0)  
         Begin  
      
          set @holdmin=@holdmin+DATEDIFF(MINUTE,@sdtd,@fdtd)    
            
         End         
        Else   
         set @hfri=@hfri+1  
           
       End  
      
       
     IF @hflg>1  
      Begin  
        
--select DateName(DW,@sdtd) ,@hflg as hflg,@hflg2 as hflg2  
  
        While @hflg2<=@hflg  
         Begin  
             
           IF @hflg2=@hflg  
            Begin  
              
--select 'same',@hflg2 as hflg2,@hflg as hflg,@holdmin as holdmin ,@sdtd,@fdtd   
   
             IF (DateName(DW,@sdtd) not in ('Sunday','Saturday') and (Select count(1) from TimeAttendance.dbo.Holiday_Master where convert(date,Hol_Date)=convert(date,@sdtd))=0)  
              Begin  
               set @holdmin=@holdmin+DATEDIFF(MINUTE,@sdtd,@fdtd)  
               Set @hflg2=@hflg2+1   
--select 'same2',@hflg2,@holdmin,@sdtd,@fdtd                 
              End  
             
             Else  
              Begin  
                 
                set @holdmin=@holdmin+DATEDIFF(MINUTE,@sdtd,@fdtd)  
                set @hfri=@hfri+1  
                 
               Set @sdtd=DATEADD(D,1,@sdtd)  
               Set @hflg2=@hflg2+1  
                 
--select 'same3',@hflg2,@holdmin as holdmin,DateName(DW,@sdtd)  
  
              End  
               
              
            End  
              
           Else  
            Begin   
--select 'in loop1',@hflg2,@holdmin,DateName(DW,@sdtd)              
             IF (DateName(DW,@sdtd) not in ('Sunday','Saturday') and (Select count(1) from TimeAttendance.dbo.Holiday_Master where convert(date,Hol_Date)=convert(date,@sdtd))=0)  
              Begin  
                                         
               Set @holdmin=@holdmin+(6*60)                 
               Set @sdtd=DATEADD(D,1,@sdtd)  
               Set @hflg2=@hflg2+1  
--select 'in loop2',@hflg2,@holdmin,@sdtd                 
              End   
               
             Else  
              Begin  
                Set @holdmin=@holdmin+(6*60)  
                set @hfri=@hfri+1  
                   
               Set @sdtd=DATEADD(D,1,@sdtd)  
               Set @hflg2=@hflg2+1  
                 
  
--select 'holiday',@hflg2,DateName(DW,@sdtd),@holdmin                  
             
              End  
                
  
            End  
              
         end  
       End  
         
     
   set @hmin=0  
   set @hdaydiff=0  
  
     
   FETCH NEXT FROM WOCUSR_CALCDUE INTO @sdtd,@fdtd  
  
  END                       
  
  CLOSE WOCUSR_CALCDUE  
  DEALLOCATE  WOCUSR_CALCDUE          
-------------------  
    
   
    
    
IF @SLA_Day>0  
 Begin  
  Set @SLA_Hr=@SLA_Day * 6  
 End   
     
  
--select @sdtd as std,@fdtd as ftd ,@SLA_Hr as sla_hr,@holdmin as holdmin  
  
  
---- Add on-hold hours ----------  
Set @SLA_Hr=@SLA_Hr + (@holdmin/60.0)  
  
--Select @SLA_Hr,(@holdmin/60)  
  
  
IF @SLA_Hr>0  
 Begin  
   Set @FlgHrs=0  
   Set @Difftime=0  
   Set @AddHrs=0  
   set @FlgDays=0  
   Set @AddDays=0  
   Set @cnt=1  
   --SET @FlgDate=CONVERT(date,@WOCreateDtd)  
   SET @Ftime=CONVERT(time,@WOCreateDtd)  
   SET @AddHrs=@SLA_Hr  
  
------------- Set the Start date and time -----------------------------------  
set @DueDate=@WOCreateDtd  
  
     IF @Ftime between @WStime1 and @WFtime1  
      Begin  
       Set @Difftime=@Difftime+DATEDIFF(MINUTE,@WStime1,@Ftime)        
       Set @Difftime=1080-@Difftime  
       --Set @FlgHrs=@Difftime+(@AddHrs*60)+(@FlgHrs*60)  
           
      End  
     Else If @Ftime between @WStime2 and @WFtime2  
      Begin   
       Set @Difftime=@Difftime+DATEDIFF(MINUTE,@WStime2,@Ftime)  
       Set @Difftime=540-@Difftime  
       --Set @FlgHrs=@Difftime+(@AddHrs*60) +(@FlgHrs*60)  
      End  
   --select '2.1',@Difftime,@Ftime  
  
   Set @DueDate=DATEADD(MINUTE,@Difftime,@DueDate)  
   set @Ftime=CONVERT(time,@DueDate)  
     
      
-------------------------------------------------------------------------------  
   --Select @DueDate as duedate  
  
     
   IF @SLA_Hr>6  
    Begin  
     Set @FlgDays=@FlgDays+@SLA_Hr/6  
       
     --Set @FlgHrs=(@FlgDays *6) + (@FlgDays * 15)  
     Set @AddHrs=@SLA_Hr-(@FlgDays*6)  
  
--select @FlgDays as flgdays, @AddHrs as addrhs           
  
    End  
      
    set @hflg2=0  
    Set @tstdtd=@DueDate  
      
  
   While @cnt<=@FlgDays  
    Begin  
  
--select @cnt as cnt      
      IF (DateName(DW,@tstdtd) in ('Sunday','Saturday') or (Select count(1) from TimeAttendance.dbo.Holiday_Master where convert(date,Hol_Date)=convert(date,@tstdtd))>0)  
         Begin  
            
          Set @hflg2=@hflg2+1  
            
                
         End    
--select @tstdtd as 'tstdtd',@FlgDays  
        
      Set @tstdtd=DATEADD(D,1,@tstdtd)  
      set @cnt=@cnt+1  
        
             
    End  
  
--select @hflg2 as hflg2  
      
    IF DateName(DW,@tstdtd)  in ('Saturday')  
     Begin  
      Set @hflg2=@hflg2+2  
     End  
    Else IF DateName(DW,@tstdtd)  in ('Sunday')  
     Begin  
      Set @hflg2=@hflg2+1  
     End  
    Else IF (Select count(1) from TimeAttendance.dbo.Holiday_Master where convert(date,Hol_Date)=convert(date,@tstdtd))>0  
     Begin  
      Set @hflg2=@hflg2+1  
     End  
   
    --select @tstdtd,@hflg2 as hflg2,DateName(DW,@tstdtd) ,@cnt as cnt  
   
      
--    Set @DueDate=DATEADD(D,@FlgDays+@hflg2,@WOCreateDtd)  
      
    --Select '1',@DueDate  
  
    Set @DueDate=DATEADD(D,@FlgDays+@hflg2-@hfri,@DueDate)  
  
--select @WOCreateDtd as createdate,@DueDate as duedate,@FlgDays as flgdays, @AddHrs as addhrs  
      
  
     
     --IF @Ftime between @WStime1 and @WFtime1  
     -- Begin  
     --  Set @Difftime=@Difftime+DATEDIFF(MINUTE,@WStime1,@Ftime)  
        
  
     --  Set @Difftime=1080-@Difftime  
     --  Set @FlgHrs=@Difftime+(@AddHrs*60)+(@FlgHrs*60)  
           
     -- End  
     --Else If @Ftime between @WStime2 and @WFtime2  
     -- Begin   
     --  Set @Difftime=@Difftime+DATEDIFF(MINUTE,@WStime2,@Ftime)  
     --  Set @Difftime=360-@Difftime  
     --  Set @FlgHrs=@Difftime+(@AddHrs*60) +(@FlgHrs*60)  
     -- End  
       
--select @DueDate as duedate,@FlgHrs as flghrs,@Ftime as ftime,@WFtime2 as wfime2, @WStime1 as wstime1,@FlgHrs as flghrs  
     
   IF @AddHrs>0  
     
     begin        
       IF @Ftime between @WFtime2 and @WStime1  
        Begin  
         Set @Difftime=@Difftime+DATEDIFF(MINUTE,@Ftime,@WStime1)     
  
         Set @FlgHrs=@AddHrs*60 +(@FlgHrs*60)  
  
--select @FlgHrs as flghrs,@Difftime as difftime ,@WStime1 as wstime1,@Ftime as ftime          
  
         IF @FlgHrs<=@Difftime  
          Begin   
           Set @FlgHrs=@FlgHrs  
          End  
         Else  
          Begin  
          
           If @AddHrs=0  
            Begin  
             Set @FlgHrs=@FlgHrs--(@FlgHrs-@Difftime) +(1080 + @Difftime)  
            End  
           Else  
            Begin  
             Set @FlgHrs=(@FlgHrs-@Difftime) +(1080 + @Difftime)  
            End  
          End  
        End  
     End  
     
   Else if @AddHrs=0 and @Ftime between @WStime2 and @HFtime  
    Begin  
      
     Set @DueDate=DATEADD(MINUTE,-1080,@DueDate)   
       
    End  
  
  
--  Set @DueDate=DATEADD(MINUTE,@FlgHrs,@WOCreateDtd)   
  
  Set @DueDate=DATEADD(MINUTE,@FlgHrs,@DueDate)   
    
  --select @DueDate,@FlgHrs;  
  
  --Select @DueDate as duedate  
  
  --- to check ---------  
  -- set @tstdtd=@DueDate  
  ------------------------  
    
    
 End  
   
 --IF DateName(DW,@DueDate) in ('Sunday')  
 -- Begin  
 --  Set @DueDate=DATEADD(D,2,@DueDate)     
 --  --Set @DueDate=DATEADD(HOUR,@FlgDays*9,@DueDate)   
 -- End  
  
 -- Else If DateName(DW,@DueDate) in ('Saturday')  
 -- Begin  
 --  Set @DueDate=DATEADD(D,1,@DueDate)    
 --  --Set @DueDate=DATEADD(HOUR,@FlgDays*9,@DueDate)     
     
 -- End  
    
 -- While (Select COUNT(1) from TimeAttendance.dbo.Holiday_Master where convert(date,Hol_Date)=convert(date,@DueDate))>0  
 -- Begin  
 --  Set @DueDate=DATEADD(D,1,@DueDate)   
 --  --Set @DueDate=DATEADD(HOUR,@FlgDays*9,@DueDate)   
 -- End  
   
  While (Select COUNT(1) from TimeAttendance.dbo.Holiday_Master where convert(date,Hol_Date)=convert(date,@DueDate))>0 or DateName(DW,@DueDate) in ('Sunday','Saturday')  
  Begin  
   Set @DueDate=DATEADD(D,1,@DueDate)   
  End  
  
  
   -- Updating Due Date on Work Order Table ----------  
   -- Select @WOID as woid,@WOCreateDtd as CreationDtd,@SLA_Day as SLADay,@SLA_Hr as SLAHr,@DueDate as duedate,@FlgHrs as flghrs  
   --, @AddHrs as addhrs,@WFtime2 as wftime2, @WStime1 as wstime1,@Ftime as ftime,@Difftime as difftime,(@SLA_Day*1080) as daysmin,@holdmin as holdmin  
   --,@SLA_Day as sladay,@FlgDays as FlgDays  
   --,@tstdtd as tstdate,@tsthrs as tstHrs,@hflg as hflg  
   
 --return @DueDate ,@SLAID  
  
    update dbo.WorkOrder Set DUEBYTIME=@DueDate ,SLAID=@SLAID where WORKORDERID=@WOID and ISNULL(is_duedate_updated,0)=0  
   
END  
  
  
GO

-- Stored Procedure: sp_approval_manual_reminder
GO
CREATE Proc [dbo].[sp_approval_manual_reminder](@appslno bigint)
as  
Begin  
set nocount on

Update E Set is_send=0,scheduled_to=GETDATE(),Process_flag=null From SD_email_message E inner join WO_approvals A on (E.Approval_SLNO=A.SLNO) where Approval_SLNO is not null and Approval_SLNO=@appslno and Approval_status is null

Update A Set Reminder_count=ISNULL(Reminder_count,0)+1,Last_reminder_date=GETDATE() From SD_email_message E inner join WO_approvals A on (E.Approval_SLNO=A.SLNO) where Approval_SLNO is not null and Approval_SLNO=@appslno and Approval_status is null

End

GO

-- Stored Procedure: sp_change_request_attachments
GO

-- Exec sp_change_request_attachments 3, 'save','filetitle','filename',3,'2017-APR-24' 

 
CREATE PROCEDURE [dbo].[sp_change_request_attachments]
	@Id			    int = 0,
	@Action		    varchar(50),
	@FileTitle	    varchar(250)=null,
	@FileName	    varchar(200) = null,
	@RequesterId	int=0,
	@createdOn	    DateTime=null
AS
BEGIN
	 
	SET NOCOUNT ON;

    if(@Action = 'list')
		begin
		
		Declare @StrFilter as Varchar(max)=''
		if not (@Id = 0 or @Id is null) 
			set @StrFilter = @StrFilter + ' and a.CR_NO=' + convert(varchar,@Id)
	 	
 		Declare @StrQry as varchar(max) = 'Select ID,a.CR_NO, a.File_Title,
					a.File_Name,a.Added_By,a.Added_On, Temp.Emp_Name as Added_By_Name, ''~/CR_Attachments/'' + ltrim(str(CR_NO)) + ''/'' + File_Name as Full_path
			from Change_Request_Attachments a			 
			left join Technicians Tec on (Tec.TECHNICIANID =a.Added_By)
			left join dbo.EMPLOYEE_LIST Temp on (Tec.TECHNICIAN_EMPID =Temp.Emp_ID)				
		    where 1=1 '
			
			Exec (@StrQry + @StrFilter + ' order by Added_On desc')			
			
		end	
		
    if(@Action = 'save')
		begin
		  		
		    insert into Change_Request_Attachments (CR_NO,File_Title,
		    [File_Name],Added_By,Added_On) values (@Id,@FileTitle,@FileName,@RequesterId,@createdOn) 		
		     					
		
		end	
		
END









GO

-- Stored Procedure: sp_change_request_biz_approvers
GO









CREATE PROCEDURE [dbo].[sp_change_request_biz_approvers]
	@CR_NO			        int = 0, 
	@ACTION			        varchar(20) = 'list' 
	 
AS
BEGIN 
 
		  /* select * from  Change_Request_Biz_Approvers  where cr_no=@CR_NO */

	  select [rec_id]
      ,[cr_no]
      ,[member_id]
      ,[Emp_ID]
      ,[Emp_Name]
      ,[Emp_Email]
      ,[added_by]
      ,[added_on]
      ,case when [approval_status] IS NULL or [approval_status] = ''
            then 'pending'
            else [approval_status]
       end as [approval_status]        
      ,[actioned_on]
      ,[approver_comments]
       from  Change_Request_Biz_Approvers  where cr_no=@CR_NO
       		  
	 
end		
 
 







GO

-- Stored Procedure: sp_change_request_cab_members
GO







CREATE PROCEDURE [dbo].[sp_change_request_cab_members]
	@CR_NO			        int = 0, 
	@ACTION			        varchar(20) = 'list' 
	 
AS
BEGIN 
 
		   select * from Change_Request_CAB_Members where cr_no=@CR_NO
	 
end		
 
 





GO

-- Stored Procedure: sp_change_request_implementation_steps
GO

CREATE PROCEDURE [dbo].[sp_change_request_implementation_steps]
	@Id			int = 0,
	@Action		varchar(50) 
	 
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

    if(@Action = 'list')
		begin
		
		Declare @StrFilter as Varchar(max)=''
		if not (@Id = 0 or @Id is null) 
			set @StrFilter = @StrFilter + ' and P.request_id=' + convert(varchar,@Id)
		 
		Declare @StrQry as varchar(max) = '	 Select	p.REQUEST_ID, p.ID,
	            p.PLAN_DETAILS, p.completion_date, 
				E2.emp_name as ADDED_NAME,
				p.added_by ADDED_BY_ID, added_on 
				from Change_Request_Implementation_Steps p 
				inner join Requester q on p.added_by = q.RequesterId 
				left join dbo.EMPLOYEE_LIST E2 on (q.Emp_ID =E2.Emp_ID)'
			  
			 
				Exec (@StrQry + ' where 1=1 ' + @StrFilter + ' order by completion_date  ')			
			
			    
		end	
End


GO

-- Stored Procedure: sp_change_request_rb_plan
GO

CREATE PROCEDURE [dbo].[sp_change_request_rb_plan]
	@Id			int = 0,
	@Action		varchar(50),
	@RType		char(1) 	 
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

    if(@Action = 'list')
		begin
		
		Declare @StrFilter as Varchar(max)=''
		if not (@Id = 0 or @Id is null) 
			set @StrFilter = @StrFilter + ' and P.request_id=' + convert(varchar,@Id)
		if not (@RType = '' ) 
			set @StrFilter = @StrFilter + ' and p.RB_Type=''' + @RType + ''''
		
		Declare @StrQry as varchar(max) = '	 Select	p.REQUEST_ID, p.ID,
	            p.PLAN_DETAILS, p.PLAN_START_DATE, 
				p.plan_finish_date as PLAN_FINISH_DATE, p.PLAN_OWNER as PLAN_OWNER_ID,
				(E1.emp_name) as PLAN_OWNER_NAME,
				(E2.emp_name) as ADDED_NAME,
				p.added_by ADDED_BY_ID, added_on 
				from Change_Request_RB_Plan p 
				inner join Technicians r on p.PLAN_OWNER = r.TECHNICIANID
				left join dbo.EMPLOYEE_LIST E1 on (r.TECHNICIAN_EMPID =E1.Emp_ID)	
				inner join Requester q on p.added_by = q.RequesterId 
				left join dbo.EMPLOYEE_LIST E2 on (q.Emp_ID =E2.Emp_ID)
				'
			  
			 
				Exec (@StrQry + ' where 1=1 ' + @StrFilter + ' order by PLAN_START_DATE  ')			
			
			    
		end	
end


GO

-- Stored Procedure: sp_change_request_UAT_users
GO









CREATE PROCEDURE [dbo].[sp_change_request_UAT_users]
	@CR_NO			        int = 0, 
	@ACTION			        varchar(20) = 'list' 
	 
AS
BEGIN 
 
		   select * from Change_Request_UAT_Users where cr_no=@CR_NO
	 
end		
 
 







GO

-- Stored Procedure: sp_change_requests
GO

-- Exec sp_change_requests 5, 'details'
-- Exec sp_change_requests 0, 'action','act_owner','status','group','CRApprover','CR_Reviewer','Title'
-- Exec sp_change_requests 0, 'list',30,'','','','','' 
 

CREATE PROCEDURE [dbo].[sp_change_requests]
	@Id			int = 0,
	@Action		varchar(50),
	@Assigntoid	int =0,
	@CRStatus	varchar(100) = null,
	@Groupid	int =0,
	@CRApprover	int =0,
	@CRReviewer	int =0,	 
	@Title	    varchar(155) = null
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;
  
    if(@Action = 'list')
		begin
		
		Declare @StrFilter as Varchar(max)=''
		
		if  (@Id <> 0 and isnull(@Id,'')<>'') 
			set @StrFilter = @StrFilter + ' and w.CR_NO=' + convert(varchar,@Id)
		
		if  (@Assigntoid <> 0 and isnull(@Assigntoid,'')<>'') 
			set @StrFilter = @StrFilter + ' and w.created_tech_id=' + convert(varchar,@Assigntoid)		 		 
		
		if (@Groupid <> 0 and  isnull(@Groupid,'')<>'') 
			set @StrFilter = @StrFilter + ' and w.GROUP_ID=' + convert(varchar,@Groupid)			
		
		if (@CRApprover <> 0 and  isnull(@CRApprover,'')<>'') 
			set @StrFilter = @StrFilter + ' and w.CHANGE_APPROVER=' + convert(varchar,@CRApprover)		
		
		if (@CRReviewer <> 0 and  isnull(@CRReviewer,'')<>'') 
			set @StrFilter = @StrFilter + ' and w.CR_REVIEWER=' + convert(varchar,@CRReviewer)	  
		
		if (isnull(@Title,'')<>'') 
			set @StrFilter = @StrFilter + ' and w.SUBJECT like ''%' + 	@Title + '%'''
		
		if (isnull(@CRStatus,'')<>'') 
			set @StrFilter = @StrFilter + ' and w.cr_stage = ''' + 	@CRStatus + ''''
						
			        		
		Declare @StrQry as varchar(max) = 'Select	w.CR_NO, w.SUBJECT,
					w.REQUESTERID,(r.First_Name + '' '' + r.Last_Name) as REQUESTERNAME,Cont.telephone_number as Requester_Contact_number,Cont.Mobile_number as Requester_mobile_number,r.Email_Address as REQUESTER_EMAIL,
					r.Department as REQUESTER_Department,'''' REQUESTER_BU,r.Emp_ID as REQUESTER_Emp_ID,					
					(case when w.CR_STATUS IS null then  ''Unassigned'' else s.STATUSNAME end) as STATUSNAME,
					W.CREATEDBYID,(case when isnull(crby.First_Name,'''')<>'''' then (crby.First_Name + '' '' + crby.Last_Name) when convert(varchar,W.CREATEDBYID)=''0'' then ''System'' else convert(varchar,W.CREATEDBYID) end) as CREATEDBY_NAME,
					w.CREATEDTIME,p.PRIORITYNAME,GROUP_ID, TECHNICIANGROUPNAME,CR_Purpose,
					w.CURRENT_PROCESS, w.REQUIREMENT, w.CHANGE_APPROVER, Temp.Emp_Name as CHANGE_APPROVERNAME,
					w.PROPOSED_PROCESS,  w.IMPACT,ImpactDef.NAME Impact_DESCRIPTION, isnull(w.CR_STATUS,'''') STATUSID,w.URGENCY,Urdef.NAME URGENCY_DESCRIPTION , 
					w.PRIORITY, w.CATEGORY,cat.CATEGORYNAME,					 
					w.SUBCATEGORY,subcat.NAME As SUBCATEGORYNAME,
					w.ITEM,Item.NAME as ITEMNAME,w.TIMELINE,W.IMPLEMENTATION_STEPS,SD_TICKET_NO,
					isnull(w.cr_stage,''new'') CR_STAGE,
                    (case when w.CR_stage IS null or w.CR_stage=''new'' then ''Waiting for Approval'' 
                     when w.CR_stage = ''reviewer'' then ''Waiting for Review''
                     when w.CR_stage = ''Rejected'' then ''Rejected''
                     when w.CR_stage = ''cab'' then ''CAB Review''
                     when w.CR_stage = ''planning'' then ''Planning Stage''
                     when w.CR_stage = ''bizapproval'' then ''Business Approval''
                     when w.CR_stage = ''biz_rejected'' then ''Business - Rejected''
                     when w.CR_stage = ''UAT'' then ''UAT''
                     when w.CR_stage = ''production'' then ''Move to Production''
                     when w.CR_stage = ''Def_UAT_User'' then ''Define UAT Users''
                     when w.CR_stage = ''Def_Biz_User'' then ''Define Business Users''
                     when w.CR_stage = ''implement'' then ''Implementation Stage''
                     when w.CR_stage = ''completion'' then ''Completion Stage''
                     else ''Completed'' end) as cr_stage_name, 
                     
                    (case when w.CR_stage IS null or w.CR_stage=''new'' then change_approver 
                     when w.CR_stage = ''reviewer'' then  cr_reviewer
                     when w.CR_stage = ''Rejected'' then ''9999''
                     when w.CR_stage = ''cab'' then cr_reviewer
                     when w.CR_stage = ''planning'' and ORA_Tech_Required=''No'' then change_approver
                     when w.CR_stage = ''planning'' and ORA_Tech_Required=''Yes'' then Ora_Tech_Approver
                     when w.CR_stage = ''bizapproval'' then change_approver
                      when w.CR_stage = ''UAT'' then change_approver
                      when w.CR_stage = ''Def_UAT_User'' then change_approver
                      when w.CR_stage = ''Def_Biz_User'' then change_approver
                     when w.CR_stage = ''implement'' then Implementer_ID
                     when w.CR_stage = ''production'' then live_implementer
                     when w.CR_stage = ''completion'' then created_tech_id
                     else ''9999'' end) as cr_technician_id, 
                                          
                     cr_id as cr_type_id, cr_type.cr_type_name as CR_Type_Name
			from Change_Request w
			inner join Requester r on w.REQUESTERID = r.requesterid
			left join StatusDefinition s on w.CR_STATUS = s.STATUSID
			left join PriorityDefinition p on w.PRIORITY = p.PRIORITYID
			left join TechnicianGroupDefinition tgd on w.GROUP_ID = tgd.TECHNICIANGROUPID			
			left join [CategoryDefinition] cat on (cat.[CATEGORYID]=w.CATEGORY)
			left join SubCategoryDefinition subcat on (subcat.SUBCATEGORYID =w.SUBCATEGORY)						
			left join ItemDefinition Item on (Item.ITEMID=w.ITEM)
			left join Requester crby on (convert(varchar,crby.RequesterId)=convert(varchar,w.CREATEDBYID))			
			left join UrgencyDefinition Urdef on (Urdef.URGENCYID=W.URGENCY)
			left join Change_Request_Types cr_type on (cr_type.cr_id=w.cr_category)
			left join ImpactDefinition ImpactDef on (ImpactDef.IMPACTID=w.IMPACT)
			left join Requester appr on w.CHANGE_APPROVER = appr.requesterid	
			   						
			left join Technicians Tec on (Tec.TECHNICIANID = w.CHANGE_APPROVER)
			left join dbo.EMPLOYEE_LIST Temp on (Tec.TECHNICIAN_EMPID =Temp.Emp_ID)							
			left join dbo.EMPLOYEE_LIST Cont on (R.Emp_id=Cont.Emp_ID) where 1=1  
		  '
			
			Exec (@StrQry + @StrFilter + ' order by CR_NO desc')			
			 print (@StrQry + @StrFilter + ' order by CR_NO desc')
		end	
		
    if(@Action = 'details')
		begin
		
		Declare @Filter as Varchar(max)=''
		if not (@Id = 0 or @Id is null) 
			set @Filter = @Filter + ' and w.CR_NO=' + convert(varchar,@Id)
		if not (@Assigntoid = 0 or @Assigntoid is null) 
			set @Filter = @Filter + ' and w.CREATEDBYID=' + convert(varchar,@Assigntoid)		 		 
		
		Declare @SQry as varchar(max) = 'Select	w.CR_NO, w.SUBJECT,
					w.REQUESTERID,(r.First_Name + '' '' + r.Last_Name) as REQUESTERNAME,Cont.telephone_number as Requester_Contact_number,Cont.Mobile_number as Requester_mobile_number,r.Email_Address as REQUESTER_EMAIL,
					r.Department as REQUESTER_Department,'''' REQUESTER_BU,r.Emp_ID as REQUESTER_Emp_ID,					
					(case when w.CR_STATUS IS null then  ''Unassigned'' else s.STATUSNAME end) as STATUSNAME,
					W.CREATEDBYID,(case when isnull(crby.First_Name,'''')<>'''' then (crby.First_Name + '' '' + crby.Last_Name) when convert(varchar,W.CREATEDBYID)=''0'' then ''System'' else convert(varchar,W.CREATEDBYID) end) as CREATEDBY_NAME,
					w.CREATEDTIME,p.PRIORITYNAME,GROUP_ID, TECHNICIANGROUPNAME,CR_Purpose,
					w.CURRENT_PROCESS, w.REQUIREMENT, w.CHANGE_APPROVER, Temp.Emp_Name as CHANGE_APPROVERNAME,
					w.PROPOSED_PROCESS,  w.IMPACT,ImpactDef.NAME Impact_DESCRIPTION, isnull(w.CR_STATUS,'''') STATUSID,w.URGENCY,Urdef.NAME URGENCY_DESCRIPTION , 
					w.PRIORITY, w.CATEGORY,cat.CATEGORYNAME,					 
					w.SUBCATEGORY,subcat.NAME As SUBCATEGORYNAME,
					w.ITEM,Item.NAME as ITEMNAME,w.TIMELINE,W.IMPLEMENTATION_STEPS,SD_TICKET_NO,
					w.CR_Approval_Status,CR_Reviewer as CR_Reviewer_ID,CR_Approval_Comments,
     	   			w.CR_Approval_updated_on,revEmp.Emp_Name  as CR_Reviewer_name,
     	   		    w.CR_Type,replace(CONVERT(nvarchar(30),CAST(CAB_Meeting_Date AS Date),106),'' '',''-'') CAB_Meeting_Date, Reviewer_Comments, Review_updated_on, Review_updated_by,
     	   		    CAB_meeting_details, isnull(Business_Impact_1,'''') Business_Impact_1,isnull(Business_Impact_2,'''') Business_Impact_2,isnull(Business_Impact_3,'''') Business_Impact_3,
     	   		    isnull(Technical_Impact_1,'''') Technical_Impact_1,isnull(Technical_Impact_2,'''') Technical_Impact_2,isnull(Technical_Impact_3,'''') Technical_Impact_3,
     	   		    w.Implementer_ID, imTemp.Emp_Name as IMPLEMENTER_NAME, w.plan_updated_by,w.plan_updated_on,
     	   		    isnull(w.implementation_status,0) implementation_status,w.implementation_comments,w.impl_updated_on,
                    w.impl_updated_by, isnull(w.completion_status,0) completion_status , w.completion_comments, moved_to_live,moved_to_live_comments,
                    w.completion_updated_on,w.completion_updated_by,isnull(w.cr_stage,''new'')  cr_stage,
                    (case when w.CR_stage IS null or w.CR_stage=''new'' then ''Waiting for Approval'' 
                     when w.CR_stage = ''reviewer'' then ''Waiting for Review''
                     when w.CR_stage = ''Rejected'' then ''Rejected''
                     when w.CR_stage = ''planning'' then ''Planning Stage''
                     when w.CR_stage = ''production'' then ''Move to Production''                    
                     when w.CR_stage = ''completion'' then ''Completion Stage''                      
                     when w.CR_stage = ''cab'' then ''CAB Review''                     
                     when w.CR_stage = ''bizapproval'' then ''Business Approval''
                     when w.CR_stage = ''biz_rejected'' then ''Business - Rejected''
                     when w.CR_stage = ''UAT'' then ''UAT''
                     when w.CR_stage = ''Def_UAT_User'' then ''Define UAT Users''
                     when w.CR_stage = ''Def_Biz_User'' then ''Define Business Users''
                     when w.CR_stage = ''implement'' then ''Implementation Stage''
                     when w.CR_stage = ''completion'' then ''Completion Stage''
                                          
                     else ''Completed'' end) as cr_stage_name,
                     cr_id as cr_type_id, cr_type.cr_type_name as CR_Type_Name, 
                     Live_Implementer,LImpEmp.Emp_Name as Live_Implementer_Name,ORA_Tech_Required,
                     ORA_Tech_Approver,oraTechEmp.Emp_Name as ORA_Tech_Approver_Name,
                     Live_Implementer as PROD_User
                      
			from Change_Request w
			inner join Requester r on w.REQUESTERID = r.requesterid
			left join StatusDefinition s on w.CR_STATUS = s.STATUSID
			left join PriorityDefinition p on w.PRIORITY = p.PRIORITYID
			left join TechnicianGroupDefinition tgd on w.GROUP_ID = tgd.TECHNICIANGROUPID			
			left join [CategoryDefinition] cat on (cat.[CATEGORYID]=w.CATEGORY)
			left join SubCategoryDefinition subcat on (subcat.SUBCATEGORYID =w.SUBCATEGORY)						
			left join ItemDefinition Item on (Item.ITEMID=w.ITEM)
			left join Requester crby on (convert(varchar,crby.RequesterId)=convert(varchar,w.CREATEDBYID))			
			left join UrgencyDefinition Urdef on (Urdef.URGENCYID=W.URGENCY)
			left join ImpactDefinition ImpactDef on (ImpactDef.IMPACTID=w.IMPACT)
			left join Change_Request_Types cr_type on (cr_type.cr_id=w.cr_category)
			left join Requester appr on w.CHANGE_APPROVER = appr.requesterid	
			left join Technicians rev on (rev.TECHNICIANID =w.CR_Reviewer)
			left join dbo.EMPLOYEE_LIST revEmp on (rev.TECHNICIAN_EMPID =revEmp.Emp_ID)				
			left join Technicians Tec on (Tec.TECHNICIANID =w.CHANGE_APPROVER)
			left join dbo.EMPLOYEE_LIST Temp on (Tec.TECHNICIAN_EMPID =Temp.Emp_ID)							
			left join Technicians Impl on (Impl.TECHNICIANID =w.Implementer_ID)		    
			left join dbo.EMPLOYEE_LIST imTemp on (Impl.TECHNICIAN_EMPID =imTemp.Emp_ID)	
			left join Technicians oraT on (oraT.TECHNICIANID =w.ORA_Tech_Approver)	
			left join dbo.EMPLOYEE_LIST oraTechEmp on (oraT.TECHNICIAN_EMPID =oraTechEmp.Emp_ID)	
			
			left join Technicians LImp on (LImp.TECHNICIANID =w.Live_Implementer)		    
			left join dbo.EMPLOYEE_LIST LImpEmp on (LImp.TECHNICIAN_EMPID =LImpEmp.Emp_ID)	
								
			left join dbo.EMPLOYEE_LIST Cont on (R.Emp_id=Cont.EMp_id) where 1=1 '
			
			Exec (@SQry + @Filter + ' order by CREATEDTIME desc')			
		
			
		end	
		
    if(@Action = 'max')
		begin
		 
		Declare @MQry as varchar(max) = 'select max(CR_NO) Latest_ID  from Change_Request'
		Exec (@MQry)				
			
		end		
		
  if(@Action = 'User_Approval')
   		
	Declare @UQry as varchar(max) = '

 WITH YDataList AS (
        Select	w.CR_NO, w.SUBJECT,W.CREATEDTIME as CREATEDTIME,
		p.PRIORITYNAME,(r.First_Name + '' '' + r.Last_Name) as REQUESTERNAME,   
		w.REQUESTERID as member_id,	 
		(case when w.CR_stage IS null or w.CR_stage=''new'' then ''Waiting for Approval'' 
		when w.CR_stage = ''reviewer'' then ''Waiting for Review''
		when w.CR_stage = ''Rejected'' then ''Rejected''
		when w.CR_stage = ''cab'' then ''CAB Review''
		when w.CR_stage = ''planning'' then ''Planning Stage''
		when w.CR_stage = ''bizapproval'' then ''Business Approval''
		when w.CR_stage = ''UAT'' then ''UAT''
		when w.CR_stage = ''production'' then ''Move to Production''
		when w.CR_stage = ''Def_UAT_User'' then ''Define UAT Users''
		when w.CR_stage = ''Def_Biz_User'' then ''Define Business Users''
		when w.CR_stage = ''implement'' then ''Implementation Stage''
		when w.CR_stage = ''completion'' then ''Completion Stage''
		when w.CR_stage = ''biz_rejected'' then ''Business - Rejected''
		else ''Completed'' end) as cr_stage_name, 
		(case when w.CR_stage IS null or w.CR_stage=''new'' then change_approver 
		when w.CR_stage = ''reviewer'' then  cr_reviewer
		when w.CR_stage = ''Rejected'' then ''9999''
		when w.CR_stage = ''cab'' then cr_reviewer
		when w.CR_stage = ''planning'' and ORA_Tech_Required=''No'' then change_approver
		when w.CR_stage = ''planning'' and ORA_Tech_Required=''Yes'' then Ora_Tech_Approver
		when w.CR_stage = ''bizapproval'' then change_approver
		when w.CR_stage = ''UAT'' then change_approver
		when w.CR_stage = ''Def_UAT_User'' then change_approver
		when w.CR_stage = ''Def_Biz_User'' then change_approver
		when w.CR_stage = ''implement'' then Implementer_ID
		when w.CR_stage = ''production'' then live_implementer
		when w.CR_stage = ''completion'' then created_tech_id
		else ''9999'' end) as cr_technician_id                    
		from Change_Request w
		inner join Requester r on w.REQUESTERID = r.requesterid
		left join StatusDefinition s on w.CR_STATUS = s.STATUSID
		left join PriorityDefinition p on w.PRIORITY = p.PRIORITYID
		left join Requester crby on (convert(varchar,crby.RequesterId)=convert(varchar,w.CREATEDBYID))		
		left join Requester appr on w.CHANGE_APPROVER = appr.requesterid			   						
		left join Technicians Tec on (Tec.TECHNICIANID = w.CHANGE_APPROVER)
        where 1=1 and (CR_stage<>''Completed'' and CR_stage<>''Rejected''  and CR_stage<>''biz_rejected'')          
) select CR_NO,EM.emp_id,EM.Emp_Name, EM.Email as Emp_Email, SUBJECT, CREATEDTIME, 
  PRIORITYNAME, REQUESTERNAME, member_id, cr_stage_name, cr_technician_id  from YDataList Y
  left join Technicians REQ on (Y.cr_technician_id =REQ.TECHNICIANID)		
  left join dbo.EMPLOYEE_LIST EM on (REQ.TECHNICIAN_EMPID =EM.Emp_ID) 
  
  union all
  	
	 SELECT BIZ.cr_no, BIZ.Emp_ID, Emp_Name, Emp_Email, CR.SUBJECT, 
	    BIZ.added_on ''CREATEDTIME'',p.PRIORITYNAME,
		(REQ.First_Name + '' '' + REQ.Last_Name) as REQUESTERNAME,member_id,
		(case when CR.CR_stage IS null or CR.CR_stage=''new'' then ''Waiting for Approval''
		 when CR.CR_stage = ''reviewer'' then ''Waiting for Review''
		 when CR.CR_stage = ''Rejected'' then ''Rejected''
		 when CR.CR_stage = ''planning'' then ''Planning Stage''
		 when CR.CR_stage = ''production'' then ''Move to Production''                   
		 when CR.CR_stage = ''completion'' then ''Completion Stage''                      
		 when CR.CR_stage = ''cab'' then ''CAB Review''                     
		 when CR.CR_stage = ''bizapproval'' then ''Business Approval''
		 when CR.CR_stage = ''biz_rejected'' then ''Business - Rejected''
		 when CR.CR_stage = ''UAT'' then ''UAT''
		 when CR.CR_stage = ''Def_UAT_User'' then ''Define UAT Users''
		 when CR.CR_stage = ''Def_Biz_User'' then ''Define Business Users''
		 when CR.CR_stage = ''implement'' then ''Implementation Stage''
		 when CR.CR_stage = ''completion'' then ''Completion Stage''                                          
		 else ''Completed'' end) as cr_stage_name, 0 as cr_technician_id 
	  FROM Change_Request_Biz_Approvers BIZ
	  left join Change_Request CR on CR.cr_no=BIZ.cr_no  
	  left join PriorityDefinition p on CR.PRIORITY = p.PRIORITYID
	  inner join Requester REQ on CR.REQUESTERID = REQ.RequesterId
	  where ISNULL(approval_status,'''')=''''
	  
	  union all  
	  
	  SELECT BIZ.cr_no, BIZ.Emp_ID, Emp_Name, Emp_Email, CR.SUBJECT, BIZ.added_on ''CREATEDTIME'',
	  p.PRIORITYNAME, (REQ.First_Name + '' '' + REQ.Last_Name) as REQUESTERNAME,member_id,
		(case when CR.CR_stage IS null or CR.CR_stage=''new'' then ''Waiting for Approval'' 
		 when CR.CR_stage = ''reviewer'' then ''Waiting for Review''
		 when CR.CR_stage = ''Rejected'' then ''Rejected''
		 when CR.CR_stage = ''planning'' then ''Planning Stage''
		 when CR.CR_stage = ''production'' then ''Move to Production''                    
		 when CR.CR_stage = ''completion'' then ''Completion Stage''                      
		 when CR.CR_stage = ''cab'' then ''CAB Review''                     
		 when CR.CR_stage = ''bizapproval'' then ''Business Approval''
		 when CR.CR_stage = ''biz_rejected'' then ''Business - Rejected''
		 when CR.CR_stage = ''UAT'' then ''UAT''
		 when CR.CR_stage = ''Def_UAT_User'' then ''Define UAT Users''
		 when CR.CR_stage = ''Def_Biz_User'' then ''Define Business Users''
		 when CR.CR_stage = ''implement'' then ''Implementation Stage''
		 when CR.CR_stage = ''completion'' then ''Completion Stage''                                          
		 else ''Completed'' end) as cr_stage_name, 0 as cr_technician_id 
	  FROM dbo.Change_Request_UAT_Users BIZ
	  left join Change_Request CR on CR.cr_no=BIZ.cr_no  
	  left join PriorityDefinition p on CR.PRIORITY = p.PRIORITYID
	  inner join Requester REQ on CR.REQUESTERID = REQ.RequesterId
	  where ISNULL(uat_status,'''')=''''
	  order by 1 desc
 '	  
	 
	  Exec (@UQry)		
 	
  			
END





































GO

-- Stored Procedure: sp_create_change_request
GO













CREATE PROCEDURE [dbo].[sp_create_change_request]
	@CR_NO			        int = 0,
	@REQUESTERID			int = 0,
	@CREATEDBYID			int = 0,
	@CREATEDTIME			datetime = null,
	@IMPACTID				int = 0,
	@PRIORITYID				int = 0,
	@URGENCY				int = 0,
	@CATEGORY				int = 0,
	@SUBCATEGORY			int = 0,
	@ITEMID					int = 0,
	@GROUPID				int = 0,
	@CHANGE_APPROVER		int = 0,
	@SD_TICKET_NO			int = 0,	
	@TITLE					nvarchar(250) = null,
	@CURRENT_PROCESS		nvarchar(max) = null,
	@REQUIREMENT			nvarchar(max) = null,
	@PROPOSED_PROCESS		nvarchar(max) = null,
	@IMPLEMENTATION_STEPS	nvarchar(max) = null,
	@TIMELINE				nvarchar(max) = null,
	@CR_STATUS				varchar(20) = null,
	@CR_PURPOSE				nvarchar(max) = null,
	@CR_TYPE				int = 0,
	@CR_OWNER_TECHID	 	int = 0
AS
BEGIN 

   Declare @InsertedID int=0;
   
    if(@CR_NO = 0)
		begin
		  			insert into Change_Request(REQUESTERID,CREATEDBYID,CREATEDTIME,IMPACT,PRIORITY,URGENCY,CATEGORY,SUBCATEGORY,ITEM,GROUP_ID,CHANGE_APPROVER,SD_TICKET_NO,SUBJECT,CURRENT_PROCESS,REQUIREMENT,PROPOSED_PROCESS,IMPLEMENTATION_STEPS,TIMELINE,CR_STATUS,CR_STAGE,CR_PURPOSE,CR_CATEGORY,created_tech_id)  
		  			values(@REQUESTERID,@CREATEDBYID,@CREATEDTIME,@IMPACTID,@PRIORITYID,@URGENCY,@CATEGORY,@SUBCATEGORY,@ITEMID,@GROUPID,@CHANGE_APPROVER,@SD_TICKET_NO,@TITLE,@CURRENT_PROCESS,@REQUIREMENT,@PROPOSED_PROCESS,@IMPLEMENTATION_STEPS,@TIMELINE,@CR_STATUS,'new',@CR_PURPOSE,@CR_TYPE,@CR_OWNER_TECHID) ;
		  			 
		  			SELECT @InsertedID = SCOPE_IDENTITY()
		  			 
		  			/* Sending mail to the creator & approver */
		  			exec sp_send_change_request_alert @InsertedID, 'Change_Request_Ack_Email'
		  		 	exec sp_send_change_request_alert @InsertedID, 'Change_Request_approval'  
		  			
		end
	else
		begin
			update	Change_Request
			set		REQUESTERID = @REQUESTERID,
					CREATEDBYID = @CREATEDBYID,
					IMPACT = @IMPACTID,
					PRIORITY = @PRIORITYID,
					URGENCY = @URGENCY,
					CATEGORY = @CATEGORY,
					SUBCATEGORY = @SUBCATEGORY,
					ITEM = @ITEMID,
					GROUP_ID = @GROUPID,
					CHANGE_APPROVER = @CHANGE_APPROVER,
					SD_TICKET_NO = @SD_TICKET_NO,
					[SUBJECT] = @TITLE,
					CURRENT_PROCESS = @CURRENT_PROCESS,
					REQUIREMENT = @REQUIREMENT,				 
					PROPOSED_PROCESS = @PROPOSED_PROCESS,					 
					IMPLEMENTATION_STEPS = @IMPLEMENTATION_STEPS,
					TIMELINE = @TIMELINE,
					CR_STATUS = @CR_STATUS,
					CR_PURPOSE = @CR_PURPOSE,
					CR_CATEGORY = @CR_TYPE,
					CR_STAGE = 'new'
			where	CR_NO = @CR_NO;
			
			/* Sending mail to approver */
		    exec sp_send_change_request_alert @CR_NO, 'Change_Request_approval'  
			
		End
		
	 
		
END














GO

-- Stored Procedure: sp_create_change_request_implementation_steps
GO








CREATE PROCEDURE [dbo].[sp_create_change_request_implementation_steps]
	@CR_NO			        int = 0, 
	@TASK_DETAILS			nvarchar(max) = null,
	@COMPLETION_DATE    	date = null,	 
	@CREATEDBYID			int = 0,
	@CREATEDTIME			datetime = null 	
	 
AS
BEGIN 
 
		  	 insert into Change_Request_Implementation_Steps(plan_details,completion_date, added_by,added_on,request_id) 
		     values(@TASK_DETAILS,@COMPLETION_DATE, @CREATEDBYID,@CREATEDTIME,@CR_NO )
	 
end		
 
 






GO

-- Stored Procedure: sp_create_change_request_rb_plan
GO






CREATE PROCEDURE [dbo].[sp_create_change_request_rb_plan]
	@CR_NO			        int = 0, 
	@TASK_DETAILS			nvarchar(max) = null,
	@PLANSTART_DATE			datetime = null,
	@PLANFINISH_DATE	 	datetime = null,
	@PLAN_OWNER				int = 0,	
	@RB_TYPE				char(1) = null,
	@CREATEDBYID			int = 0,
	@CREATEDTIME			datetime = null 	
	 
AS
BEGIN 
 
		  	 insert into Change_Request_RB_Plan(plan_details,plan_start_date,plan_finish_date,plan_owner,added_by,added_on,RB_Type,request_id) 
		     values(@TASK_DETAILS,@PLANSTART_DATE,@PLANFINISH_DATE,@PLAN_OWNER,@CREATEDBYID,@CREATEDTIME,@RB_TYPE,@CR_NO )
	 
end		
 
 




GO

-- Stored Procedure: sp_Create_KnowledgeIssue
GO

Create PROCEDURE [dbo].[sp_Create_KnowledgeIssue]
(
@ID INT,
@TITLE VARCHAR(100),
@DESCRIPTION VARCHAR(MAX),
@SOLUTIONTYPE VARCHAR(50),
@KEYWORDS VARCHAR(250),
@CREATEDBY	VARCHAR(50),
@RETID INT OUTPUT
)

AS
BEGIN
	IF(@ID=0)
		BEGIN
			INSERT INTO Knowledge_Issues(title,description,solution_type,keywords,created_by,created_on)
			VALUES(@TITLE,@DESCRIPTION,@SOLUTIONTYPE,@KEYWORDS,@CREATEDBY,GETDATE())
			
			SET @RETID=@@IDENTITY
		END
	ELSE IF(@ID>0)
		BEGIN	
			UPDATE Knowledge_Issues SET title=@TITLE,description=@DESCRIPTION,solution_type=@SOLUTIONTYPE,
			keywords=@KEYWORDS,modified_by=@CREATEDBY,modified_on=GETDATE()
			WHERE ID=@ID
			
			SET @RETID=@ID
		END
END


GO

-- Stored Procedure: sp_create_request
GO
-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[sp_create_request]
	@WORKORDERID			int = 0,
	@REQUESTERID			int = 0,
	@CREATEDBYID			int = 0,
	@CREATEDTIME			datetime = null,
	@RESPONDEDTIME			datetime = null,
	@DUEBYTIME				datetime = null,
	@COMPLETEDTIME			datetime = null,
	@TIMESPENTONREQ			int = 0,
	@TITLE					nvarchar(250) = null,
	@DESCRIPTION			nvarchar(max) = null,
	@AUTOCLOSETIME			datetime = null,
	@ISPARENT				bit = 0,
	@FR_DUETIME				datetime = null,
	@RESOLVEDTIME			datetime = null,
	@REQUESTTYPEID			int = 0,
	@IMPACTID				int = 0,
	@URGENCYID				int = 0,
	@PRIORITYID				int = 0,
	@STATUSID				int = 0,
	@MODEID					int = 0,
	@ISSUECATEGORYID		int = 0,
	@SLAID					int = 0,
	@SITEID					int = 0,
	@CATEGORYID				int = 0,
	@SUBCATEGORYID			int = 0,
	@ITEMID					int = 0,
	@TECHNICIANGROUPID		int = 0,
	@TECHNICIANID			int = 0,
	@ServiceCategoryID		int = 0,
	@UsersupportlocationID	int = 0,
	@ProjectID				int = 0,
	@Contact_number			varchar(20) = null,
	@Resolution				nvarchar(max) = null,
	@Reason_for_update		nvarchar(50) = null,
	@Attachment				nvarchar(250) = null,
	@Action					varchar(20),
	@Updateby				varchar(100),
	@sc_templateid				int = 0,
	@Onhold_Reason			nvarchar(max) = null
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;
	Declare @oldtechnicianid as int=0
	Select  @oldtechnicianid=isnull(TechnicianID,0) from Workorder where WORKORDERID = @WORKORDERID;
	

    if(@WORKORDERID = 0)
		begin
			insert into WorkOrder
								(
									REQUESTERID
									,CREATEDBYID
									,CREATEDTIME
									,RESPONDEDTIME
									,COMPLETEDTIME
									,TIMESPENTONREQ
									,TITLE
									,DESCRIPTION
									,AUTOCLOSETIME
									,ISPARENT
									,FR_DUETIME
									,RESOLVEDTIME
									,REQUESTTYPEID
									,IMPACTID
									,URGENCYID
									,PRIORITYID
									,STATUSID
									,MODEID
									,ISSUECATEGORYID
									,SLAID
									,SITEID
									,CATEGORYID
									,SUBCATEGORYID
									,ITEMID
									,TECHNICIANGROUPID
									,TECHNICIANID
									,ServiceCategoryID
									,UsersupportlocationID
									,ProjectID
									,Contact_number
									,Resolution
									,Reason_for_update
									,Attachment
									,TemplateID
									,On_Hold_Reason
								)
					values
								(
									@REQUESTERID
									,@CREATEDBYID
									,getdate()
									,@RESPONDEDTIME
									,@COMPLETEDTIME
									,@TIMESPENTONREQ
									,@TITLE
									,@DESCRIPTION
									,@AUTOCLOSETIME
									,@ISPARENT
									,@FR_DUETIME
									,@RESOLVEDTIME
									,@REQUESTTYPEID
									,@IMPACTID
									,@URGENCYID
									,@PRIORITYID
									,(case when @STATUSID =-1 then null else @STATUSID  end)
									,@MODEID
									,@ISSUECATEGORYID
									,@SLAID
									,@SITEID
									,@CATEGORYID
									,@SUBCATEGORYID
									,@ITEMID
									,@TECHNICIANGROUPID
									,@TECHNICIANID
									,@ServiceCategoryID
									,@UsersupportlocationID
									,@ProjectID
									,@Contact_number
									,@Resolution
									,@Reason_for_update
									,@Attachment
									,@sc_templateid
									, @Onhold_Reason
								);
		end
	else
		begin
			update	WorkOrder
			set		REQUESTERID = @REQUESTERID,
					RESPONDEDTIME = @RESPONDEDTIME,
					--DUEBYTIME = @DUEBYTIME,
					COMPLETEDTIME = @COMPLETEDTIME,
					TIMESPENTONREQ = @TIMESPENTONREQ,
					TITLE = @TITLE,
					DESCRIPTION = @DESCRIPTION,
					AUTOCLOSETIME = @AUTOCLOSETIME,
					ISPARENT = @ISPARENT,
					FR_DUETIME = @FR_DUETIME,
					RESOLVEDTIME = @RESOLVEDTIME,
					REQUESTTYPEID = @REQUESTTYPEID,
					IMPACTID = @IMPACTID,
					URGENCYID = @URGENCYID,
					PRIORITYID = @PRIORITYID,
					STATUSID = 
					(Case when isnull(@TECHNICIANID,0)<>0 and (case when @STATUSID =-1 then null else @STATUSID  end) is null then 1
							   else (case when @STATUSID =-1 then null else @STATUSID end) end),
					MODEID = @MODEID,
					ISSUECATEGORYID = @ISSUECATEGORYID,
					SLAID = (case when isnull(@SLAID,0)=0 then SLAID else @SLAID end),
					SITEID = @SITEID,
					CATEGORYID = @CATEGORYID,
					SUBCATEGORYID = @SUBCATEGORYID,
					ITEMID = @ITEMID,
					TECHNICIANGROUPID = @TECHNICIANGROUPID,
					TECHNICIANID = @TECHNICIANID,
					ServiceCategoryID = @ServiceCategoryID,
					UsersupportlocationID = @UsersupportlocationID,
					ProjectID = @ProjectID,
					Contact_number = @Contact_number,
					Resolution = @Resolution,
					Reason_for_update = @Reason_for_update,
					Attachment = (case when @Attachment is not null then @Attachment else Attachment end),
					TemplateID = @sc_templateid,
					On_Hold_Reason = @Onhold_Reason,
					Modify_by= @Updateby
			where	WORKORDERID = @WORKORDERID;
		End
		
		Exec p_CalcDueDate @WORKORDERID
				
		
		--if @TECHNICIANID <> @oldtechnicianid
		--exec Sp_send_assigned_emailalert @WORKORDERID
		
END




GO

-- Stored Procedure: Sp_create_WO_from_email
GO

CREATE Proc [dbo].[Sp_create_WO_from_email]
As 
Begin 
set nocount on

		--drop table #tfetch 

		Select E.* 
		into #tfetch 
		from [EWS_received_emails] E where Is_ticket_created=0 
		and Email_from not in (Select Blocked_email from SD_blocked_Emails_to_create_WO)
		and Email_subject not like '%Automatic reply%'
		and Email_subject not like '%Auto reply%'
		and Email_subject not like '%OUT OF THE OFFICE%'
		and Email_subject not like '%OUT OF OFFICE%'
		and Email_subject not like '%Your Finance Support request has been logged with request ID,Your Finance Support Request with ID%'
		and not exists (Select e1.SLNO from [EWS_received_emails] e1 where e1.message_ews_id=e.message_ews_id 
		and e.Email_from=e1.Email_from and E.Email_received_on=E1.Email_received_on and e.Email_subject=e1.Email_subject
		and e.SLNO<>e1.SLNO
		and isnull(e1.Is_ticket_created,0)=1 and e.message_ews_id is not null and e1.message_ews_id is not null)
		
		--drop table #temp_dup_email

		----------------------------------------------
		Select message_ews_id,Email_from,Email_received_on,Email_subject,min(SLNO) min_SLNO into #temp_dup_email from #tfetch where message_ews_id is not null 
		Group by message_ews_id,Email_from,Email_received_on,Email_subject having COUNT(*)>1

		--drop table #t1 

		Select * into #t1 from (
			Select * from #tfetch t where not exists (Select isnull(message_ews_id,'') from #temp_dup_email t1 where t.message_ews_id=t1.message_ews_id and t.Email_from=t1.Email_from and t.Email_received_on=t1.Email_received_on and t.Email_subject=t1.Email_subject)
				Union all
			Select * from #tfetch t where exists (Select isnull(message_ews_id,'') from #temp_dup_email t1 where t.message_ews_id=t1.message_ews_id and t.Email_from=t1.Email_from and t.Email_received_on=t1.Email_received_on and t.Email_subject=t1.Email_subject and t1.min_SLNO=t.slno)
		) tbl
		----------------------------------------------

		--drop table #t2 

		Select dbo.Find_requestid_from_subject(T.Email_subject) as Req_subject,T.* into #t2 from #t1 T inner join Workorder W on (Convert(varchar,dbo.Find_requestid_from_subject(T.Email_subject))=Convert(varchar,W.WORKORDERID))
		where Email_subject like '%##%##%'

		Update R set Is_ticket_created=1 from #t1 T Left join [EWS_received_emails] R on (T.SLNO=R.SLNO) where R.Is_ticket_created=0


		Delete T1 from #t1 T1 inner join #t2 T2 on (T1.slno=T2.slno)

		-------------Replace base tag--------------------
		Update #t1 set Email_body=REPLACE(Email_body,SUBSTRING(Email_body,CHARINDEX('<base href="file:///',Email_body),CHARINDEX('.HTML">',Email_body,CHARINDEX('<base href="file:///',Email_body))-CHARINDEX('<base href="file:///',Email_body)+7),'') from #t1 where CHARINDEX('<base href="file:///',Email_body)>0

		Update #t1 set Email_body=REPLACE(Email_body,'<base href="https://slb001.sharepoint.com/sites/dropfile">','') from #t1 where CHARINDEX('<base href="https://slb001.sharepoint.com/sites/dropfile">',Email_body)>0 
		
		Update #t1 set Email_body= dbo.remove_head_and_imgs(Email_body) where (DATALENGTH(Email_body)/1000000.0)>10
		
		-------------End replace base tag--------------------
		
			insert into Ext_Requester (First_Name,Last_Name,Ad_user,Logon_Name,Email_Address,Account_Status)
			Select 
			substring(T.Email_from,1,charindex('@',T.Email_from,1)-1) First_Name,'' Last_Name,substring(T.Email_from,1,charindex('@',T.Email_from,1)-1) Ad_user,
			T.Email_from,T.Email_from,'Enabled'
			from #t1 T 
			Left join Requester R on (T.Email_from=R.Email_Address) where R.RequesterId is null

		----------------------------------
		Insert into [WorkOrder] ([REQUESTERID],[CREATEDBYID],[CREATEDTIME],[RESPONDEDTIME],[DUEBYTIME],[COMPLETEDTIME],[TIMESPENTONREQ],
								 [TITLE],[DESCRIPTION],[AUTOCLOSETIME],[ISPARENT],[FR_DUETIME],
								 [RESOLVEDTIME],[REQUESTTYPEID],[IMPACTID],[URGENCYID],[PRIORITYID],[STATUSID],[MODEID],[ISSUECATEGORYID],
								 [SLAID],[SITEID],[CATEGORYID],[SUBCATEGORYID],[ITEMID],[TECHNICIANGROUPID],[TECHNICIANID],[ServiceCategoryID],[UsersupportlocationID],[ProjectID],[Contact_number],[Resolution],[Reason_for_update],[Attachment],Email_requestid,is_unread)

		Select R.RequesterId [REQUESTERID],'System' [CREATEDBYID],GETDATE() [CREATEDTIME],null [RESPONDEDTIME],null [DUEBYTIME],null [COMPLETEDTIME],null [TIMESPENTONREQ],
		replace(replace(replace(T.Email_Subject,'>',''),'<',''),'&',' ') as [TITLE],T.Email_body [DESCRIPTION],null [AUTOCLOSETIME],0 [ISPARENT],null [FR_DUETIME],
		null [RESOLVEDTIME],(Select top 1 REQUESTTYPEID from RequestTypeDefinition where NAME='Service Request') as [REQUESTTYPEID],
		null [IMPACTID],null [URGENCYID],2 as [PRIORITYID],null [STATUSID],1 [MODEID],null [ISSUECATEGORYID],
		isnull((Select top 1 Default_SLA from SD_controlfile),0) [SLAID],null [SITEID],null [CATEGORYID],null [SUBCATEGORYID],null [ITEMID],null [TECHNICIANGROUPID],
		null [TECHNICIANID],null [ServiceCategoryID],null [UsersupportlocationID],null [ProjectID],null [Contact_number],null [Resolution],
		null [Reason_for_update],null [Attachment],T.SLNO,1
		from #t1 T 
		Left join Requester R on (T.Email_from=R.Email_Address) where R.RequesterId is not null
		and exists (Select SLNO from EWS_received_toaddress ET where  ET.HSLNO=T.SLNO and TO_CC='TO' 
			and Email_add in (Select top 1 isnull(Email_id,'') from SD_controlfile))



--------------------------------------------------------------------
		DECLARE @WOID Bigint
		DECLARE WOCREATE CURSOR FOR  Select w.WORKORDERID from #t1 t inner join [WorkOrder] w on (w.Email_requestid=t.SLNO)  
		OPEN WOCREATE
		FETCH NEXT FROM WOCREATE INTO @WOID
		WHILE @@FETCH_STATUS =0 
		BEGIN

		   Exec p_CalcDueDate @WOID 
		   Exec [Sp_send_newreq_emailalert] @WOID 
		   Exec Sp_send_requesterack_email @WOID 
   
		FETCH NEXT FROM WOCREATE INTO @WOID
		END                     
		CLOSE WOCREATE
		DEALLOCATE  WOCREATE   


------ For reply -------
------------------------------------------------------------------------------------------------------
		insert into WO_Conversation(WOID,Conv_To,Conv_CC,Conv_Title,Description,Created_By,Created_On,recieved_emailid)
		Select Req_subject,Dbo.Fun_get_email_liststring(SLNO,'TO') To_users,Dbo.Fun_get_email_liststring(SLNO,'CC') as CC_users,
			   Email_subject,Email_body,substring(Email_from,0,charindex('@',Email_from)) ,GETDATE(),SLNO from #t2 

		insert into WO_Conversation_Attachment (WoId,Conversation_Id,Attachment_Path,Original_Path)
		Select Req_subject,WC.Id,ATTACHMENTPATH,ATTACHMENTNAME from #t2 T 
				inner join WO_Conversation WC on (T.SLNO=WC.recieved_emailid)
				inner join SDeskAttachment SDA on (SDA.Email_id=T.SLNO)
				where isnull(isInline,0)<>1

------------------------------------------------------------------------------------------------------

------------------------------------------------------------------------------------------------------
		Declare @slno as bigint
		DECLARE WOCREATE CURSOR FOR  
		Select Distinct Req_subject,SLNO from #t2 
		OPEN WOCREATE
		FETCH NEXT FROM WOCREATE INTO @WOID,@slno
		WHILE @@FETCH_STATUS =0 
		BEGIN

		   Exec [Sp_send_request_append_reply] @WOID,@slno
   
		FETCH NEXT FROM WOCREATE INTO @WOID,@slno
		END                     
		CLOSE WOCREATE
		DEALLOCATE  WOCREATE   
------------------------------------------------------------------------------------------------------


------ For Requester reply -------
------------------------------------------------------------------------------------------------------
		DECLARE WOCREATE CURSOR FOR  
		Select W.WORKORDERID,W.REQUESTERID,T.Email_from,T.SLNO Email_slno from #t2 T 
			inner join Workorder W on (dbo.Find_requestid_from_subject(T.Email_subject)=W.WORKORDERID) 
			Inner join Requester R on (R.Email_Address=T.Email_from)
		where W.REQUESTERID=R.RequesterId and STATUSID=4 and WO_Close_mode is null

		Declare @Requesterid bigint,@Emailfrom varchar(200),@EmailSLNO bigint
		OPEN WOCREATE
		FETCH NEXT FROM WOCREATE INTO @WOID,@Requesterid,@Emailfrom,@EmailSLNO
		WHILE @@FETCH_STATUS =0 
		BEGIN

		   Update Workorder Set STATUSID=2,Modify_by='system',Modify_on=GETDATE() where WORKORDERID=@WOID
   
		   insert into Wo_reopen_history (WOID,REQUESTERID,Email_from,EmailSLNO,reopened_on)
		   Select @WOID,@Requesterid,@Emailfrom,@EmailSLNO,GETDATE()
   
		   Exec p_CalcDueDate @WOID 
		   Exec [Sp_send_reopened_alert] @WOID 
   
		FETCH NEXT FROM WOCREATE INTO @WOID,@Requesterid,@Emailfrom,@EmailSLNO
		END                     
		CLOSE WOCREATE
		DEALLOCATE  WOCREATE   
------------------------------------------------------------------------------------------------------



------ For Requester A-------
------------------------------------------------------------------------------------------------------
		DECLARE WOCREATE CURSOR FOR  
		Select W.WORKORDERID,W.REQUESTERID,T.Email_from,T.SLNO Email_slno from #t2 T 
			inner join Workorder W on (dbo.Find_requestid_from_subject(T.Email_subject)=W.WORKORDERID) 
			Inner join Requester R on (R.Email_Address=T.Email_from)
		where W.REQUESTERID=R.RequesterId and STATUSID=2 and WO_Close_mode is null
		and W.On_Hold_Reason='UserAction_pending'

		OPEN WOCREATE
		FETCH NEXT FROM WOCREATE INTO @WOID,@Requesterid,@Emailfrom,@EmailSLNO
		WHILE @@FETCH_STATUS =0 
		BEGIN

		   Update Workorder Set STATUSID=1,Modify_by='system',Modify_on=GETDATE() where WORKORDERID=@WOID
   
		   Exec p_CalcDueDate @WOID 
		   --Exec [Sp_send_request_append_reply] @WOID,@EmailSLNO
   
		FETCH NEXT FROM WOCREATE INTO @WOID,@Requesterid,@Emailfrom,@EmailSLNO
		END                     
		CLOSE WOCREATE
		DEALLOCATE  WOCREATE   
------------------------------------------------------------------------------------------------------


End







GO

-- Stored Procedure: sp_Delete_KnowledgeIssue
GO

CREATE PROCEDURE [dbo].[sp_Delete_KnowledgeIssue]

@ID INT

AS
BEGIN

	DELETE FROM Knowledge_Issues WHERE ID=@ID
END

GO

-- Stored Procedure: sp_display_user_feedback_lc
GO


-- Create index indx_createdate_wo on WorkOrder (CREATEDTIME)
-- Exec sp_display_user_feedback_lc 'summary'
-- sp_display_user_feedback_lc 'Detail','unhappy'

CREATE proc [dbo].[sp_display_user_feedback_lc](@strtyp as varchar(100),@rating varchar(20)='')
as
Begin

if @strtyp='summary'
begin 
		Select User_survey_rating as User_survey_rating,COUNT(WORKORDERID) Cnt_ratings from (
		SELECT w.WORKORDERID, w.TITLE, r.First_Name + ' ' + r.Last_Name AS REQUESTERNAME,r.Department AS REQUESTER_Department, w.DUEBYTIME AS DueDate,
							   isnull(w.RESOLVEDTIME,W.AUTOCLOSETIME) RESOLVEDTIME,
							   w.User_survey_rating,w.User_survey_comments,Temp.Emp_Name TECHNICIAN_Empname,tec.TECHNICIAN_EMPID
		FROM  dbo.WorkOrder AS w (nolock)
							  INNER JOIN
							  dbo.Requester AS r (nolock) ON w.REQUESTERID = r.RequesterId LEFT OUTER JOIN
							  dbo.Technicians AS Tec (nolock) ON Tec.TECHNICIANID = w.TECHNICIANID LEFT OUTER JOIN
							  dbo.EMPLOYEE_LIST AS Temp (nolock) ON Tec.TECHNICIAN_EMPID = Temp.Emp_ID 
		where isnull(w.User_survey_rating,'')<>'' 
		--and isnull(User_survey_comments,'')<>'Updated by System' 
		and year(AUTOCLOSETIME)=YEAR(getdate())
		) tbl Group by User_survey_rating
		Order by COUNT(WORKORDERID) desc
End
else if @strtyp='detail'
begin 
	
		SELECT w.WORKORDERID, w.TITLE, r.First_Name + ' ' + r.Last_Name AS REQUESTERNAME,r.Department AS REQUESTER_Department, replace(CONVERT(varchar,w.DUEBYTIME,106),' ','-') + ' ' +  left(CONVERT(varchar,w.DUEBYTIME,108),5)  AS DueDate,
							   replace(CONVERT(varchar, isnull(w.RESOLVEDTIME,W.AUTOCLOSETIME),106),' ','-') + ' ' +  left(CONVERT(varchar, isnull(w.RESOLVEDTIME,W.AUTOCLOSETIME),108),5)  RESOLVEDTIME,w.User_survey_rating,w.User_survey_comments,Temp.Emp_Name TECHNICIAN_Empname,tec.TECHNICIAN_EMPID
							   ,TL.Team_Lead
		FROM  dbo.WorkOrder AS w  (nolock)
							  INNER JOIN
							  dbo.Requester AS r (nolock) ON w.REQUESTERID = r.RequesterId LEFT OUTER JOIN
							  dbo.Technicians AS Tec (nolock) ON Tec.TECHNICIANID = w.TECHNICIANID LEFT OUTER JOIN
							  dbo.EMPLOYEE_LIST AS Temp (nolock) ON Tec.TECHNICIAN_EMPID = Temp.Emp_ID 
							  LEFT OUTER JOIN (Select Distinct EmpID,Team_Lead from Team_master) AS TL ON TL.EmpID = Temp.Emp_ID
		where isnull(w.User_survey_rating,'')<>'' and isnull(w.User_survey_rating,'')=@rating 
		--and isnull(User_survey_comments,'')<>'Updated by System' 
		and year(AUTOCLOSETIME)=YEAR(getdate())
		order by isnull(w.RESOLVEDTIME,W.AUTOCLOSETIME) desc
End
End 




GO

-- Stored Procedure: sp_display_user_feedback_lc1
GO

--Select convert(date,dateadd(day,-7,GETDATE()))

-- Create index indx_createdate_wo on WorkOrder (CREATEDTIME)  

-- Exec sp_display_user_feedback_lc1 'summary'  
-- Exec sp_display_user_feedback_lc1 'Detail','unhappy'  
-- Exec sp_display_user_feedback_lc1 'teamlead','unhappy','',''
-- Exec sp_display_user_feedback_lc1 'technician','unhappy','','0012045'

CREATE proc [dbo].[sp_display_user_feedback_lc1](@strtyp as varchar(100),@rating varchar(20)='',@technicianid bigint=0,@teamleadempid varchar(20)='')  
as  
Begin  

	if @strtyp='summary'  
	begin   
		  
		  Select User_survey_rating as User_survey_rating,COUNT(WORKORDERID) Cnt_ratings from (  
		  SELECT w.WORKORDERID, w.TITLE, r.First_Name + ' ' + r.Last_Name AS REQUESTERNAME,r.Department AS REQUESTER_Department, w.DUEBYTIME AS DueDate,  
				  isnull(w.RESOLVEDTIME,W.AUTOCLOSETIME) RESOLVEDTIME,  
				  w.User_survey_rating,w.User_survey_comments,Temp.Emp_Name TECHNICIAN_Empname,tec.TECHNICIAN_EMPID  
		  FROM  dbo.WorkOrder AS w (nolock)  
				 INNER JOIN dbo.Requester AS r (nolock) ON w.REQUESTERID = r.RequesterId 
				 LEFT OUTER JOIN dbo.Technicians AS Tec (nolock) ON Tec.TECHNICIANID = w.TECHNICIANID 
				 LEFT OUTER JOIN dbo.EMPLOYEE_LIST AS Temp (nolock) ON Tec.TECHNICIAN_EMPID = Temp.Emp_ID   
		  where isnull(w.User_survey_rating,'')<>''   
		  --and isnull(User_survey_comments,'')<>'Updated by System'   
		  and year(AUTOCLOSETIME)=YEAR(getdate())  
		  ) tbl Group by User_survey_rating  
		  Order by COUNT(WORKORDERID) desc  
		  
	End  
	Else if @strtyp='detail'  
	begin   
		   
		  SELECT w.WORKORDERID, w.TITLE, r.First_Name + ' ' + r.Last_Name AS REQUESTERNAME,r.Department AS REQUESTER_Department, 
				 replace(CONVERT(varchar,w.DUEBYTIME,106),' ','-') + ' ' +  left(CONVERT(varchar,w.DUEBYTIME,108),5)  AS DueDate,  
				 replace(CONVERT(varchar, isnull(w.RESOLVEDTIME,W.AUTOCLOSETIME),106),' ','-') + ' ' +  left(CONVERT(varchar, isnull(w.RESOLVEDTIME,W.AUTOCLOSETIME),108),5)  RESOLVEDTIME,
				 w.User_survey_rating,w.User_survey_comments,W.TECHNICIANID,Temp.Emp_Name TECHNICIAN_Empname,
				 tec.TECHNICIAN_EMPID,TL.Team_Lead,TL.Team_lead_empid,
				 (case when convert(date,isnull(w.RESOLVEDTIME,W.AUTOCLOSETIME))>=convert(date,dateadd(day,-7,GETDATE())) Then 1 else 0 End) IS_new
		  FROM  dbo.WorkOrder AS w  (nolock)  
				 INNER JOIN dbo.Requester AS r (nolock) ON w.REQUESTERID = r.RequesterId 
				 LEFT OUTER JOIN dbo.Technicians AS Tec (nolock) ON Tec.TECHNICIANID = w.TECHNICIANID 
				 LEFT OUTER JOIN dbo.EMPLOYEE_LIST AS Temp (nolock) ON Tec.TECHNICIAN_EMPID = Temp.Emp_ID   
				 LEFT OUTER JOIN (Select Distinct EmpID,Team_Lead,Team_lead_empid from Team_master) AS TL ON TL.EmpID = Temp.Emp_ID  
		  where isnull(w.User_survey_rating,'')<>'' and isnull(w.User_survey_rating,'')=@rating   
		  --and isnull(User_survey_comments,'')<>'Updated by System'   
		  and (@teamleadempid='' or @teamleadempid=TL.Team_lead_empid) 
		  and (@technicianid=0 or tec.TECHNICIANID = @technicianid)
		  and year(AUTOCLOSETIME)=YEAR(getdate())  
		  order by isnull(w.RESOLVEDTIME,W.AUTOCLOSETIME) desc  
	
	End  
	Else if @strtyp='teamlead'
	Begin   
		
		 Select Team_lead_empid,Team_Lead,COUNT(WORKORDERID) Cnt_ratings,MAX(convert(date,RESOLVEDTIME)) RESOLVEDTIME,(case when MAX(convert(date,RESOLVEDTIME))>=convert(date,dateadd(day,-7,GETDATE())) then 1 else 0 end) IS_new from (  
		 SELECT w.WORKORDERID, w.TITLE, r.First_Name + ' ' + r.Last_Name AS REQUESTERNAME,r.Department AS REQUESTER_Department, 
				 replace(CONVERT(varchar,w.DUEBYTIME,106),' ','-') + ' ' +  left(CONVERT(varchar,w.DUEBYTIME,108),5)  AS DueDate,  
				 replace(CONVERT(varchar, isnull(w.RESOLVEDTIME,W.AUTOCLOSETIME),106),' ','-') + ' ' +  left(CONVERT(varchar, isnull(w.RESOLVEDTIME,W.AUTOCLOSETIME),108),5)  RESOLVEDTIME,
				 w.User_survey_rating,w.User_survey_comments,Temp.Emp_Name TECHNICIAN_Empname,
				 tec.TECHNICIAN_EMPID,TL.Team_Lead,TL.Team_lead_empid
		  FROM  dbo.WorkOrder AS w  (nolock)  
				 INNER JOIN dbo.Requester AS r (nolock) ON w.REQUESTERID = r.RequesterId 
				 LEFT OUTER JOIN dbo.Technicians AS Tec (nolock) ON Tec.TECHNICIANID = w.TECHNICIANID 
				 LEFT OUTER JOIN dbo.EMPLOYEE_LIST AS Temp (nolock) ON Tec.TECHNICIAN_EMPID = Temp.Emp_ID   
				 LEFT OUTER JOIN (Select Distinct EmpID,Team_Lead,Team_lead_empid from Team_master) AS TL ON TL.EmpID = Temp.Emp_ID  
		  where isnull(w.User_survey_rating,'')<>'' and isnull(w.User_survey_rating,'')=@rating   
		  --and isnull(User_survey_comments,'')<>'Updated by System'   
		  and year(AUTOCLOSETIME)=YEAR(getdate())
		  and (@teamleadempid=TL.Team_lead_empid or @teamleadempid='')
		  ) tbl 
		  Group by Team_lead_empid,Team_Lead
		  having isnull(Team_lead_empid,'')<>''
		  Order by COUNT(WORKORDERID) desc  
		
	End
	Else if @strtyp='technician'
	Begin   
		
		Select TECHNICIANID,TECHNICIAN_EMPID,TECHNICIAN_Empname,COUNT(WORKORDERID) Cnt_ratings,MAX(convert(date,RESOLVEDTIME)) RESOLVEDTIME,(case when MAX(convert(date,RESOLVEDTIME))>=convert(date,dateadd(day,-7,GETDATE())) then 1 else 0 end) IS_new from (  
		 SELECT w.WORKORDERID, w.TITLE, r.First_Name + ' ' + r.Last_Name AS REQUESTERNAME,r.Department AS REQUESTER_Department, 
				 replace(CONVERT(varchar,w.DUEBYTIME,106),' ','-') + ' ' +  left(CONVERT(varchar,w.DUEBYTIME,108),5)  AS DueDate,  
				 replace(CONVERT(varchar, isnull(w.RESOLVEDTIME,W.AUTOCLOSETIME),106),' ','-') + ' ' +  left(CONVERT(varchar, isnull(w.RESOLVEDTIME,W.AUTOCLOSETIME),108),5)  RESOLVEDTIME,
				 w.User_survey_rating,w.User_survey_comments,W.TECHNICIANID,Temp.Emp_Name TECHNICIAN_Empname,
				 tec.TECHNICIAN_EMPID,TL.Team_Lead,TL.Team_lead_empid
		  FROM  dbo.WorkOrder AS w  (nolock)  
				 INNER JOIN dbo.Requester AS r (nolock) ON w.REQUESTERID = r.RequesterId 
				 LEFT OUTER JOIN dbo.Technicians AS Tec (nolock) ON Tec.TECHNICIANID = w.TECHNICIANID 
				 LEFT OUTER JOIN dbo.EMPLOYEE_LIST AS Temp (nolock) ON Tec.TECHNICIAN_EMPID = Temp.Emp_ID   
				 LEFT OUTER JOIN (Select Distinct EmpID,Team_Lead,Team_lead_empid from Team_master) AS TL ON TL.EmpID = Temp.Emp_ID  
		  where isnull(w.User_survey_rating,'')<>'' and isnull(w.User_survey_rating,'')=@rating   
		  --and isnull(User_survey_comments,'')<>'Updated by System'   
		  and year(AUTOCLOSETIME)=YEAR(getdate()) 
		  and (@teamleadempid=TL.Team_lead_empid or @teamleadempid='')
		) tbl 
		Group by TECHNICIANID,TECHNICIAN_EMPID,TECHNICIAN_Empname
		having isnull(TECHNICIAN_EMPID,'')<>''
		Order by COUNT(WORKORDERID) desc  
		
	End
End   
  
  

  

GO

-- Stored Procedure: Sp_fetch_emailbatch
GO

    
CREATE proc [dbo].[Sp_fetch_emailbatch]  
As  
Begin  
Update SD_email_message set msg_cc=REPLACE(msg_cc,',',';'),msg_to=REPLACE(msg_to,',',';') where is_send='False' and Process_flag is null and (isnull(msg_to,'')<>'' or isnull(msg_cc,'')<>'')   
  
select top 10 * into #temp from SD_email_message where is_send='False' and isnull(msg_to,'') not in ('','-') and Process_flag is null   
and [msg_to] LIKE '%_@__%.__%'    and msg_to <> 'hrsupport@ali-sons.com'
  
Update E set Process_flag='*' from #temp T inner join SD_email_message E on (T.Row_id=E.Row_id)  
Select * from #temp Order by Row_id  
End  
  
  
GO

-- Stored Procedure: Sp_get_attchment_list
GO

CREATE Proc [dbo].[Sp_get_attchment_list] (@Woid as bigint, @Con_Id as bigint = 0)    
as      
begin     
 if(@Con_Id <> 0)    
  begin    
   
   Select replace(Original_Path,convert(varchar(1000),@Woid)+'_','') as ATTACHMENTNAME,isnull(Attachment_Path,'') as ATTACHMENTPATH, '' ATTACHMENTSIZE    
   from WO_Conversation_Attachment c    
   where isnull(Attachment_Path,'')<>'' and c.Conversation_Id = @Con_Id     

  end    
 else    
  begin  
  
   Select EA.ATTACHMENTNAME,EA.ATTACHMENTPATH,Convert(varchar(1000),(isnull(EA.ATTACHMENTSIZE,0)/1024)) + ' KB' AS ATTACHMENTSIZE     
   from WorkOrder W inner join EWS_received_emails E on (W.Email_requestid=SLNO)    
   Inner join SDeskAttachment EA on (EA.Email_id=E.SLNO)    
   where isnull(isInline,0)=0 and W.WORKORDERID=@Woid     
   
   Union all     
   Select replace(Original_Name,convert(varchar(1000),@Woid)+'_',''),'~/req_attachments/' + isnull(Attachment_Path,'') ,'' ATTACHMENTSIZE     
   from WO_Attachments     
   where isnull(Attachment_Path,'')<>'' and WOID=@Woid    
  
  end    
     
    
End  

GO

-- Stored Procedure: sp_get_task_details
GO
-- [sp_get_task_details] '0','0'  
  
CREATE Proc [dbo].[sp_get_task_details](@Woid as bigint=0,@taskId bigint=0)  
as    
Begin   
  
Select T.TASKID,T.WOID,  
replace(Convert(varchar,T.Created_on,106),' ','-') + ' ' + left(Convert(varchar,T.Created_on,108),5) as  Created_on,  
T.Created_by,isnull(E.Emp_name,T.Created_by) as Created_by_name,T.Task_templateID,TT.TITLE as Task_templateName,  
T.Task_title,T.Task_Statusid,S.STATUSNAME,T.Task_description,  
T.GroupID,G.TECHNICIANGROUPNAME,T.OwnerID,Tech.TECHNICIAN_EMPID,ETech.Emp_Name TECHNICIAN_NAME,  
T.PriorityID,P.PRIORITYNAME,T.TaskTypeID,TD.TASKTYPENAME,  
T.Comments,T.Modify_by,ME.Emp_Name Modify_name,  
replace(Convert(varchar,T.Modify_on,106),' ','-') + ' ' + left(Convert(varchar,T.Modify_on,108),5) as  Modify_on  
  
from TaskDetails T 
inner join Workorder W on (T.WOID=W.WORKORDERID)  
Left join dbo.EMPLOYEE_LIST E on (e.AD_User=T.Created_by )  
Left join TaskTemplateDetails TT on (TT.TEMPLATEID=T.Task_templateID)  
Left join StatusDefinition S on (S.STATUSID=T.Task_Statusid)  
Left join TechnicianGroupDefinition G on (G.TECHNICIANGROUPID=T.GroupID)  
Left join Technicians Tech on (Tech.TECHNICIANID=T.OwnerID)  
Left join dbo.EMPLOYEE_LIST ETech on (ETech.Emp_ID=Tech.TECHNICIAN_EMPID)  
Left join PriorityDefinition P on (P.PRIORITYID=T.PriorityID)  
Left join TaskTypeDefinition TD on (TD.TASKTYPEID=T.TaskTypeID)  
Left join dbo.EMPLOYEE_LIST ME on (me.AD_User=T.Modify_by )  
where 
(@Woid=0 or 
T.WOID=@Woid
)
and (@taskId=0 or T.TASKID=@taskId)  
  
End  
  

GO

-- Stored Procedure: sp_getWO_notes
GO
  
CREATE Proc [dbo].[sp_getWO_notes](@Woid as bigint)  
as    
Begin   

		Select   
		WN.SLNO,WN.WOID,replace(Convert(varchar,Note_created_on,106),' ','-') + ' ' + left(Convert(varchar,Note_created_on,108),5) as  Note_created_on,  
		WN.Note_created_by,isnull(E.Emp_Name,WN.Note_created_by) as Note_created_name,  
		WN.Note_text,(case when WN.Note_visible_requester=1 then 'yes' else 'no' end) as Note_visible_requester,  
		WN.Note_modify_by,EM.Emp_Name as Note_modify_name,replace(Convert(varchar,Note_modify_on,106),' ','-') + ' ' + left(Convert(varchar,Note_modify_on,108),5) as   Note_modify_on  
		from WorkOrder W inner join Workorder_notes WN on (W.WORKORDERID=WN.WOID)  
		Left join dbo.EMPLOYEE_LIST E on (e.AD_User =WN.Note_created_by)   
		Left join dbo.EMPLOYEE_LIST EM on (EM.AD_User=WN.Note_created_by)  
		where WORKORDERID=@Woid  
		and isnull(WN.Note_created_by,'')<>''
		Order by Note_created_on  
  
End  
  
GO

-- Stored Procedure: sp_IST_asset_listing
GO

 CREATE Proc [dbo].[sp_IST_asset_listing]
 as
 Begin
			select ISTAssetMaster.AssetID,
				    ISTAssetMaster.AssetName,
				   AssetTypeMaster.AssetType,
				   ISTAssetMaster.ProductName,
				   ISTAssetMaster.SerialNo,
				   ISTAssetMaster.AssetUserName,
				   DepartmentMaster.Department,
				   DepartmentMaster.HOD_Name,
				   LocationMaster.Location,
				   ISTAssetMaster.LeaseStartDate,
				   ISTAssetMaster.LeaseFinishDate,
				   ISTAssetMaster.StatusID,
				   StatusMaster.AssetStatus,
				   ISTAssetMaster.MRNo,
				   ISTAssetMaster.PONo,
				   ISTAssetMaster.PODate,
				   ISTAssetMaster.Remarks
             from ISTAssetMaster
             left outer join AssetTypeMaster on ISTAssetMaster.AssetTypeID=AssetTypeMaster.ID
             left outer join DepartmentMaster on ISTAssetMaster.DepartmentID=DepartmentMaster.ID
             left outer join LocationMaster on ISTAssetMaster.LocationID=LocationMaster.ID
             left outer join StatusMaster on ISTAssetMaster.StatusID=StatusMaster.ID
             left outer join SupplierMaster on ISTAssetMaster.SupplierID=SupplierMaster.ID 
             --where isnull(is_QRcode_print_required,0)=1  
             
End       

  
  --Select * from ISTAssetMaster where isnull(is_QRcode_print_required,0)=1
  
  --begin tran
  --Update ISTAssetMaster Set is_QRcode_print_required=0 where isnull(is_QRcode_print_required,0)=1
  --Commit
  

GO

-- Stored Procedure: sp_meeting_yard_checlist
GO


CREATE Proc [dbo].[sp_meeting_yard_checlist](@periodfrom datetime,@periodto datetime,@type as varchar(10))
as 
Begin

if @type='meeting' 
begin
Select 
	  W.WORKORDERID Request_id,E.Emp_Name as Technician,
	  W.CREATEDTIME Created_date,W.DUEBYTIME Due_date,W.RESOLVEDTIME ResolvedDate,SD.STATUSDESCRIPTION WO_STATUS,
	  M.Facility, M.MeetingRoom Room,
	  (case when isnull(MiniD_to_VGA,0)=1 then 'Yes' Else 'No' End) MiniD_to_VGA,
	  (case when isnull(VGA_to_HDMI,0)=1 then 'Yes' Else 'No' End) VGA_to_HDMI,
	  (case when isnull(Dis_to_VGA,0)=1 then 'Yes' Else 'No' End) Dis_to_VGA,
	  (case when isnull(HDMI_to_Dport,0)=1 then 'Yes' Else 'No' End) HDMI_to_Dport,
	  (case when isnull(MiniD_to_HDMI,0)=1 then 'Yes' Else 'No' End) MiniD_to_HDMI,
	  (case when isnull(Audio_cable,0)=1 then 'Yes' Else 'No' End) Audio_cable
from SD_Meetingroom_checklist C
left join WorkOrder W on (C.WOID=W.WORKORDERID)
left join Technicians T on (W.TECHNICIANID=T.TECHNICIANID)
left join dbo.EMPLOYEE_LIST E on (E.Emp_ID=T.TECHNICIAN_EMPID)
left join StatusDefinition SD on (SD.STATUSID=W.STATUSID)
left join SD_Meeting_rooms M on (M.SLNO=C.RoomID)
where convert(date,CREATEDTIME)>=@periodfrom and convert(date,CREATEDTIME)<=@periodto
Order by Created_date


End
else if @type='yard' 
begin

Select W.WORKORDERID Request_id,E.Emp_Name as Technician,
	   W.CREATEDTIME as Created_date,
	   W.DUEBYTIME Due_date,W.RESOLVEDTIME ResolvedDate,
	   C.AssetID,M.Location,M.Facility,C.Remarks,
	   (case when isnull(C.CableOrNetworkTest,0)=1 then 'Yes' Else 'No' End) CableOrNetworkTest,
	   (case when isnull(C.McafeeUpdate,0)=1 then 'Yes' Else 'No' End) McafeeUpdate,
	   (case when isnull(C.SystemMaintenace,0)=1 then 'Yes' Else 'No' End) SystemMaintenace,
	   (case when isnull(C.WindowsUpdate,0)=1 then 'Yes' Else 'No' End)  as WindowsUpdate
from SD_AssetList_CheckList C
left join WorkOrder W on (C.WOID=W.WORKORDERID)
left join Technicians T on (W.TECHNICIANID=T.TECHNICIANID)
left join dbo.EMPLOYEE_LIST E on (E.Emp_ID=T.TECHNICIAN_EMPID)
left join StatusDefinition SD on (SD.STATUSID=W.STATUSID)
left join SD_Asset_List M on (M.SLNO=C.AssetID)
where convert(date,CREATEDTIME)>=@periodfrom and convert(date,CREATEDTIME)<=@periodto

end

end

GO

-- Stored Procedure: sp_PreventiveTask_Creation
GO

CREATE PROCEDURE [dbo].[sp_PreventiveTask_Creation] (@stime as int,@sch as varchar(50))    
 -- Add the parameters for the stored procedure here    
AS    
BEGIN    

SET NOCOUNT ON;    

--Insert statements for procedure here    
Declare @cdtd as datetime,@woid as bigint    
    
set @cdtd=GETDATE()    
    
--- Creating Ticket -------    
Insert into WorkOrder    
(    
 [REQUESTERID]    
      ,[CREATEDBYID]    
      ,CREATEDTIME    
      ,[TITLE]    
      ,[DESCRIPTION]    
      ,[REQUESTTYPEID]    
      ,[PRIORITYID]    
      ,[STATUSID]    
      ,[MODEID]    
      ,[UsersupportlocationID]    
      ,[SITEID]    
      ,[ISSUECATEGORYID]    
      ,[SLAID]    
      ,[CATEGORYID]    
      ,[SUBCATEGORYID]    
      ,[ITEMID]    
      ,[TECHNICIANGROUPID]    
      ,[TECHNICIANID]    
      ,[ServiceCategoryID]    
      ,[TemplateID]
	  ,IMPACTID
	  ,URGENCYID
      ,[isroom_check_task]  
      ,[IsYardCheckList] 
	  
)    
    
SELECT [REQUESTERID]    
      ,[CREATEDBYID]    
      ,@cdtd    
      ,[TITLE]    
      ,[DESCRIPTION]    
      ,[REQUESTTYPEID]    
      ,[PRIORITYID]    
      ,[STATUSID]    
      ,[MODEID]    
      ,[UsersupportlocationID]    
      ,[SITEID]    
      ,[ISSUECATEGORYID]    
      ,[SLAID]    
      ,[CATEGORYID]    
      ,[SUBCATEGORYID]    
      ,[ITEMID]    
      ,[TECHNICIANGROUPID]    
      ,[TECHNICIANID]    
      ,[ServiceCategoryID]    
      ,[TemplateID]  
	  ,IMPACTID
	  ,URGENCYID	  
      ,[is_roomcheck]   
      ,[IsYardCheckList]  
  FROM [dbo].[Preventive_Maint_Task]    
  where 
	(
		(sch=@sch and [time]=@stime and sch<>'Day') 
		or     
		(@sch='Day' and [time]=@stime and  (isnull(day_name,'')='all' or left(datename(weekday,GETDATE()),3)=isnull(day_name,'')))
	)
      
--- Calculate Due Date and Send Email --------------    
      
DECLARE WOCUSR1 CURSOR FOR      
 Select w.WORKORDERID from WorkOrder w where REQUESTTYPEID='601' and CREATEDTIME=@cdtd    
    
OPEN WOCUSR1    
FETCH NEXT FROM WOCUSR1 INTO @woid    
    
WHILE @@FETCH_STATUS =0     
BEGIN    
     
Exec dbo.p_CalcDueDate @woid    
 
Declare @DueDate datetime=null ;


-----------------------------------------------------------
-----------------------------------------------------------

--Update Workorder set @DueDate=dateadd(day,7,DUEBYTIME)
--where --Title like '%ISMS%' and TITLE in (Select TITLE from Preventive_Maint_Task where TITLE like '%ISMS%'  and Sch not in ('Day')) and 
--WORKORDERID = @woid    

--if @DueDate is not null
--Begin
  
--	 While (Select COUNT(1) from TimeAttendance.dbo.Holiday_Master where convert(date,Hol_Date)=convert(date,@DueDate))>0 or DateName(DW,@DueDate) in ('Friday','Saturday')  
--	 Begin  
--			Set @DueDate=DATEADD(D,1,@DueDate)   
--	 End  

--	Update Workorder set @DueDate=dateadd(day,7,DUEBYTIME),is_duedate_updated=1,IsScalated=0 
--		where --Title like '%ISMS%'  and TITLE in (Select TITLE from Preventive_Maint_Task where TITLE like '%ISMS%'  and Sch not in ('Day')) and 
--		WORKORDERID = @woid    

--End
-----------------------------------------------------------
-----------------------------------------------------------

 --DECLARE @TITLE nvarchar(500);  
 --DECLARE @UsersupportlocationID nvarchar(500);  
 --DECLARE @TECHNICIANID nvarchar(500);  
 --DECLARE @OrderBy bigint;  
 --DECLARE @NextOrderBy bigint;  
 --DECLARE @NEW_TECHNICIANID nvarchar(500);  
    
 --Select @TITLE=w.TITLE,@TECHNICIANID=w.TECHNICIANID,@UsersupportlocationID=w.UsersupportlocationID,@OrderBy=isnull(t.OrderBy,'0') from WorkOrder w   
 --left outer join SD_Asset_Technician t on w.TECHNICIANID=t.TechnicianID  
 --where w.WORKORDERID=@woid    
  
   
   
 --if @TITLE='Yard Checklist' and @UsersupportlocationID='301'  
 -- Begin  
     
 --  SET @NextOrderBy=@OrderBy+1  
     
 --  if @NextOrderBy='0'  
 --  begin  
 --   SET @NextOrderBy=1  
 --  end  
 --  else  
 --  begin  
 --   SET @NextOrderBy=@OrderBy+1  
 --  end  
     
 -- if exists(select * from SD_Asset_Technician where OrderBy=@NextOrderBy)  
 --  begin   
 --   select @NEW_TECHNICIANID=isnull(TechnicianID,'0') from SD_Asset_Technician where OrderBy=@NextOrderBy  
 --  end  
 -- else  
 --  begin  
 --   select @NEW_TECHNICIANID=TechnicianID from SD_Asset_Technician where OrderBy=1  
 --  end  
    
 --   update Preventive_Maint_Task set TECHNICIANID=@NEW_TECHNICIANID where TITLE='Yard Checklist' and UsersupportlocationID='301'  
	--	  --and ((sch=@sch and [time]=@stime and sch<>'Day') or     
	--	  --(@sch='Day' and [time]=@stime and  (isnull(day_name,'')='all' or left(datename(weekday,GETDATE()),3)=isnull(day_name,''))))  
 -- end  
     

FETCH NEXT FROM WOCUSR1 INTO @woid    
ENd                         
    
CLOSE WOCUSR1    
DEALLOCATE  WOCUSR1    

     

END    

GO

-- Stored Procedure: sp_recreate_missed_tickets
GO

CREATE proc [dbo].[sp_recreate_missed_tickets]      
as      
Begin      
set nocount on      
    
-----For inserting IMI KSA users if missing ---------    
--insert into Requester (First_Name,Last_Name,Logon_Name,Email_Address,Account_Status,OU_Name,Emp_ID,Department)    
-- Select Distinct REPLACE(E.Email_from,'@imi-ksa.com','') as First_Name,'' Last_Name,E.Email_from as Logon_Name,E.Email_from as Email_Address,'Enabled' as Account_Status,'' OU_Name,'' Emp_ID,'' Department    
-- from EWS_received_emails E     
-- left join Requester R on (R.Email_Address=E.Email_from)    
-- where Email_from like '%@imi-ksa.com' and R.RequesterId is null    
-- and CONVERT(date,Email_received_on)>=CONVERT(date,dateadd(day,-2,GETDATE()))     
-----End For inserting IMI KSA users if missing ---------    
      

----------------------for new employees--------------------------------------------------    
--insert into Requester (First_Name,Last_Name,Logon_Name,Email_Address,Account_Status,OU_Name,Emp_ID,Department)    
-- Select Distinct isnull(Emp.emp_name,Emp.Emp_Name) as First_Name,null  Last_Name,E.Email_from as Logon_Name,E.Email_from as Email_Address,'Enabled' as Account_Status,'' OU_Name,emp.Emp_ID Emp_ID,Emp.department_name Department    
-- from EWS_received_emails E     
-- left join Requester R on (R.Email_Address=E.Email_from)    
-- left join dbo.EMPLOYEE_LIST Emp on (Emp.user_emailid=E.Email_from)    
-- where Email_from like '%@ali-sons.com' and R.RequesterId is null     
-- and Emp.emp_status='Active'    
-- and CONVERT(date,Email_received_on)>=CONVERT(date,dateadd(day,-2,GETDATE())) 
------------------------------------------------------------------------    

------------------------------ for employees not in emp directory only email inserted------------------------------------------    

--insert into Requester (First_Name,Last_Name,Logon_Name,Email_Address,Account_Status,OU_Name,Emp_ID,Department)    
-- Select Distinct e.Email_from as First_Name,'' Last_Name,E.Email_from as Logon_Name,E.Email_from as Email_Address,'Enabled' as Account_Status,'' OU_Name,null Emp_ID,null Department    
-- from EWS_received_emails E     
-- left join Requester R on (R.Email_Address=E.Email_from)    
-- left join dept_portal.dbo.Ora_Employees Emp on (Emp.EmailID=E.Email_from)    
-- where Email_from like '%@lamprell.com' and R.RequesterId is null 
-- and  Email_from not like '%room%' 
-- and Emp.Emp_ID is null
-- and CONVERT(date,Email_received_on)>=CONVERT(date,dateadd(day,-2,GETDATE()))

------------------------------------------------------------------------    

 ----------------------------------------------------------------------    

--- For Creating the mssing tickets--    
Update [dbo].[EWS_received_emails] set Is_ticket_created=0 where SLNO in (      
  SELECT [SLNO] FROM [dbo].[EWS_received_emails] E      
  left join WorkOrder W on (isnull(E.SLNO,0)=isnull(W.Email_requestid,0))      
  left join Requester R on (R.Email_Address=E.Email_from)      
  where Is_ticket_created=1 and SLNO<>0 and CONVERT(date,Email_received_on)=CONVERT(date,getdate())      
 and Email_from not in (Select Blocked_email from SD_blocked_Emails_to_create_WO)      
 and Email_subject not like '%Automatic reply%'      
 and Email_subject not like '%Your Finance Support request has been logged with request ID,Your Finance Support Request with ID%'      
 and W.Email_requestid is null and Email_subject not like  '%##%##%'      
 and Not exists (Select Id from WO_Conversation WC where isnull(WC.recieved_emailid,0) =isnull(E.SLNO,0))      
 and Exists (Select SLNO from EWS_received_toaddress ET where Et.Email_add='legalcontracts@ali-sons.com' and ET.HSLNO=E.SLNO and TO_CC='TO')
 )      
    
End      



GO

-- Stored Procedure: sp_requests
GO

-- [sp_requests] '376','list',0,0,0,0  
-- Exec sp_requests 0, 'list','','0','','0','sathish kumar'  
  
  
  
CREATE PROCEDURE [dbo].[sp_requests]  
 @Id   int = 0,  
 @Action  varchar(50),  
 @Assigntoid int =0,  
 @Statusid varchar(100) = null,  
 @DueStatus int =0,  
 @Groupid int =0,  
 @TextSearch varchar(50)=''  
   
AS  
BEGIN  
 -- SET NOCOUNT ON added to prevent extra result sets from  
 -- interfering with SELECT statements.  
 SET NOCOUNT ON;  
  
  Declare @DescriptionCol as varchar(200)= ' null as DESCRIPTION, null as Resolution,'


  if(@Action = 'list')  
  begin  
    
  ------------------------------------  
  Declare @StrFilter as Varchar(max)=''  
  if not (@Id = 0 or @Id is null)   
   Begin
		set @StrFilter = @StrFilter + ' and w.WORKORDERID=' + convert(varchar,@Id)  
   	   set @DescriptionCol =  ' w.DESCRIPTION as DESCRIPTION, w.Resolution as Resolution,'

   End
  if not (@Assigntoid = 0 or @Assigntoid is null)   
   set @StrFilter = @StrFilter + ' and w.TECHNICIANID=' + convert(varchar,@Assigntoid)  
  --if (@Statusid=-1)   
  -- set @StrFilter = @StrFilter + ' and w.STATUSID is null '  
  --if not (@Statusid is null or @Statusid = 0 or @Statusid = -1)   
  -- set @StrFilter = @StrFilter + ' and w.STATUSID=' + convert(varchar,@Statusid)  
  ------------------------------------  
    
  ------------------------------------  
  if (@Statusid='-1')  
   set @StrFilter = @StrFilter + ' and w.STATUSID is null '  
  else if(@Statusid = 'notech')  
   set @StrFilter = @StrFilter + ' and (w.TECHNICIANID = 0 or w.TECHNICIANID is null) and isnull(w.STATUSID,''-1'') in (''-1'',''1'',''2'')'  
  else if (@Statusid like '(%')  
   set @StrFilter = @StrFilter + ' and isnull(w.STATUSID,''-1'') in' + @Statusid  
  else if not (@Statusid is null or @Statusid = '' or @Statusid = '0' or @Statusid = '-1')   
   set @StrFilter = @StrFilter + ' and w.STATUSID=' + convert(varchar,@Statusid)  
  ------------------------------------  
    
  ------------------------------------  
  if not (@Groupid is null or @Groupid = 0)  
   set @StrFilter = @StrFilter + ' and w.TECHNICIANGROUPID=' + convert(varchar,@Groupid)  
  if (@DueStatus = 1)  
   set @StrFilter = @StrFilter + ' and w.IsScalated=1 '  
   --'and s.STATUSNAME in (''In Progress'', ''Onhold'')  
  else if (@DueStatus = 2)  
   set @StrFilter = @StrFilter + ' and (CONVERT(date, w.DUEBYTIME) = CONVERT(date, getdate()))'  
  else if (@DueStatus = 3)  
   set @StrFilter = @StrFilter + ' and s.STATUSNAME in (''In Progress'', ''Onhold'')'  
  ------------------------------------  
    
  ------------------------------------  
  if isnull(@TextSearch,'') <> ''   
   set @StrFilter = @StrFilter + ' and (isnull(r.First_Name,'''') + '' '' + isnull(r.Last_Name,'''') like ''%' + @TextSearch + '%'' or  isnull(w.TITLE,'''') like ''%' + @TextSearch + '%'')'  
  ------------------------------------  
    
  Declare @StrQry as varchar(max) = 'Select w.WORKORDERID, w.TITLE,  
     w.REQUESTERID,(isnull(r.First_Name,'''') + '' '' + isnull(r.Last_Name,'''')) as REQUESTERNAME,Cont.Telephone_number as Requester_Contact_number,Cont.Mobile_number as Requester_mobile_number,r.Email_Address as REQUESTER_EMAIL,  
     r.Department as REQUESTER_Department,'''' REQUESTER_BU,r.Emp_ID as REQUESTER_Emp_ID,  
     Tec.TECHNICIAN_NAME as AssignedTo,DUEBYTIME as DueDate,RESOLVEDTIME,  
     isnull((case when w.STATUSID IS null then  ''Unassigned'' else s.STATUSNAME end),'''') as STATUSNAME,  
     W.CREATEDBYID,(case when isnull(crby.First_Name,'''')<>'''' then (crby.First_Name + '' '' + crby.Last_Name) when convert(varchar,W.CREATEDBYID)=''0'' then ''System'' else convert(varchar,W.CREATEDBYID) end) as CREATEDBY_NAME,  
     w.CREATEDTIME,p.PRIORITYNAME,   
     w.Contact_number, 
	 '+ @DescriptionCol + '
	 w.Attachment,    
     w.REQUESTTYPEID,rtd.name as REQUESTTYPE_NAME, w.IMPACTID,ImpactDef.NAME Impact_DESCRIPTION, isnull(w.STATUSID,'''') STATUSID,w.URGENCYID,Urdef.NAME URGENCY_DESCRIPTION,w.MODEID, md.MODENAME,   
     w.PRIORITYID, w.ISSUECATEGORYID,IC.NAME ISSUECATEGORYNAME, '''' as Assets, w.SITEID,sd.SITENAME,w.CATEGORYID,cat.CATEGORYNAME,  
     w.TECHNICIANGROUPID,tgd.TECHNICIANGROUPNAME,  
     w.SUBCATEGORYID,subcat.NAME As SUBCATEGORYNAME,  
     w.TECHNICIANID,w.ITEMID,Item.NAME as ITEMNAME,  
     w.ServiceCategoryID,Scat.ServiceCategory_name,w.UsersupportlocationID,usl.SITENAME as Usersupport_location_name, w.ProjectID,  
     w.Worklog_hourstaken,w.Worklog_Minutestaken,  
     W.SLAID,SLA.SLANAME,w.TemplateID,Stemp.TEMPLATENAME,w.Modify_on,isnull(is_unread,0) as is_unread,isnull(IsScalated,0) IsScalated,  
     Dbo.Fun_getWO_approval_status(w.WORKORDERID) WO_Status,  
     isnull(Convert(varchar,(Select isnull(recieved_emailid,0) as recieved_emailid from  WO_Conversation where ID in(Select MAX(ID) from WO_Conversation where WOID=WORKORDERID))),''No'') as Email_Conv_flag,  
     isnull(isroom_check_task,0) as isroom_check_task,isnull(IsYardCheckList,0) as IsYardCheckList,  
     isnull(is_waiting_clrfc,0) as waiting_for_clarification,  
     isnull(On_Hold_Reason,'''') as On_Hold_Reason  
       
   from WorkOrder w  (nolock)
   inner join Requester r on w.REQUESTERID = r.requesterid  
   left join StatusDefinition s on w.STATUSID = s.STATUSID  
   left join PriorityDefinition p on w.PRIORITYID = p.PRIORITYID  
   left join SiteDefinition sd on w.SITEID = sd.SITEID  
   left join TechnicianGroupDefinition tgd on w.TECHNICIANGROUPID = tgd.TECHNICIANGROUPID  
   left join [SiteDefinition] usl on (usl.SITEID=w.UsersupportlocationID)  
   left join RequestTypeDefinition rtd on (rtd.REQUESTTYPEID=w.REQUESTTYPEID)  
   left join [ModeDefinition] Md on (Md.MODEID=w.MODEID)  
   left join [CategoryDefinition] cat on (cat.[CATEGORYID]=w.CATEGORYID)  
   left join SubCategoryDefinition subcat on (subcat.SUBCATEGORYID =w.SUBCATEGORYID)  
   left join Technicians Tec on (Tec.TECHNICIANID =w.TECHNICIANID)  
 
   left join ItemDefinition Item on (Item.ITEMID=w.ITEMID)  
   left join Issue_category IC on (IC.ISSUECATEGORYID=w.ISSUECATEGORYID)  
   left join SLADefinition SLA on (W.SLAID=SLA.SLAID)  
   left join ServiceCategoryDefinition scat on (scat.ServiceCategoryID=w.ServiceCategoryID)  
   left join Requester crby on (convert(varchar,crby.RequesterId)=convert(varchar,w.CREATEDBYID))  
   left join [Service_TemplateList] Stemp on (Stemp.TEMPLATEID=w.TemplateID)  
   left join UrgencyDefinition Urdef on (Urdef.URGENCYID=W.URGENCYID)  
   left join ImpactDefinition ImpactDef on (ImpactDef.IMPACTID=w.IMPACTID)  
   left join dbo.EMPLOYEE_LIST Cont on (R.Emp_id=Cont.Emp_ID) where 1=1 '  
     
   Exec (@StrQry + @StrFilter + ' order by CREATEDTIME desc')  
     
     
  end   
END  
  
  
  
GO

-- Stored Procedure: sp_send_action_on_approval_alert
GO
-- Select * from Sd_email_message
-- [sp_send_action_on_approval_alert] 411,69

CREATE Proc [dbo].[sp_send_action_on_approval_alert](@WOID bigint,@AppSLNO bigint)
as
Begin
set nocount on

Declare @Emailsubject varchar(500), @Emailcontent varchar(max),@Duedate varchar(100),@Acteddate varchar(100)
Declare @requesteremail varchar(200),@requestername varchar(500),@reqtitle varchar(500),@description varchar(max)
Declare @TechnicianName varchar(500),@Approvername varchar(500),@TechnicianEmail varchar(500),@appstatus varchar(20),@appcommments varchar(max)
Declare @Sentby_name varchar(500),@sentbyemail varchar(200)

Declare @requestlink varchar(500) = isnull((Select top 1 App_internal_path from SD_controlfile),'') + '/frm_ViewRequest.aspx?woID=' + convert(varchar,@WOID)
Select @Emailsubject=Email_subject,@Emailcontent=Email_content from Email_formats where format_name ='approval_action'


Select 
		 @requestername=isnull(R.First_Name,'') + ' ' + isnull(R.Last_Name,''),
		 @requesteremail=isnull(R.Email_Address,''),
	     @reqtitle=isnull(TITLE,''),
	     @TechnicianName=isnull(E.Emp_Name,''),
		 @Technicianemail=isnull(E.email,''),
		 @Duedate= replace(Convert(varchar,DUEBYTIME,106),' ','-') + ' ' + left(Convert(varchar,DUEBYTIME,108),5),
		 @Acteddate= replace(Convert(varchar,A.Approve_date,106),' ','-') + ' ' + left(Convert(varchar,A.Approve_date,108),5),
	     @appcommments=isnull(A.Approver_remarks,''),
	     @appstatus= (case when isnull(Approval_status,'')='A' then 'Approved' when isnull(Approval_status,'')='R' then 'Rejected' else 'Pending' End),
	     @Approvername=isnull(AR.First_Name,'') + ' ' + isnull(AR.Last_Name,''),
	     @Sentby_name=isnull(SB.First_Name,'') + ' ' + isnull(SB.Last_Name,''),
	     @sentbyemail=isnull(SB.Email_Address,'')

from WOrkorder W 
inner join WO_approvals A on (A.WOID=W.WORKORDERID)
Left Join Requester R on (W.REQUESTERID=R.RequesterId) 
Left Join Technicians T on (T.TECHNICIANID=W.TECHNICIANID) 
Left Join dbo.EMPLOYEE_LIST E on (T.TECHNICIAN_EMPID=E.Emp_id) 
Left Join Requester AR on (A.Approver_email=AR.Email_Address) 
Left Join Requester SB on (A.Alert_sent_by =SB.ad_user)
where WORKORDERID=@WOID and SLNO=@AppSLNO




set @Emailsubject=REPLACE(@Emailsubject,'$requestid',convert(varchar,@WOID))
set @Emailsubject=REPLACE(@Emailsubject,'$approvalsentto',isnull(@Approvername,''))

--set @Emailcontent=REPLACE(@Emailcontent,'$requestername',isnull(@requestername,'')) 
set @Emailcontent=REPLACE(@Emailcontent,'$approvalsentto',isnull(@Approvername,''))
set @Emailcontent=REPLACE(@Emailcontent,'$requestid',convert(varchar,@WOID))
set @Emailcontent=REPLACE(@Emailcontent,'$title',isnull(@reqtitle,''))
set @Emailcontent=REPLACE(@Emailcontent,'$requestapprovalstatus',isnull(@appstatus,''))
set @Emailcontent=REPLACE(@Emailcontent,'$actedon',isnull(@Acteddate,''))
set @Emailcontent=REPLACE(@Emailcontent,'$approvecomments',isnull(@appcommments,''))

if isnull(@requesteremail,'')<>''
Begin
	Insert into dbo.SD_email_message(msg_to,msg_group,msg_subject,msgbody,created_on) 
	select @requesteremail,1,replace(@Emailsubject,'''','`'),replace(REPLACE(@Emailcontent,'$requestername',isnull(@requestername,'')) ,'''','`'),getdate()
End

if isnull(@Technicianemail,'')<>'' and isnull(@Technicianemail,'')<>isnull(@requesteremail,'')
Begin
	Insert into dbo.SD_email_message(msg_to,msg_group,msg_subject,msgbody,created_on) 
	select @Technicianemail,1,replace(@Emailsubject,'''','`'),replace(REPLACE(@Emailcontent,'$requestername',isnull(@TechnicianName,'')),'''','`'),getdate()
End

if isnull(@sentbyemail,'')<>'' and isnull(@Technicianemail,'')<>isnull(@sentbyemail,'')
Begin
	Insert into dbo.SD_email_message(msg_to,msg_group,msg_subject,msgbody,created_on) 
	select @sentbyemail,1,replace(@Emailsubject,'''','`'),replace(REPLACE(@Emailcontent,'$requestername',isnull(@Sentby_name,'')),'''','`'),getdate()
End
           
End

--Select * from WO_approvals

--Select 
--		 isnull(R.First_Name,'') + ' ' + isnull(R.Last_Name,''),
--		 isnull(R.Email_Address,''),
--	     isnull(TITLE,''),
--	     isnull(E.Emp_Name,''),
--		 isnull(R.Email_Address,''),
--		 replace(Convert(varchar,DUEBYTIME,106),' ','-') + ' ' + left(Convert(varchar,DUEBYTIME,108),5),
--		 replace(Convert(varchar,A.Approve_date,106),' ','-') + ' ' + left(Convert(varchar,A.Approve_date,108),5),
--	     isnull(A.Approver_remarks,''),
--	     (case when isnull(Approval_status,'')='A' then 'Approved' when isnull(Approval_status,'')='R' then 'Rejected' else 'Pending' End),
--	     isnull(AR.First_Name,'') + ' ' + isnull(AR.Last_Name,''),
--	     isnull(SB.First_Name,'') + ' ' + isnull(SB.Last_Name,''),
--	     isnull(SB.Email_Address,'')
--from WOrkorder W 
--inner join WO_approvals A on (A.WOID=W.WORKORDERID)
--Left Join Requester R on (W.REQUESTERID=R.RequesterId) 
--Left Join Technicians T on (T.TECHNICIANID=W.TECHNICIANID)
--Left Join Requester AR on (A.Approver_email=AR.Email_Address) 
--where WORKORDERID=412 and SLNO=74

GO

-- Stored Procedure: Sp_send_approval_Reminder
GO

CREATE Proc [dbo].[Sp_send_approval_Reminder]
as
Begin
set nocount on

Declare @Emailsubject varchar(500), @Emailcontent varchar(max)

----------------------------------------- End Requester -----------------------------------------

SELECT WORKORDERID,MIN(Approval_stage) Approval_stage Into #temp1 FROM (
Select W.WORKORDERID,Approval_stage Approval_stage 
from WorkOrder W inner join WO_approvals WO on (W.WORKORDERID = WOID)
where Dbo.Fun_getWO_approval_status(W.WORKORDERID)='Pending Approval' and STATUSID in (1,2) and isnull(Approval_status,'')='' 
Group by WORKORDERID,Approval_stage) TBL
WHERE Not exists (
select Approval_stage, a.WOID from WO_approvals a 
inner join WorkOrder w on a.WOID = w.WORKORDERID 
inner join Requester r on w.REQUESTERID = r.RequesterId
where a.WOID = TBL.WORKORDERID and A.Approval_stage=TBL.Approval_stage
group by Approval_stage ,a.WOID
having COUNT(SLNO)>0 and sum(Case when isnull(Approval_status,'') in ('A','R') then 1 else 0 end)>0)
Group by WORKORDERID


Select WO.SLNO,W.WORKORDERID,Approver_email,WO.Approval_stage,replace(Convert(varchar,Alert_date,106),' ','-') + ' ' + left(Convert(varchar,Alert_date,108),5) Alert_date
,TITLE,replace(Convert(varchar,W.DUEBYTIME,106),' ','-') + ' ' + left(Convert(varchar,W.DUEBYTIME,108),5) as DUEBYTIME   
into #temp2
from WorkOrder W inner join WO_approvals WO on (W.WORKORDERID = WOID)
inner join #temp1 T on (T.WORKORDERID=W.WORKORDERID and T.Approval_stage=Wo.Approval_stage)
where Dbo.Fun_getWO_approval_status(W.WORKORDERID)='Pending Approval' and isnull(Approval_status,'')=''
and dateadd(hour,24,Alert_date)<=GETDATE() and dateadd(hour,24,isnull(Last_reminder_date,'1900-01-01'))<=GETDATE()

--Select * from #temp2


  DECLARE @Approver_name VARCHAR(100),@Approver_Email VARCHAR(100)
  DECLARE CUR_HDR CURSOR FOR 
  Select isnull(R.First_Name,'') + ' ' + isnull(R.Last_Name,'') Approver_name,T.Approver_email from #temp2 T left join Requester R on (R.Email_Address=T.Approver_email)
  Group by Approver_email ,R.Last_Name,R.First_Name
  OPEN CUR_HDR
  FETCH NEXT FROM CUR_HDR INTO @Approver_name,@Approver_Email
  WHILE @@FETCH_STATUS =0 
  BEGIN
  
  Select @Emailsubject=Email_subject,@Emailcontent=Email_content from Email_formats where format_name ='approval_reminder'
 
			  DECLARE @WOID bigint,@SLNO bigint,@TITLE varchar(500),@duebytime varchar(50),@tbl_app varchar(max)=''
			  DECLARE CUR_DTL CURSOR FOR 
						Select Workorderid,SLNO,TITLE,DUEBYTIME from #temp2 T where Approver_email=@Approver_Email
			  OPEN CUR_DTL
			  FETCH NEXT FROM CUR_DTL INTO @WOID,@SLNO,@TITLE,@duebytime
			  WHILE @@FETCH_STATUS =0 
			  BEGIN
					
					Declare @apprequestlink varchar(500) = isnull((Select top 1 App_internal_path from SD_controlfile),'') + '/frm_apprequest.aspx?woid=' + convert(varchar,@WOID) + '&AppSLNO=' + convert(varchar,@SLNO)

					set @tbl_app = @tbl_app + '<tr><td>' +  CONVERT(varchar,@WOID) + '</td><td>' +  @TITLE + '</td><td>' +  CONVERT(varchar(50),@duebytime) + '</td><td><a href="' +  CONVERT(varchar(500),@apprequestlink) + '">click here</a></td></tr>' 
					
					Update WO_approvals set Reminder_count=isnull(Reminder_count,0)+1,Last_reminder_date=GETDATE() where SLNO=@SLNO
			  
			  FETCH NEXT FROM CUR_DTL INTO @WOID,@SLNO,@TITLE,@duebytime
			  END                     
			  CLOSE CUR_DTL
			  DEALLOCATE CUR_DTL
			  
set @Emailcontent=REPLACE(@Emailcontent,'$approvername',isnull(@Approver_name,'')) 
set @Emailcontent=REPLACE(@Emailcontent,'$table_approval',@tbl_app)

if (isnull(@Approver_Email,'')<>'') 
Insert into dbo.SD_email_message(msg_to,msg_group,msg_subject,msgbody,created_on) 
select @Approver_Email,1,replace(@Emailsubject,'''','`'),replace(@Emailcontent,'''','`'),getdate()

FETCH NEXT FROM CUR_HDR INTO @Approver_name,@Approver_Email
END                     
CLOSE CUR_HDR
DEALLOCATE CUR_HDR
----------------------------------------- End -----------------------------------------
End


GO

-- Stored Procedure: sp_send_assigned_alert_to_requester
GO

-- [Sp_send_assigned_emailalert] 384
--Select * from SD_email_message

CREATE Proc [dbo].[sp_send_assigned_alert_to_requester](@WOID bigint)
as
Begin
set nocount on

Declare @Emailsubject varchar(500), @Emailcontent varchar(max),@Duedate varchar(100)
Declare @toemailAddress varchar(200),@requestername varchar(500),@reqtitle varchar(500),@description varchar(max)
Declare @TechnicianName varchar(500),@TechnicianEmail varchar(500),@resolution varchar(max)

Declare @requestlink varchar(500) = isnull((Select top 1 App_internal_path from SD_controlfile),'') + '/frm_ViewRequest.aspx?woID=' + convert(varchar,@WOID)
Select @Emailsubject=Email_subject,@Emailcontent=Email_content from Email_formats where format_name ='assigned_alert_to_requester'

Select @requestername=isnull(R.First_Name,'') + ' ' + isnull(R.Last_Name,''),
	   @reqtitle=isnull(TITLE,''),
	   @TechnicianName=isnull(E.Emp_Name,''),
	   @toemailAddress=isnull(R.Email_Address,''),
	   @description=isnull(DESCRIPTION,''),
	   @reqtitle= ISNULL(TITLE,''),
	   @Duedate= replace(Convert(varchar,DUEBYTIME,106),' ','-') + ' ' + left(Convert(varchar,DUEBYTIME,108),5),
	   @resolution=W.Resolution
from WOrkorder W 
Left Join Requester R on (W.REQUESTERID=R.RequesterId) 
Left Join Technicians T on (T.TECHNICIANID=W.TECHNICIANID) 
Left Join dbo.EMPLOYEE_LIST E on (T.TECHNICIAN_EMPID=E.Emp_id) 
where WORKORDERID=@WOID 

set @Emailsubject=REPLACE(@Emailsubject,'$requestid',convert(varchar,@WOID))
set @Emailsubject=REPLACE(@Emailsubject,'$technician',isnull(@TechnicianName,''))

set @Emailcontent=REPLACE(@Emailcontent,'$requestername',isnull(@requestername,'')) 
set @Emailcontent=REPLACE(@Emailcontent,'$title',isnull(@reqtitle,''))
set @Emailcontent=REPLACE(@Emailcontent,'$requestid',convert(varchar,@WOID))
set @Emailcontent=REPLACE(@Emailcontent,'$description',isnull(@description,''))
set @Emailcontent=REPLACE(@Emailcontent,'$requestlink',isnull(@requestlink,''))
set @Emailcontent=REPLACE(@Emailcontent,'$duebydate',isnull(@Duedate,''))
set @Emailcontent=REPLACE(@Emailcontent,'$resolution',isnull(@resolution,''))
set @Emailcontent=REPLACE(@Emailcontent,'$technician',isnull(@TechnicianName,''))

Insert into dbo.SD_email_message(msg_to,msg_group,msg_subject,msgbody,created_on) 
select @toemailAddress,1,replace(@Emailsubject,'''','`'),replace(@Emailcontent,'''','`'),getdate()

           
End

GO

-- Stored Procedure: Sp_send_assigned_emailalert
GO

--[Sp_send_assigned_emailalert] 384
--Select * from SD_email_message

CREATE Proc [dbo].[Sp_send_assigned_emailalert](@WOID bigint)
as
Begin
set nocount on

Declare @Emailsubject varchar(500), @Emailcontent varchar(max),@Duedate varchar(100)
Declare @toemailAddress varchar(200),@requestername varchar(500),@reqtitle varchar(500),@description varchar(max)
Declare @TechnicianName varchar(500),@TechnicianEmail varchar(500)

Declare @requestlink varchar(500) = isnull((Select top 1 App_internal_path from SD_controlfile),'') + '/frm_ViewRequest.aspx?woID=' + convert(varchar,@WOID)
Select @Emailsubject=Email_subject,@Emailcontent=Email_content from Email_formats where format_name ='request_assigned'

Select @requestername=isnull(R.First_Name,'') + ' ' + isnull(R.Last_Name,''),
	   @reqtitle=isnull(TITLE,''),
	   @TechnicianName=isnull(E.Emp_Name,''),
	   @toemailAddress=isnull(E.email,''),
	   @description=isnull(DESCRIPTION,''),
	   @reqtitle= ISNULL(TITLE,''),
	   @Duedate= replace(Convert(varchar,DUEBYTIME,106),' ','-') + ' ' + left(Convert(varchar,DUEBYTIME,108),5)
from WOrkorder W 
Left Join Requester R on (W.REQUESTERID=R.RequesterId) 
Left Join Technicians T on (T.TECHNICIANID=W.TECHNICIANID) 
Left Join dbo.EMPLOYEE_LIST E on (T.TECHNICIAN_EMPID=E.Emp_id) 
where WORKORDERID=@WOID

set @Emailsubject=REPLACE(@Emailsubject,'$requestid',convert(varchar,@WOID))

set @Emailcontent=REPLACE(@Emailcontent,'$technicianname',isnull(@TechnicianName,'')) 
set @Emailcontent=REPLACE(@Emailcontent,'$requestername',isnull(@requestername,'')) 
set @Emailcontent=REPLACE(@Emailcontent,'$title',isnull(@reqtitle,''))
set @Emailcontent=REPLACE(@Emailcontent,'$requestid',convert(varchar,@WOID))
set @Emailcontent=REPLACE(@Emailcontent,'$description',isnull(@description,''))
set @Emailcontent=REPLACE(@Emailcontent,'$requestlink',isnull(@requestlink,''))
set @Emailcontent=REPLACE(@Emailcontent,'$duebydate',isnull(@Duedate,''))

Insert into dbo.SD_email_message(msg_to,msg_group,msg_subject,msgbody,created_on) 
select @toemailAddress,1,@Emailsubject,@Emailcontent,getdate()

           
End




GO

-- Stored Procedure: sp_send_change_request_alert
GO

 

-- exec sp_send_change_request_alert  3,'Change_Request_completed'
-- exec sp_send_change_request_alert '122', 'Change_Request_UAT_Approver','email_id@lamprell.com'
-- exec sp_send_change_request_alert '122', 'Change_Request_bizapprover','email_id@lamprell.com' 

CREATE Proc [dbo].[sp_send_change_request_alert](
@CRID bigint,
@Alert_Message varchar(50),
@TEmail varchar(150)=''
)
as
Begin
set nocount on

Declare @Emailsubject varchar(500), @Emailcontent varchar(max), @OraTLEmail varchar(255), @LiveImplementerEmail varchar(255)
Declare @toemailAddress varchar(200),@requestername varchar(500),@reqtitle varchar(500),@description varchar(max), 
@CreaterEmail varchar(255), @RequesterEmail varchar(255), @ApproverEmail varchar(255), @ImplementerEmail varchar(255),
@ReviewerEmail varchar(255), @CreaterName varchar(255), @ApproverName varchar(255), @ReviewerName varchar(255),
@ImplementerName varchar(255)
  
Declare @requestlink varchar(500) = isnull((Select top 1 App_internal_path from SD_controlfile),'') + '/ChangeRequestDetails.aspx?ID=' + convert(varchar,@CRID)

Select @Emailsubject=Email_subject,@Emailcontent=Email_content from Email_formats where format_name = @Alert_Message
 
Select @requestername=  (r.First_Name + ' ' + r.Last_Name),
	   @RequesterEmail= r.Email_Address,	
	   @CreaterName=crby.First_Name +' '+ crby.Last_Name,
	   @CreaterEmail=crby.Email_Address,
	   @ApproverName= Temp.Emp_Name,
	   @ApproverEmail=Temp.email,
	   @ReviewerName=revEmp.Emp_Name,	
	   @ReviewerEmail=revEmp.email,	
	   @ImplementerName=imTemp.Emp_Name, 	 	 
	   @ImplementerEmail=imTemp.email, 	   	   
	   @reqtitle=isnull(SUBJECT,''),	 	   
	   @description=isnull(REQUIREMENT,''),
	   @OraTLEmail=OraTLEMP.email,
	   @LiveImplementerEmail=OraProdEMP.email
		  	   
		from Change_Request w
		inner join Requester r on w.REQUESTERID = r.requesterid		 	 
		left join Requester crby on (convert(varchar,crby.RequesterId)=convert(varchar,w.CREATEDBYID))					 
		left join Requester appr on w.CHANGE_APPROVER = appr.requesterid	
		left join Technicians rev on (rev.TECHNICIANID =w.CR_Reviewer)
		left join dbo.EMPLOYEE_LIST revEmp on (rev.TECHNICIAN_EMPID =revEmp.Emp_ID)			
		left join Technicians Tec on (Tec.TECHNICIANID =w.CHANGE_APPROVER)
		left join dbo.EMPLOYEE_LIST Temp on (Tec.TECHNICIAN_EMPID =Temp.Emp_ID)						
		left join Technicians Impl on (Impl.TECHNICIANID =w.Implementer_ID)
		left join dbo.EMPLOYEE_LIST imTemp on (Impl.TECHNICIAN_EMPID =imTemp.Emp_ID)
		left join Technicians OraTL on (OraTL.TECHNICIANID =w.ORA_Tech_Approver)
		left join dbo.EMPLOYEE_LIST OraTLEMP on (OraTL.TECHNICIAN_EMPID =OraTLEMP.Emp_ID)			
		left join Technicians OraProd on (OraProd.TECHNICIANID =w.Live_Implementer)
		left join dbo.EMPLOYEE_LIST OraProdEMP on (OraProd.TECHNICIAN_EMPID =OraProdEMP.Emp_ID)
					
		where 1=1  and
		cr_no=@CRID  order by CREATEDTIME desc


		set @Emailsubject=REPLACE(@Emailsubject,'$requestid',convert(varchar,@CRID))  
		set @Emailsubject=REPLACE(@Emailsubject,'$approvername',isnull(@ApproverName,''))  
		set @Emailsubject=REPLACE(@Emailsubject,'$reviewername',isnull(@ReviewerName,''))  
		
		set @Emailcontent=REPLACE(@Emailcontent,'$requestername',isnull(@CreaterName,'')) 
		set @Emailcontent=REPLACE(@Emailcontent,'$title',isnull(@reqtitle,''))
		set @Emailcontent=REPLACE(@Emailcontent,'$requestid',convert(varchar,@CRID))
		set @Emailcontent=REPLACE(@Emailcontent,'$description',isnull(@description,''))
		set @Emailcontent=REPLACE(@Emailcontent,'$requestlink',isnull(@requestlink,''))
		set @Emailcontent=REPLACE(@Emailcontent,'$approvername',isnull(@ApproverName,''))
		set @Emailcontent=REPLACE(@Emailcontent,'$reviewername',isnull(@ReviewerName,''))
   

		If (@Alert_Message='Change_Request_Ack_Email')
		  Begin
			Set @toemailAddress=@CreaterEmail
		  End
		Else  
		If (@Alert_Message='Change_Request_approval')
		  Begin
			Set @toemailAddress=@ApproverEmail
		  End	
		Else  
		If (@Alert_Message='Change_Request_review')
		  Begin
			Set @toemailAddress=@ReviewerEmail
		  End	  
		Else 
		If (@Alert_Message='Change_Request_Rejected')
		  Begin
			Set @toemailAddress=@CreaterEmail
		  End	  
		Else 		 
		If (@Alert_Message='Change_Request_bizapproval')
		  Begin
			Set @toemailAddress=@ApproverEmail
		  End
		Else  		
		If (@Alert_Message='Change_Request_bizapprover')
		  Begin
			Set @toemailAddress=@TEmail
		  End
		Else  		
		If (@Alert_Message='Change_Request_planning')
		  Begin
			Set @toemailAddress=@ApproverEmail
		  End	
		Else    	
		If (@Alert_Message='Change_Request_implementer')
		  Begin
			Set @toemailAddress=@ImplementerEmail
		  End	
		Else  
		If (@Alert_Message='Change_Request_cab')
		  Begin
			Set @toemailAddress=@TEmail
		  End	
		Else 		
		If (@Alert_Message='Change_Request_UAT_Approver')
		  Begin
			Set @toemailAddress=@TEmail
		  End	
		Else 			
		If (@Alert_Message='Change_Request_implemented')
		  Begin
			Set @toemailAddress=@ApproverEmail
		  End	
		Else
		If (@Alert_Message='Change_Request_planning_OraTech')
		  Begin
			Set @toemailAddress=@OraTLEmail
		  End	

		Else
		If (@Alert_Message='Change_Request_moveto_prod')
		  Begin
			Set @toemailAddress =@LiveImplementerEmail
		  End	
		Else 		
		
		If (@Alert_Message='Change_Request_completion')
		  Begin
			Set @toemailAddress=@CreaterEmail
		  End	
		Else 			
		If (@Alert_Message='Change_Request_completed')
		  Begin
		    --to approver
			Insert into dbo.SD_email_message(msg_to,msg_group,msg_subject,msgbody,created_on,is_send) 
			select @ApproverEmail,1,replace(@Emailsubject,'''','`'),replace(@Emailcontent,'''','`'),getdate(),0
 		    --to reviewer
			Insert into dbo.SD_email_message(msg_to,msg_group,msg_subject,msgbody,created_on,is_send) 
			select @ReviewerEmail,1,replace(@Emailsubject,'''','`'),replace(@Emailcontent,'''','`'),getdate(),0 
  		     
			Set @toemailAddress=@CreaterEmail
		  End			  		  		  	  	  

  Insert into dbo.SD_email_message(msg_to,msg_group,msg_subject,msgbody,created_on,is_send) 
  select @toemailAddress,1,replace(@Emailsubject,'''','`'),replace(@Emailcontent,'''','`'),getdate(),0
          
End
 


















GO

-- Stored Procedure: sp_send_email_on_feedback_alert
GO

-- Exec [sp_send_email_on_feedback_alert]

CREATE Proc [dbo].[sp_send_email_on_feedback_alert]
as
Begin
set nocount on

  DECLARE @WorkorderID bigint
  DECLARE LVCRSR CURSOR FOR 
		Select WORKORDERID from WorkOrder where User_survey_rating='Unhappy' and ISNULL(Is_user_feedback_email_send,0)=0
  OPEN LVCRSR
  FETCH NEXT FROM LVCRSR INTO @WorkorderID
  WHILE @@FETCH_STATUS =0 
  BEGIN
  

				Declare @Emailsubject varchar(500)='', @Emailcontent varchar(max)='',@Duedate varchar(100)='',@Resolveddate varchar(100)=''
				Declare @requestername varchar(500)='',@reqtitle varchar(500)='',@TechnicianName varchar(500)='',@Userrating varchar(20),@User_comments varchar(max)
				Declare @teamlead_name varchar(500),@teamlead_email varchar(200),@TechnicianEmail varchar(200)

				Declare @requestlink varchar(500) = isnull((Select top 1 App_internal_path from SD_controlfile),'') + '/frm_ViewRequest.aspx?woID=' + convert(varchar,@WorkorderID)
				Select @Emailsubject=Email_subject,@Emailcontent=Email_content from Email_formats where format_name ='user_feedback_to_lead'
				
				Select 
						 @requestername=isnull(R.First_Name,'') + ' ' + isnull(R.Last_Name,''),
						 @reqtitle=isnull(TITLE,''),
						 @TechnicianName=isnull(E.Emp_Name,''),
						 @TechnicianEmail=isnull(E.email,''),
						 @Duedate= replace(Convert(varchar,DUEBYTIME,106),' ','-') + ' ' + left(Convert(varchar,DUEBYTIME,108),5),
						 @Resolveddate= replace(Convert(varchar,W.RESOLVEDTIME,106),' ','-') + ' ' + left(Convert(varchar,W.RESOLVEDTIME,108),5),
						 @User_comments=isnull(W.User_survey_comments,''),
						 @Userrating= isnull(w.User_survey_rating,''),
						 @Teamlead_name=isnull(TLE.Emp_Name,''),
						 @teamlead_email=isnull(TLE.email,'')
				from WOrkorder W 
				Left Join Requester R on (W.REQUESTERID=R.RequesterId) 
				Left Join Technicians T on (T.TECHNICIANID=W.TECHNICIANID) 
				Left Join dbo.EMPLOYEE_LIST E on (T.TECHNICIAN_EMPID=E.Emp_id) 
				--Left Join Team_Master TL on (TL.EmpID=T.TECHNICIAN_EMPID) 
				Left Join dbo.EMPLOYEE_LIST TLE on (e.reporting_to_id=TLE.Emp_id) 
				where WORKORDERID=@WorkorderID  

				set @Emailsubject=REPLACE(@Emailsubject,'$requestid',convert(varchar,@WorkorderID))

				set @Emailcontent=REPLACE(@Emailcontent,'$requestid',convert(varchar,@WorkorderID))
				set @Emailcontent=REPLACE(@Emailcontent,'$teamlead_name',isnull(@Teamlead_name,''))	
				set @Emailcontent=REPLACE(@Emailcontent,'$teamlead_email',isnull(@teamlead_email,''))	
				set @Emailcontent=REPLACE(@Emailcontent,'$technicianname',isnull(@TechnicianName,''))
				set @Emailcontent=REPLACE(@Emailcontent,'$requestername',convert(varchar,@requestername))
				set @Emailcontent=REPLACE(@Emailcontent,'$title',isnull(@reqtitle,''))
				set @Emailcontent=REPLACE(@Emailcontent,'$duebydate',isnull(@Duedate,''))
				set @Emailcontent=REPLACE(@Emailcontent,'$resolveddate',isnull(@Resolveddate,''))
				set @Emailcontent=REPLACE(@Emailcontent,'$userrating',isnull(@Userrating,''))
				set @Emailcontent=REPLACE(@Emailcontent,'$usercomments',isnull(@User_comments,''))
				set @Emailcontent=REPLACE(@Emailcontent,'$requestlink',isnull(@requestlink,''))

				if isnull(@teamlead_email,'')<>''
				Begin
					Insert into dbo.SD_email_message(msg_to,msg_group,msg_subject,msgbody,created_on,msg_cc) 
					select @teamlead_email,1,replace(@Emailsubject,'''','`'),replace(isnull(@Emailcontent,''),'''','`'),getdate(),@TechnicianEmail
				End
				
				Update WorkOrder set Is_user_feedback_email_send=1 where ISNULL(Is_user_feedback_email_send,0)=0 and WORKORDERID=@WorkorderID
		 
FETCH NEXT FROM LVCRSR INTO @WorkorderID
END                     
CLOSE LVCRSR
DEALLOCATE  LVCRSR   
        
End






GO

-- Stored Procedure: sp_send_email_on_sla_violation
GO

--  Exec [sp_send_email_on_sla_violation]

CREATE Proc [dbo].[sp_send_email_on_sla_violation]
as
Begin
set nocount on

  DECLARE @WorkorderID bigint,@alertType varchar(1)
  DECLARE LVCRSR CURSOR FOR 
		
		Select WORKORDERID,(case when isnull(sla_violate_alert1,0)=0 and isnull(sla_violate_alert2,0)=0 then '1' 
								 when isnull(sla_violate_alert1,0)=1 and isnull(sla_violate_alert2,0)=0 then '2' end) alertType
		from WorkOrder where isnull(IsScalated,0)=1 
		and ( (isnull(sla_violate_alert1,0)=0 and DUEBYTIME<=GETDATE()) or  (isnull(sla_violate_alert2,0)=0 and dateadd(hour,2,DUEBYTIME)<=GETDATE()) )


  OPEN LVCRSR
  FETCH NEXT FROM LVCRSR INTO @WorkorderID,@alertType 
  WHILE @@FETCH_STATUS =0 
  BEGIN
  

				Declare @Emailsubject varchar(500)='', @Emailcontent varchar(max)='',@Duedate varchar(100)='',@Resolveddate varchar(100)=''
				Declare @requestername varchar(500)='',@reqtitle varchar(500)='',@TechnicianName varchar(500)='',@Userrating varchar(20),@User_comments varchar(max)
				Declare @teamlead_name varchar(500),@teamlead_email varchar(200),@TechnicianEmail varchar(200)

				Declare @requestlink varchar(500) = isnull((Select top 1 App_internal_path from SD_controlfile),'') + '/frm_ViewRequest.aspx?woID=' + convert(varchar,@WorkorderID)
				Select @Emailsubject=Email_subject,@Emailcontent=Email_content from Email_formats where format_name ='sla_violated_alert'
				
				Select 
						 @requestername=isnull(R.First_Name,'') + ' ' + isnull(R.Last_Name,''),
						 @reqtitle=isnull(TITLE,''),
						 @TechnicianName=isnull(E.Emp_Name,''),
						 @TechnicianEmail=isnull(E.email,''),
						 @Duedate= replace(Convert(varchar,DUEBYTIME,106),' ','-') + ' ' + left(Convert(varchar,DUEBYTIME,108),5),
						 @Resolveddate= replace(Convert(varchar,W.RESOLVEDTIME,106),' ','-') + ' ' + left(Convert(varchar,W.RESOLVEDTIME,108),5),
						 @User_comments=isnull(W.User_survey_comments,''),
						 @Userrating= isnull(w.User_survey_rating,''),
						 @Teamlead_name=isnull(TLE.Emp_Name,''),
						 @teamlead_email=isnull(TLE.email,'')
				from WOrkorder W 
				Left Join Requester R on (W.REQUESTERID=R.RequesterId) 
				Left Join Technicians T on (T.TECHNICIANID=W.TECHNICIANID) 
				Left Join dbo.EMPLOYEE_LIST E on (T.TECHNICIAN_EMPID=E.Emp_id) 
				Left Join dbo.EMPLOYEE_LIST TLE on (e.reporting_to_id=TLE.Emp_id) 
				where WORKORDERID=@WorkorderID  and isnull(IsScalated,0)=1



				set @Emailsubject=REPLACE(@Emailsubject,'$requestid',convert(varchar,@WorkorderID))

				set @Emailcontent=REPLACE(@Emailcontent,'$requestid',convert(varchar,@WorkorderID))
				set @Emailcontent=REPLACE(@Emailcontent,'$teamlead_name',isnull(@Teamlead_name,''))	
				set @Emailcontent=REPLACE(@Emailcontent,'$teamlead_email',isnull(@teamlead_email,''))	
				set @Emailcontent=REPLACE(@Emailcontent,'$technicianname',isnull(@TechnicianName,''))
				set @Emailcontent=REPLACE(@Emailcontent,'$requestername',convert(varchar,@requestername))
				set @Emailcontent=REPLACE(@Emailcontent,'$title',isnull(@reqtitle,''))
				set @Emailcontent=REPLACE(@Emailcontent,'$duebydate',isnull(@Duedate,''))
				--set @Emailcontent=REPLACE(@Emailcontent,'$resolveddate',isnull(@Resolveddate,''))
				--set @Emailcontent=REPLACE(@Emailcontent,'$userrating',isnull(@Userrating,''))
				--set @Emailcontent=REPLACE(@Emailcontent,'$usercomments',isnull(@User_comments,''))
				set @Emailcontent=REPLACE(@Emailcontent,'$requestlink',isnull(@requestlink,''))

				if isnull(@teamlead_email,'')<>''
				Begin
					if (@alertType='2') 
						set @teamlead_email=@teamlead_email+';'
						
					--Insert into dbo.SD_email_message(msg_to,msg_group,msg_subject,msgbody,created_on,msg_cc) 
					select @teamlead_email,1,replace(@Emailsubject,'''','`'),replace(isnull(@Emailcontent,''),'''','`'),getdate(),@TechnicianEmail
				End
				
				if (@alertType='1') 
					Update WorkOrder set sla_violate_alert1=1 where ISNULL(sla_violate_alert1,0)=0 and WORKORDERID=@WorkorderID
				else if (@alertType='2') 
					Update WorkOrder set sla_violate_alert2=1 where ISNULL(sla_violate_alert2,0)=0 and WORKORDERID=@WorkorderID


				
	
FETCH NEXT FROM LVCRSR INTO @WorkorderID,@alertType 
END                     
CLOSE LVCRSR
DEALLOCATE  LVCRSR   
        
End






GO

-- Stored Procedure: Sp_send_newreq_emailalert
GO

--[Sp_send_assigned_emailalert] 384

CREATE Proc [dbo].[Sp_send_newreq_emailalert](@WOID bigint)
as
Begin
set nocount on

Declare @Emailsubject varchar(500), @Emailcontent varchar(max),@Duedate varchar(100)
Declare @toemailAddress varchar(200),@requestername varchar(500),@reqtitle varchar(500),@description varchar(max)
Declare @TechnicianName varchar(500),@TechnicianEmail varchar(500)

Declare @requestlink varchar(500) = isnull((Select top 1 App_internal_path from SD_controlfile),'') + '/frm_ViewRequest.aspx?woID=' + convert(varchar,@WOID)
Declare @newrequest_alert varchar(500) = isnull((Select top 1 newrequest_alertemail from SD_controlfile),'')

Select @Emailsubject=Email_subject,@Emailcontent=Email_content from Email_formats where format_name ='technicianAck_EMail'


Select @requestername=isnull(R.First_Name,'') + ' ' + isnull(R.Last_Name,''),
	   @reqtitle=isnull(TITLE,''),
	   @TechnicianName=isnull(E.Emp_Name,''),
	   @toemailAddress=isnull(E.email,''),
	   @description=isnull(DESCRIPTION,''),
	   @reqtitle= ISNULL(TITLE,''),
	   @Duedate= replace(Convert(varchar,DUEBYTIME,106),' ','-') + ' ' + left(Convert(varchar,DUEBYTIME,108),5)
from WOrkorder W 
Left Join Requester R on (W.REQUESTERID=R.RequesterId) 
Left Join Technicians T on (T.TECHNICIANID=W.TECHNICIANID) 
Left Join dbo.EMPLOYEE_LIST E on (T.TECHNICIAN_EMPID=E.Emp_id) 
where WORKORDERID=@WOID

	set @Emailsubject=REPLACE(@Emailsubject,'$requestid',convert(varchar,@WOID))
	set @Emailsubject=REPLACE(@Emailsubject,'$requestername',convert(varchar(300),@TechnicianName))

	set @Emailcontent=REPLACE(@Emailcontent,'$technicianname',isnull(@TechnicianName,'')) 
	set @Emailcontent=REPLACE(@Emailcontent,'$requestername',isnull(@requestername,'')) 
	set @Emailcontent=REPLACE(@Emailcontent,'$title',isnull(@reqtitle,''))
	set @Emailcontent=REPLACE(@Emailcontent,'$requestid',convert(varchar,@WOID))
	set @Emailcontent=REPLACE(@Emailcontent,'$description',isnull(@description,''))
	set @Emailcontent=REPLACE(@Emailcontent,'$requestlink',isnull(@requestlink,''))
	set @Emailcontent=REPLACE(@Emailcontent,'$duebydate',isnull(@Duedate,''))
           
	Insert into dbo.SD_email_message(msg_to,msg_group,msg_subject,msgbody,created_on) 
	select @newrequest_alert,1,replace(@Emailsubject,'''','`'),replace(@Emailcontent,'''','`'),getdate()

           
End

--Select * from SD_controlfile
--Update SD_controlfile Set newrequest_alertemail='sathish.kumar@ali-sons.com'



GO

-- Stored Procedure: Sp_send_reopened_alert
GO


-- [Sp_send_assigned_emailalert] 384
--Select * from SD_email_message

CREATE Proc [dbo].[Sp_send_reopened_alert](@WOID bigint)
as
Begin
set nocount on

Declare @Emailsubject varchar(500), @Emailcontent varchar(max),@Duedate varchar(100)
Declare @toemailAddress varchar(200),@requestername varchar(500),@reqtitle varchar(500),@description varchar(max)
Declare @TechnicianName varchar(500),@TechnicianEmail varchar(500),@resolution varchar(max)

Declare @requestlink varchar(500) = isnull((Select top 1 App_internal_path from SD_controlfile),'') + '/frm_ViewRequest.aspx?woID=' + convert(varchar,@WOID)
Select @Emailsubject=Email_subject,@Emailcontent=Email_content from Email_formats where format_name ='request_reopened'

Select @requestername=isnull(R.First_Name,'') + ' ' + isnull(R.Last_Name,''),
	   @reqtitle=isnull(TITLE,''),
	   @TechnicianName=isnull(E.Emp_Name,''),
	   @toemailAddress=isnull(E.email,''),
	   @description=isnull(DESCRIPTION,''),
	   @reqtitle= ISNULL(TITLE,''),
	   @Duedate= replace(Convert(varchar,DUEBYTIME,106),' ','-') + ' ' + left(Convert(varchar,DUEBYTIME,108),5),
	   @resolution=W.Resolution
from WOrkorder W 
Left Join Requester R on (W.REQUESTERID=R.RequesterId) 
Left Join Technicians T on (T.TECHNICIANID=W.TECHNICIANID) 
Left Join dbo.EMPLOYEE_LIST E on (T.TECHNICIAN_EMPID=E.Emp_id) 
where WORKORDERID=@WOID

set @Emailsubject=REPLACE(@Emailsubject,'$requestid',convert(varchar,@WOID))

set @Emailcontent=REPLACE(@Emailcontent,'$requestername',isnull(@requestername,'')) 
set @Emailcontent=REPLACE(@Emailcontent,'$title',isnull(@reqtitle,''))
set @Emailcontent=REPLACE(@Emailcontent,'$requestid',convert(varchar,@WOID))
set @Emailcontent=REPLACE(@Emailcontent,'$description',isnull(@description,''))
set @Emailcontent=REPLACE(@Emailcontent,'$requestlink',isnull(@requestlink,''))
set @Emailcontent=REPLACE(@Emailcontent,'$duebydate',isnull(@Duedate,''))
set @Emailcontent=REPLACE(@Emailcontent,'$resolution',isnull(@resolution,''))

Insert into dbo.SD_email_message(msg_to,msg_group,msg_subject,msgbody,created_on) 
select @toemailAddress,1,@Emailsubject,@Emailcontent,getdate()

           
End

GO

-- Stored Procedure: Sp_send_request_append_reply
GO


CREATE Proc [dbo].[Sp_send_request_append_reply](@WOID bigint,@EmailSLNO bigint)
as
Begin
set nocount on

Declare @Emailsubject varchar(500), @Emailcontent varchar(max),@Duedate varchar(100)
Declare @toemailAddress varchar(200),@requestername varchar(500),@reqtitle varchar(500),@description varchar(max)
Declare @TechnicianName varchar(500),@TechnicianEmail varchar(500),@resolution varchar(max)

Declare @requestlink varchar(500) = isnull((Select top 1 App_internal_path from SD_controlfile),'') + '/frm_ViewRequest.aspx?woID=' + convert(varchar,@WOID)
Select @Emailsubject=Email_subject,@Emailcontent=Email_content from Email_formats where format_name ='request_append_reply'

Select @requestername=isnull(R.First_Name,'') + ' ' + isnull(R.Last_Name,''),
	   @reqtitle=isnull(TITLE,''),
	   @TechnicianName=isnull(E.Emp_Name,''),
	   @toemailAddress=isnull(E.email,''),
	   --@description=isnull(DESCRIPTION,''),
	   @reqtitle= ISNULL(TITLE,''),
	   @Duedate= replace(Convert(varchar,DUEBYTIME,106),' ','-') + ' ' + left(Convert(varchar,DUEBYTIME,108),5),
	   @resolution=W.Resolution
from WOrkorder W 
Left Join Requester R on (W.REQUESTERID=R.RequesterId) 
Left Join Technicians T on (T.TECHNICIANID=W.TECHNICIANID) 
Left Join dbo.EMPLOYEE_LIST E on (T.TECHNICIAN_EMPID=E.Emp_id) 
where WORKORDERID=@WOID and isnull(ISDELETED,0)=0

Select @description=isnull(Email_body,'') from EWS_received_emails where SLNO=@EmailSLNO

set @Emailsubject=REPLACE(@Emailsubject,'$requestid',convert(varchar,@WOID))
set @Emailcontent=REPLACE(@Emailcontent,'$requestername',isnull(@requestername,'')) 
set @Emailcontent=REPLACE(@Emailcontent,'$title',isnull(@reqtitle,''))
set @Emailcontent=REPLACE(@Emailcontent,'$requestid',convert(varchar,@WOID))
set @Emailcontent=REPLACE(@Emailcontent,'$description',isnull(@description,''))
set @Emailcontent=REPLACE(@Emailcontent,'$requestlink',isnull(@requestlink,''))
set @Emailcontent=REPLACE(@Emailcontent,'$duebydate',isnull(@Duedate,''))
set @Emailcontent=REPLACE(@Emailcontent,'$resolution',isnull(@resolution,''))

if isnull(@toemailAddress,'')<>''
begin
	Insert into dbo.SD_email_message(msg_to,msg_group,msg_subject,msgbody,created_on) 
	select @toemailAddress,1,@Emailsubject,@Emailcontent,getdate()
end
   
End

GO

-- Stored Procedure: Sp_send_requesterack_email
GO

-- Sp_send_requesterack_email '369'


CREATE Proc [dbo].[Sp_send_requesterack_email](@WOID bigint)
as
Begin
set nocount on

Declare @Emailsubject varchar(500), @Emailcontent varchar(max)
Declare @toemailAddress varchar(200),@requestername varchar(500),@reqtitle varchar(500),@is_ack_sent bit

Declare @requestlink varchar(500) = isnull((Select top 1 App_internal_path from SD_controlfile),'') + '/frm_ViewRequest.aspx?woID=' + convert(varchar,@WOID)

Select @Emailsubject=Email_subject,@Emailcontent=Email_content from Email_formats where format_name ='RequesterAck_EMail'

Select @is_ack_sent=isnull(is_ack_sent,0),@requestername=isnull(First_Name,'') + ' ' + isnull(Last_Name,''),
	   @toemailAddress=Email_Address,@reqtitle=isnull(TITLE,'')
from WOrkorder W Left Join Requester R on (W.REQUESTERID=R.RequesterId) where WORKORDERID=@WOID

set @Emailsubject=REPLACE(@Emailsubject,'$requestid',convert(varchar,@WOID))
set @Emailcontent=REPLACE(@Emailcontent,'$requestername',isnull(@requestername,'')) 
set @Emailcontent=REPLACE(@Emailcontent,'$requestid',convert(varchar,@WOID))
set @Emailcontent=REPLACE(@Emailcontent,'$title',isnull(@reqtitle,''))
set @Emailcontent=REPLACE(@Emailcontent,'$requestlink',isnull(@requestlink,''))

if @is_ack_sent =0 
Begin 
Insert into dbo.SD_email_message(msg_to,msg_group,msg_subject,msgbody,created_on) 
select @toemailAddress,1,@Emailsubject,@Emailcontent,getdate()
End

Update WOrkorder set is_ack_sent=1 where WORKORDERID=@WOID
           
End





GO

-- Stored Procedure: Sp_send_resolved_alert
GO


-- [Sp_send_assigned_emailalert] 384

CREATE Proc [dbo].[Sp_send_resolved_alert](@WOID bigint)
as
Begin
set nocount on

Declare @Emailsubject varchar(500), @Emailcontent varchar(max),@Duedate varchar(100)
Declare @toemailAddress varchar(200),@requestername varchar(500),@reqtitle varchar(500),@description varchar(max)
Declare @TechnicianName varchar(500),@TechnicianEmail varchar(500),@resolution varchar(max)

Declare @closerequestlink varchar(500) = isnull((Select top 1 App_internal_path from SD_controlfile),'') + '/CloseWorkOrder.aspx?woID=' + convert(varchar,@WOID)
Declare @requestlink varchar(500) = isnull((Select top 1 App_internal_path from SD_controlfile),'') + '/frm_ViewRequest.aspx?woID=' + convert(varchar,@WOID)

----------------------------------------- End Requester -----------------------------------------
Select @Emailsubject=Email_subject,@Emailcontent=Email_content from Email_formats where format_name ='resolved_request'
Select @requestername=isnull(R.First_Name,'') + ' ' + isnull(R.Last_Name,''),
	   @reqtitle=isnull(TITLE,''),
	   @TechnicianName=isnull(E.Emp_Name,''),
	   @toemailAddress=isnull(R.Email_Address,''),
	   @description=isnull(DESCRIPTION,''),
	   @Duedate= replace(Convert(varchar,DUEBYTIME,106),' ','-') + ' ' + left(Convert(varchar,DUEBYTIME,108),5),
	   @resolution=W.Resolution
from WOrkorder W 
Left Join Requester R on (W.REQUESTERID=R.RequesterId) 
Left Join Technicians T on (T.TECHNICIANID=W.TECHNICIANID) 
Left Join dbo.EMPLOYEE_LIST E on (T.TECHNICIAN_EMPID=E.Emp_id) 
where WORKORDERID=@WOID 
and W.TITLE NOT LIKE '%Phish-Alert%'
and not exists (Select 1 From (Select Top 1 * FROM [dbo].[WO_approvals] where WOID=@WOID  order by Alert_date desc) t where t.Approval_status='R')

set @Emailsubject=REPLACE(@Emailsubject,'$requestid',convert(varchar,@WOID))

set @Emailcontent=REPLACE(@Emailcontent,'$requestername',isnull(@requestername,'')) 
set @Emailcontent=REPLACE(@Emailcontent,'$request_title',isnull(@reqtitle,''))
set @Emailcontent=REPLACE(@Emailcontent,'$requestid',convert(varchar,@WOID))
set @Emailcontent=REPLACE(@Emailcontent,'$description',isnull(@description,''))
set @Emailcontent=REPLACE(@Emailcontent,'$req_closeurl',isnull(@closerequestlink,''))
set @Emailcontent=REPLACE(@Emailcontent,'$duebydate',isnull(@Duedate,''))
set @Emailcontent=REPLACE(@Emailcontent,'$resolution',isnull(@resolution,''))
set @Emailcontent=REPLACE(@Emailcontent,'$RequestLink',isnull(@requestlink,''))


if (isnull(@toemailAddress,'')<>'') and (isnull(@toemailAddress,'')<>(Select Top 1 isnull(Support_email_id,'') + '@' + isnull(Support_email_Domain,'') from SD_controlfile)) and (isnull(@toemailAddress,'')<>(Select top 1 Email_id from SD_controlfile))
Insert into dbo.SD_email_message(msg_to,msg_group,msg_subject,msgbody,created_on) 
select @toemailAddress,1,replace(@Emailsubject,'''','`'),replace(@Emailcontent,'''','`'),getdate()
----------------------------------------- End Requester -----------------------------------------

----------------------------------------- CC users -----------------------------------------
DECLARE @CCusers VARCHAR(8000) 
Select @CCusers= COALESCE(@CCusers + ';', '') + Email_add   from WOrkorder W Inner join EWS_received_toaddress CC on (CC.HSLNO=W.Email_requestid)
where W.WORKORDERID=@WOID and Email_add<>(Select Top 1 isnull(Support_email_id,'') + '@' + isnull(Support_email_Domain,'') from SD_controlfile)
and Email_add<>(Select top 1 Email_id from SD_controlfile)
and W.TITLE NOT LIKE '%Phish-Alert%'
and not exists (Select 1 From (Select Top 1 * FROM [dbo].[WO_approvals] where WOID=@WOID  order by Alert_date desc) t where t.Approval_status='R')

Select @Emailsubject=Email_subject,@Emailcontent=Email_content from Email_formats where format_name ='resolved_cc_user'

set @Emailsubject=REPLACE(@Emailsubject,'$requestid',convert(varchar,@WOID))
set @Emailsubject=REPLACE(@Emailsubject,'$requestername',isnull(@requestername,''))
set @Emailcontent=REPLACE(@Emailcontent,'$requestername',isnull(@requestername,'')) 
set @Emailcontent=REPLACE(@Emailcontent,'$title',isnull(@reqtitle,''))
set @Emailcontent=REPLACE(@Emailcontent,'$requestid',convert(varchar,@WOID))
set @Emailcontent=REPLACE(@Emailcontent,'$description',isnull(@description,''))
set @Emailcontent=REPLACE(@Emailcontent,'$resolution',isnull(@resolution,''))

if isnull(@CCusers,'')<>''
Begin
	Insert into dbo.SD_email_message(msg_to,msg_group,msg_subject,msgbody,created_on) 
	select @CCusers,1,replace(@Emailsubject,'''','`'),replace(@Emailcontent,'''','`'),getdate()
End
----------------------------------------- End CC users -----------------------------------------

           
End



GO

-- Stored Procedure: Sp_send_resolved_alert_toadmin
GO

CREATE Proc [dbo].[Sp_send_resolved_alert_toadmin](@WOID bigint)
as
Begin
set nocount on

--Alter table SD_controlfile add resolved_alertemail varchar(200)


Declare @Emailsubject varchar(500), @Emailcontent varchar(max),@Duedate varchar(100)
Declare @toemailAddress varchar(200),@requestername varchar(500),@reqtitle varchar(500),@description varchar(max)
Declare @TechnicianName varchar(500),@TechnicianEmail varchar(500),@resolution varchar(max)

Declare @closerequestlink varchar(500) = isnull((Select top 1 App_internal_path from SD_controlfile),'') + '/CloseWorkOrder.aspx?woID=' + convert(varchar,@WOID)
Declare @requestlink varchar(500) = isnull((Select top 1 App_internal_path from SD_controlfile),'') + '/frm_ViewRequest.aspx?woID=' + convert(varchar,@WOID)
Set @toemailAddress  = isnull((Select top 1 resolved_alertemail from SD_controlfile),'')

----------------------------------------- End Requester -----------------------------------------
Select @Emailsubject=Email_subject,@Emailcontent=Email_content from Email_formats where format_name ='request_resolved_toadmin'
Select @requestername=isnull(R.First_Name,'') + ' ' + isnull(R.Last_Name,''),
	   @reqtitle=isnull(TITLE,''),
	   @TechnicianName=isnull(E.Emp_Name,''),
	   --@toemailAddress=isnull(R.Email_Address,''),
	   @description=isnull(DESCRIPTION,''),
	   @Duedate= replace(Convert(varchar,DUEBYTIME,106),' ','-') + ' ' + left(Convert(varchar,DUEBYTIME,108),5),
	   @resolution=W.Resolution
from WOrkorder W 
Left Join Requester R on (W.REQUESTERID=R.RequesterId) 
Left Join Technicians T on (T.TECHNICIANID=W.TECHNICIANID) 
Left Join dbo.EMPLOYEE_LIST E on (T.TECHNICIAN_EMPID=E.Emp_id) 
where WORKORDERID=@WOID 
and not exists (Select 1 From (Select Top 1 * FROM [dbo].[WO_approvals] where WOID=@WOID  order by Alert_date desc) t where t.Approval_status='R')

set @Emailsubject=REPLACE(@Emailsubject,'$requestid',convert(varchar,@WOID))

set @Emailcontent=REPLACE(@Emailcontent,'$requestername',isnull(@requestername,'')) 
set @Emailcontent=REPLACE(@Emailcontent,'$title',isnull(@reqtitle,''))
set @Emailcontent=REPLACE(@Emailcontent,'$requestid',convert(varchar,@WOID))
set @Emailcontent=REPLACE(@Emailcontent,'$description',isnull(@description,''))
set @Emailcontent=REPLACE(@Emailcontent,'$req_closeurl',isnull(@closerequestlink,''))
set @Emailcontent=REPLACE(@Emailcontent,'$duebydate',isnull(@Duedate,''))
set @Emailcontent=REPLACE(@Emailcontent,'$resolution',isnull(@resolution,''))
set @Emailcontent=REPLACE(@Emailcontent,'$ticketLink',isnull(@requestlink,''))


--if (isnull(@toemailAddress,'')<>'') and (isnull(@toemailAddress,'')<>(Select Top 1 isnull(Support_email_id,'') + '@' + isnull(Support_email_Domain,'') from SD_controlfile)) and (isnull(@toemailAddress,'')<>(Select top 1 Email_id from SD_controlfile))
Insert into dbo.SD_email_message(msg_to,msg_group,msg_subject,msgbody,created_on) 
select @toemailAddress,1,replace(@Emailsubject,'''','`'),replace(@Emailcontent,'''','`'),getdate()

End
GO

-- Stored Procedure: sp_send_SLA_warning_notification
GO

CREATE proc [dbo].[sp_send_SLA_warning_notification]
As
Begin
set nocount on

Declare @requestlink varchar(500) = isnull((Select top 1 App_internal_path from SD_controlfile),'') + '/frm_ViewRequest.aspx?woID=' 

DECLARE @WOID Bigint,@duedate datetime,@Requester varchar(200),@title varchar(500),@createdtime datetime,@technician varchar(200),@category varchar(200),@subcategory  varchar(200),@technicianid bigint,@Technicianemail varchar(200)
DECLARE @SLA_level Bigint,@Minitues_before bigint,@email_time datetime
Declare @Emailsubject varchar(500),@Emailcontent varchar(max)
DECLARE @Emailid VARCHAR(8000) 

DECLARE WOCREATE CURSOR FOR 

Select WORKORDERID,DUEBYTIME,isnull(R.First_Name,'') + ' ' + isnull(R.Last_Name,'') Requester_Name,TITLE,
replace(Convert(varchar,W.CREATEDTIME,106),' ','-') + ' ' + left(Convert(varchar,W.CREATEDTIME,108),5) as  CREATEDTIME,
E.Emp_Name Technician_name,CD.CATEGORYNAME ,SCD.NAME as SUB_CATEGORYNAME ,W.TECHNICIANID,E.email Technicianemail
from Workorder W 
left Join Requester R on (R.RequesterId=W.REQUESTERID)
Left Join Technicians T on (T.TECHNICIANID=W.TECHNICIANID)
Left Join dbo.EMPLOYEE_LIST E on (E.Emp_id=T.TECHNICIAN_EMPID)
left join CategoryDefinition CD on (CD.CATEGORYID=W.CATEGORYID)
left join SubCategoryDefinition SCD on (SCD.SUBCATEGORYID=W.SUBCATEGORYID)
where isnull(W.STATUSID,-1) in (1,-1) and DUEBYTIME is not null and isnull(IsScalated,0)=0 and DUEBYTIME>=getdate()

OPEN WOCREATE
FETCH NEXT FROM WOCREATE INTO @WOID,@duedate,@Requester,@title,@createdtime,@technician,@category,@subcategory,@technicianid,@Technicianemail 
WHILE @@FETCH_STATUS =0 
BEGIN

------------------------------------
DECLARE WOCREATE1 CURSOR FOR 
Select SLA_Level,Minitues_before,DATEADD(MINUTE,isnull(Minitues_before,0) *-1, @duedate) as EMAIL_TIME from SLA_EscalationLevels SEL 
		   Left join (select * from SLA_workorder_notification_history H 
		   where H.WORKORDERID=@WOID) SWNH on (SEL.SLA_Level=SWNH.LEVELID)
where SWNH.SLNO is null and DATEADD(MINUTE,isnull(Minitues_before,0) *-1, @duedate)<=getdate() and @duedate>=getdate()
OPEN WOCREATE1
FETCH NEXT FROM WOCREATE1 INTO @SLA_level,@Minitues_before,@email_time 
WHILE @@FETCH_STATUS =0 
BEGIN

-----------------------
Select @Emailsubject=Email_subject,@Emailcontent=Email_content from Email_formats where format_name ='SLA_warning'
set @Emailsubject=REPLACE(@Emailsubject,'$reqduedate',isnull(convert(varchar,@duedate),''))
set @Emailsubject=REPLACE(@Emailsubject,'$requestid',convert(varchar,@WOID))

set @Emailcontent=REPLACE(@Emailcontent,'$reqduedate',isnull(convert(varchar,@duedate),''))
set @Emailcontent=REPLACE(@Emailcontent,'$requestername',isnull(@Requester,'')) 
set @Emailcontent=REPLACE(@Emailcontent,'$requestid',convert(varchar,@WOID))
set @Emailcontent=REPLACE(@Emailcontent,'$title',isnull(@title,''))
set @Emailcontent=REPLACE(@Emailcontent,'$requestlink',@requestlink + convert(varchar,@WOID))
set @Emailcontent=REPLACE(@Emailcontent,'$reqcreateddate',isnull(@createdtime,''))
set @Emailcontent=REPLACE(@Emailcontent,'$technicianname',isnull(@technician,''))
set @Emailcontent=REPLACE(@Emailcontent,'$reqcategory',isnull(@category,''))
set @Emailcontent=REPLACE(@Emailcontent,'$reqsubcategory',isnull(@subcategory,''))

-----------------------
set @Emailid=''
Select @Emailid =  COALESCE(@Emailid+ ';','') + E.email from SLA_EscalationMatrix M
Left join Technicians T on (M.Escalate_to=T.TECHNICIANID)
Left join dbo.EMPLOYEE_LIST E on (T.technician_empid=E.Emp_ID)
where Technician_id=@technicianid and SLA_Level=@SLA_level

set @Emailid = isnull(@Emailid,'') + ';' + isnull(@Technicianemail,'')
-----------------------

if ISNULL(@Emailid ,'')<>'' and ISNULL(@Emailid ,'')<>';'
Begin
-----------------------
Insert into dbo.SD_email_message(msg_to,msg_group,msg_subject,msgbody,created_on,Image_path,Approval_SLNO) 
Select @Emailid,1,@Emailsubject,@Emailcontent,GETDATE(),null,null
-----------------------
-----------------------
insert SLA_workorder_notification_history (WORKORDERID,LEVELID)
Select @WOID,@SLA_level
-----------------------
End

FETCH NEXT FROM WOCREATE1 INTO @SLA_level,@Minitues_before,@email_time 
END                     
CLOSE WOCREATE1
DEALLOCATE  WOCREATE1
------------------------------------

FETCH NEXT FROM WOCREATE INTO @WOID,@duedate,@Requester,@title,@createdtime,@technician,@category,@subcategory,@technicianid,@Technicianemail 
END                     
CLOSE WOCREATE
DEALLOCATE  WOCREATE   


Exec [sp_send_email_on_sla_violation] 

End



GO

-- Stored Procedure: Sp_send_task_assigned_emailalert
GO


-- [Sp_send_assigned_emailalert] 384

CREATE Proc [dbo].[Sp_send_task_assigned_emailalert](@Taskid bigint,@WOID bigint)
as
Begin
set nocount on

Declare @Emailsubject varchar(500), @Emailcontent varchar(max)
Declare @toemailAddress varchar(200),@requestername varchar(500),@reqtitle varchar(500),@description varchar(max)
Declare @TechnicianName varchar(500),@TechnicianEmail varchar(500)

Declare @requestlink varchar(500) = isnull((Select top 1 App_internal_path from SD_controlfile),'') + '/frm_ViewRequest.aspx?woID=' + convert(varchar,@WOID) + '&view=taskview&taskid=' + convert(varchar,@Taskid)
Select @Emailsubject=Email_subject,@Emailcontent=Email_content from Email_formats where format_name ='task_assigned_taskowner'

Select @reqtitle=isnull(TD.Task_title,''),
	   @TechnicianName=isnull(E.Emp_Name,''),
	   @toemailAddress=isnull(E.email,''),
	   @description=isnull(TD.Task_description,'')
from WOrkorder W 
inner join TASKDETAILS TD on (TD.WOID=W.WORKORDERID)
Left Join Technicians T on (T.TECHNICIANID=TD.OwnerID) 
Left Join dbo.EMPLOYEE_LIST E on (T.TECHNICIAN_EMPID=E.Emp_id) 
where WORKORDERID=@WOID and TASKID=@Taskid

set @Emailsubject=REPLACE(@Emailsubject,'$tasktitle',isnull(@reqtitle,''))

set @Emailcontent=REPLACE(@Emailcontent,'$owner',isnull(@TechnicianName,'')) 
set @Emailcontent=REPLACE(@Emailcontent,'$tasktitle',isnull(@reqtitle,''))
set @Emailcontent=REPLACE(@Emailcontent,'$taskid',convert(varchar,@Taskid))
set @Emailcontent=REPLACE(@Emailcontent,'$taskdescription',isnull(@description,''))
set @Emailcontent=REPLACE(@Emailcontent,'$tasklink',isnull(@requestlink,''))

Insert into dbo.SD_email_message(msg_to,msg_group,msg_subject,msgbody,created_on) 
select @toemailAddress,1,@Emailsubject,@Emailcontent,getdate()

End


GO

-- Stored Procedure: Sp_send_task_completed_emailalert
GO

-- [Sp_send_assigned_emailalert] 384
--Select * from SD_email_message

CREATE Proc [dbo].[Sp_send_task_completed_emailalert](@Taskid bigint,@WOID bigint,@type varchar(20))
as
Begin
set nocount on

Declare @Emailsubject varchar(500), @Emailcontent varchar(max)
Declare @toemailAddress varchar(200),@requestername varchar(500),@reqtitle varchar(500),@description varchar(max)
Declare @TechnicianName varchar(500),@TechnicianEmail varchar(500)

Declare @requestlink varchar(500) = isnull((Select top 1 App_internal_path from SD_controlfile),'') + '/frm_ViewRequest.aspx?woID=' 
+ convert(varchar,@WOID) + (case when @type='task_closed_all' then '' else '&view=taskview&taskid=' + convert(varchar,@Taskid) end)

Select @Emailsubject=Email_subject,@Emailcontent=Email_content from Email_formats where format_name =@type

Select @reqtitle=isnull(TD.Task_title,''),
	   @TechnicianName=isnull(E.Emp_Name,''),
	   @toemailAddress=isnull(E.email,''),
	   @description=isnull(TD.Task_description,'')
from WOrkorder W 
inner join TASKDETAILS TD on (TD.WOID=W.WORKORDERID)
Left Join Technicians T on (T.TECHNICIANID=W.TECHNICIANID) 
Left Join dbo.EMPLOYEE_LIST E on (T.TECHNICIAN_EMPID=E.Emp_id) 
where WORKORDERID=@WOID and TASKID=@Taskid

set @Emailsubject=REPLACE(@Emailsubject,'$tasktitle',isnull(@reqtitle,''))
set @Emailsubject=REPLACE(@Emailsubject,'$requestid',CONVERT(varchar,@WOID))

set @Emailcontent=REPLACE(@Emailcontent,'$associatedowner',isnull(@TechnicianName,'')) 
set @Emailcontent=REPLACE(@Emailcontent,'$tasktitle',isnull(@reqtitle,''))
set @Emailcontent=REPLACE(@Emailcontent,'$requestid',CONVERT(varchar,@WOID))
set @Emailcontent=REPLACE(@Emailcontent,'$taskid',convert(varchar,@Taskid))
set @Emailcontent=REPLACE(@Emailcontent,'$taskdescription',isnull(@description,''))
set @Emailcontent=REPLACE(@Emailcontent,'$tasklink',isnull(@requestlink,''))

Insert into dbo.SD_email_message(msg_to,msg_group,msg_subject,msgbody,created_on) 
select @toemailAddress,1,@Emailsubject,@Emailcontent,getdate()

End


GO

-- Stored Procedure: sp_service_desk_listings
GO

-- =============================================  
-- Author:  <Author,,Name>  
-- Create date: <Create Date,,>  
-- Description: <Description,,>  
-- =============================================  

CREATE PROCEDURE [dbo].[sp_service_desk_listings]  
 @CatId  int = 0,  
 @Sub_CatId int = 0,  
 @TechGr_Id int = 0,  
 @Action  varchar(50),  
 @Service_cat int=0  
AS  
BEGIN  
 -- SET NOCOUNT ON added to prevent extra result sets from  
 -- interfering with SELECT statements.  
 SET NOCOUNT ON;  
  
    if(@Action = 'request_type')  
  begin  
   Select '' as Value,'' as Texxt  
   Union  
   select Convert(varchar,d.REQUESTTYPEID) as Value, d.NAME as Texxt  
   from RequestTypeDefinition d  
   order by Texxt  
  End  
 else if(@Action = 'impact')  
  begin  
   Select '' as Value,'' as Texxt  
   Union  
   select Convert(varchar,i.IMPACTID) as Value, i.NAME as Texxt  
   from ImpactDefinition i  
   order by Texxt  
  end  
 else if(@Action = 'status')  
  begin  
   Select '' as Value,'' as Texxt  
   Union  
   select Convert(varchar,s.STATUSID) as Value, s.STATUSNAME as Texxt  
   from StatusDefinition s where isnull(Isdeleted,0)=0  
   order by Texxt  
  end  
  else if(@Action = 'status_no_close')  
  begin
   Select '' as Value,'' as Texxt  
   Union  
   select Convert(varchar,s.STATUSID) as Value, s.STATUSNAME as Texxt  
   from StatusDefinition s where isnull(Isdeleted,0)=0  and s.STATUSID not in (3)
   order by Texxt  
  end
 else if(@Action = 'task_status')  
  begin  
   Select '' as Value,'' as Texxt  
   Union  
   select Convert(varchar,s.STATUSID) as Value, s.STATUSNAME as Texxt  from StatusDefinition s  where s.STATUSID in (1,2,3)
   order by Texxt  
  end  
 else if(@Action = 'urgency')  
  begin  
   Select '' as Value,'' as Texxt  
   Union  
   select Convert(varchar,u.URGENCYID) as Value, u.NAME as Texxt  
   from UrgencyDefinition u  
   order by Texxt  
  end  
 else if(@Action = 'mode')  
  begin  
   Select '' as Value,'' as Texxt  
   Union  
   select Convert(varchar,m.MODEID) as Value, m.MODENAME as Texxt  
   from ModeDefinition m  
   order by Texxt  
  end  
 else if(@Action = 'priority')  
  begin  
   Select '' as Value,'' as Texxt  
   Union  
   select Convert(varchar,p.PRIORITYID) as Value, p.PRIORITYNAME as Texxt  
   from PriorityDefinition p  
   order by Texxt  
  end  
 else if(@Action = 'issue_category')  
  begin  
   Select '' as Value,'' as Texxt  
   Union  
   select Convert(varchar,i.ISSUECATEGORYID) as Value, i.NAME as Texxt  
   from Issue_category i  
   order by Texxt  
  end  
 else if(@Action = 'site')  
  begin  
   Select '' as Value,'' as Texxt  
   Union  
   select Convert(varchar,i.SITEID) as Value, i.SITENAME as Texxt  
   from SiteDefinition i  
   order by Texxt  
  end  
 else if(@Action = 'category')  
  begin  
   Select '' as Value,'' as Texxt  
   Union  
   select Convert(varchar,c.CATEGORYID) as Value, c.CATEGORYNAME as Texxt  
   from CategoryDefinition c  
   order by Texxt  
  end  
 else if(@Action = 'group')  
  begin  
   Select '' as Value,'' as Texxt  
   Union  
   select Convert(varchar,d.TECHNICIANGROUPID) as Value, d.TECHNICIANGROUPNAME as Texxt  
   from TechnicianGroupDefinition d  
   order by Texxt  
  end  
 else if(@Action = 'subcategory')  
  begin  
   Select '' as Value,'' as Texxt  
   Union  
   select Convert(varchar,s.SUBCATEGORYID) as Value, s.NAME as Texxt  
   from SubCategoryDefinition s  
   where s.CATEGORYID = @CatId  
   order by Texxt  
  end  
 else if(@Action = 'technician')  
  begin  
   
	Select '' as Value,'' as Texxt,'' as TECHNICIAN_EMPID
	Union
	select Distinct   Convert(varchar,t.TECHNICIANID) as Value, e.Emp_Name as Texxt, t.TECHNICIAN_EMPID
	from  Technicians t
	left outer join Technician_group_mapping TMAP on (t.TECHNICIANID=Tmap.TECHNICIANID)
	left outer join dbo.EMPLOYEE_LIST e on t.TECHNICIAN_EMPID = e.Emp_ID
	where isnull(e.emp_name,'')<>'' and
	-- Not exists(select * from LamprellHRM.dbo.leave_details where emp_id=t.TECHNICIAN_EMPID and (CONVERT(date,getdate()) between CONVERT(date,From_Date) and CONVERT(date,To_Date))) and   
	((TMAP.TECHNICIANGROUPID = @TechGr_Id) or @TechGr_Id=0) 
	and isnull(ISDELETED,0)=0
	order by Texxt;
   
  end  
   else if(@Action = 'technician_search')  
  begin  
   
   Select '' as Value,'' as Texxt,'' as TECHNICIAN_EMPID  
   Union  
   select Distinct Convert(varchar,t.TECHNICIANID) as Value, e.Emp_Name as Texxt, t.TECHNICIAN_EMPID  
   from Technicians t  
   left outer join Technician_group_mapping TMAP on (t.TECHNICIANID=Tmap.TECHNICIANID)  
   left outer join dbo.EMPLOYEE_LIST e on t.TECHNICIAN_EMPID = e.Emp_ID  
   where ((TMAP.TECHNICIANGROUPID = @TechGr_Id) or @TechGr_Id=0) and isnull(ISDELETED,0)=0  
   and isnull(e.emp_name,'')<>''
   order by Texxt;  

   end
 else if(@Action = 'item')  
  begin  
   Select '' as Value,'' as Texxt  
   Union  
   select Convert(varchar,i.ITEMID) as Value, i.NAME as Texxt  
   from ItemDefinition i  
   where i.SUBCATEGORYID = @Sub_CatId  
   order by Texxt  
  end  
 Else if(@Action = 'service_cat')  
  begin  
   Select '' as Value,'' as Texxt  
   Union  
   select Convert(varchar,s.ServiceCategoryID) as Value, s.ServiceCategory_name as Texxt  
   from ServiceCategoryDefinition s  
   order by Texxt;  
  end  
 Else if(@Action = 'service_template')  
  begin  
   Select '' as Value,'' as Texxt  
   Union  
   select Convert(varchar,s.TEMPLATEID) as Value, s.TEMPLATENAME as Texxt  
   from Service_TemplateList s  
   where ((s.PARENT_SERVICE = @Service_cat) or @Service_cat=0)  
   order by Texxt;  
  end  
 else if(@Action = 'user_support_loc')  
  begin  
   Select '' as Value,'' as Texxt  
   Union  
   select Convert(varchar,i.SITEID) as Value, i.SITENAME as Texxt  
   from SiteDefinition i  
   order by Texxt;  
  end  
 else if(@Action = 'project_name')  
  begin  
   Select '' as Value,'' as Texxt  
   Union  
   select Convert(varchar,p.ProjectID) as Value, p.Project_name as Texxt  
   from ProjectDefinition p  
   order by Texxt;  
  end  
    
 else if(@Action = 'cr_type')  
  begin  
   Select '' as Value,'' as Texxt  
   Union  
   SELECT Convert(varchar,CR_ID) as Value,  
   cr_type_name  Texxt  FROM Change_Request_Types   order by Texxt  
  end     
   else if(@Action = 'cr_sd_ticket_nos')  
  begin  
   Select '' as Value,'' as Texxt  
   Union  
   SELECT Convert(varchar,w.WORKORDERID) as Value,  
      Convert(varchar,w.WORKORDERID) + '-' + TITLE FROM WorkOrder w where   
      STATUSID=901   order by Value  
  end   
 else if(@Action = 'ticket_nos')  
  begin  
   Select '' as Value,'' as Texxt  
   Union  
   SELECT Convert(varchar,w.WORKORDERID) as Value,  
      Convert(varchar,w.WORKORDERID) + '-' + TITLE FROM WorkOrder w order by Value  
  end    
END  
  
  


GO

-- Stored Procedure: sp_servicedesk_dashboard
GO

--  Exec [sp_servicedesk_dashboard] 'dash_summary', '00000247', '2021'
--	Exec [sp_servicedesk_dashboard] 'survey_summary', 'sathish.kumar', '2021'
--  Exec [sp_servicedesk_dashboard] 'servicedesk_det', 'sathish.kumar', '2021'
--  Exec [sp_servicedesk_dashboard] 'changereq_det', 'sathish.kumar', '2021'


CREATE PROCEDURE [dbo].[sp_servicedesk_dashboard]  
 @chartTyp   varchar(50) = null,  
 @struser   varchar(20),
 @stryear   int
AS  
BEGIN  
SET NOCOUNT ON;  
  
  if(@chartTyp = 'dash_summary')  
  Begin  

  Declare @changereq_cnt as bigint;
  Declare @changereqclosed_cnt as bigint;
  Declare @changereqawait_cnt as bigint;

  Select @changereqclosed_cnt=sum(case when isnull(CR_stage,'')='completed' then 1 else 0 end),
		 @changereq_cnt =sum(case when isnull(CR_stage,'') not in ('completed','bizapproval') then 1 else 0 end),
		 @changereqawait_cnt=sum(case when isnull(CR_stage,'')='bizapproval' then 1 else 0 end)
  from Change_Request where 
  CREATEDTIME>=convert(date,convert(date,convert(varchar,year(getdate())) + '-01-01') )


  
Declare @varCnt as bigint;
Declare @varUsertyp as varchar(200);

if exists (Select TECHNICIAN_EMPID from VW_technicians where TECHNICIAN_EMPID=@struser and isnull(ISDELETED,0)=0)
   Begin
   set @varCnt = isnull((Select count(WORKORDERID) from v_WorkDetail where technician_empid=@struser and STATUSID in (1,2) ),0)
   if @varCnt=0
		set @varUsertyp= 'No pending tickets';
   else
		set @varUsertyp= convert(varchar,isnull(@varCnt,0)) + ' Pending ' + (case when convert(varchar,isnull(@varCnt,0)) >1 then 'tickets' else 'ticket' end) ;
   End
else
   Begin
   set @varCnt = (Select count(WORKORDERID)  from v_WorkDetail where REQUESTER_Emp_ID=@struser and STATUSID in (1,2) )
  
      if @varCnt=0
		 set @varUsertyp= '';
	  else
		 set @varUsertyp=  + 'Your ' + convert(varchar,isnull(@varCnt,0)) + (case when convert(varchar,isnull(@varCnt,0)) >1 then ' tickets are' else ' ticket is' end) + ' open';
   End


  Select 
		 @stryear _year,
		 In_progress_cnt,
		 Onhold_cnt,
		 Resolved_cnt,
		 Closed_cnt,
		 Total_cnt,
		 @changereq_cnt as changereq_cnt,
		 @changereqclosed_cnt as changereqclosed_cnt,
		 @changereqawait_cnt as changereqawait_cnt,
		 round((Convert(float,In_progress_cnt)/Convert(float,Total_cnt))*100,2) as In_progress_per,
		 round((Convert(float,Onhold_cnt)/Convert(float,Total_cnt))*100,2) as Onhold_per,
		 round((Convert(float,Resolved_cnt)/Convert(float,Total_cnt))*100,2) as Resolved_per,
		 round((Convert(float,Closed_cnt)/Convert(float,Total_cnt))*100,2) as Closed_per,
		 @varUsertyp as homepage_count
	from (Select sum(Case when (([STATUSNAME] ='Onhold' and dbo.Fun_getWO_approval_status(w.WORKORDERID)<>'Pending Approval' and isnull(is_waiting_clrfc,0)=0) or [STATUSNAME] ='In Progress' or [STATUSNAME] ='Resolved') then 1 else 0 end) as In_progress_cnt,
			 sum(Case when ([STATUSNAME] ='Onhold' and (dbo.Fun_getWO_approval_status(w.WORKORDERID)='Pending Approval' or isnull(is_waiting_clrfc,0)=1)) then 1 else 0 end) as Onhold_cnt,
			 sum(Case when STATUSNAME='Resolved' then 1 else 0 end) as Resolved_cnt,
			 sum(Case when STATUSNAME in ('Completed') then 1 else 0 end) as Closed_cnt,
			 sum(Case when STATUSNAME in ('Completed' ,'Resolved','Onhold', 'In Progress') then 1 else 0 end) Total_cnt
	  from [v_WorkDetail] w where 
	  --year(CREATEDTIME)='2021'
	  convert(date,CREATEDTIME)>=convert(date,convert(date,convert(varchar,year(getdate())) + '-01-01') )
	  ) tbl


  End
  if(@chartTyp = 'survey_summary')  
  Begin

		Select 
			@stryear _year,
			Happy_cnt, 
			Unhappy_cnt,
			Neutral_cnt,
			total_cnt,
			SLA_cnt,
			round((Convert(float,Happy_cnt)/Convert(float,total_cnt))*100,2) as Happy_per,
			round((Convert(float,Neutral_cnt)/Convert(float,total_cnt))*100,2) as Neutral_per,
			round((Convert(float,Unhappy_cnt)/Convert(float,total_cnt))*100,2) as Unhappy_per,
			round((Convert(float,SLA_cnt)/Convert(float,total_cnt_for_sla))*100,2) as SLA_per
			
		from (
		Select 
		sum(case when User_survey_rating='Happy' then 1 else 0 end) Happy_cnt,
		sum(case when User_survey_rating='Unhappy' then 1 else 0 end) Unhappy_cnt,
		sum(case when User_survey_rating='Neutral' then 1 else 0 end) Neutral_cnt,
		sum(case when User_survey_rating is not null then 1 else 0 end) total_cnt,
		--sum(case when CREATEDTIME>='2021-06-01' then 1 else 0 end) total_cnt_for_sla,
		sum(case when TECHNICIAN_EMPID is not null then 1 else 0 end) total_cnt_for_sla,
		sum(case when SLA_Violations='Y' and CREATEDTIME>='2021-06-01' then 1 else 0 end) SLA_cnt
		from [v_WorkDetail] 
		where convert(date,CREATEDTIME)>=convert(date,convert(date,convert(varchar,year(getdate())) + '-01-01') )
		) tbl

  End
  if(@chartTyp = 'servicedesk_det')  
  Begin

		select  
			   [WORKORDERID]
			  ,[TITLE]
			  ,REQUESTERID
			  ,REQUESTERNAME
			  ,REQUESTER_EMAIL
			  ,isnull([REQUESTER_Department],Usersupport_location_name) as REQUESTER_Department
			  ,[REQUESTER_Emp_ID]
			  ,isnull([AssignedTo],'Not Assigned') as AssignedTo
			  ,isnull(SITENAME,'') as SITENAME
			  ,[DueDate]
			  ,(case when (([STATUSNAME] ='Onhold' and dbo.Fun_getWO_approval_status(w.WORKORDERID)<>'Pending Approval' and isnull(is_waiting_clrfc,0)=0) or [STATUSNAME] ='In Progress' or [STATUSNAME] ='Resolved') 
					 then 'Open' 
					 when ([STATUSNAME] ='Onhold' and (dbo.Fun_getWO_approval_status(w.WORKORDERID)='Pending Approval' or isnull(is_waiting_clrfc,0)=1)) then 'Waiting for Clarification' 
					 when [STATUSNAME] ='Completed' then 'Closed' else [STATUSNAME] end) as STATUSNAME
			  ,[CREATEDBYID]
			  ,isnull([CREATEDBY_NAME],REQUESTERNAME) as CREATEDBY_NAME
			  ,[CREATEDTIME]
			  ,[PRIORITYNAME]
			  ,REQUESTTYPE_NAME
			  ,isnull(CATEGORYNAME,'Miscellaneous') as CATEGORYNAME
			  ,case when rtrim(ltrim(isnull(SUBCATEGORYNAME,'Miscellaneous')))='' then 'Miscellaneous' else isnull(SUBCATEGORYNAME,'Miscellaneous') end as SUBCATEGORYNAME
			  ,isnull(TEMPLATENAME,'Miscellaneous') as TEMPLATENAME
			  ,ResolvedDate
			  ,isnull(User_survey_rating,'') as User_survey_rating
			  ,User_survey_comments
			  ,technician_empid
			  ,isnull(SLA_Violations,'N') as SLA_Violations
			  ,isnull(STATUSNAME,'') Actual_status
		from [v_WorkDetail] w where 
		convert(date,CREATEDTIME)>=convert(date,convert(date,convert(varchar,year(getdate())) + '-01-01') )
		and [STATUSNAME] not in ('Moved to Change Request','Unassigned')
		--and isnull(Usersupport_location_name,'')<>''


  End
  if(@chartTyp = 'changereq_det')  
  Begin

			SELECT CR_NO as cr_no
				  ,[SUBJECT] as title
				  ,[CR_Type_Name] as cr_type_name
				  ,REQUESTERID as REQUESTERID
				  ,[REQUESTERNAME]  as REQUESTERNAME
				  ,[REQUESTER_EMAIL] as REQUESTER_EMAIL 
				  ,[REQUESTER_Department] as REQUESTER_Department
				  ,[REQUESTER_Emp_ID] as REQUESTER_Emp_ID
				  ,isnull(t.Emp_Name,'Unassigned') as [AssignedTo]
				  ,t.TECHNICIAN_EMPID AssignedTo_EmpID
				  ,[CREATEDTIME] as CREATEDTIME 
				  ,[PRIORITYNAME] as PRIORITYNAME
				  ,[URGENCY_DESCRIPTION]
				  ,[CATEGORYNAME]
				  ,[SUBCATEGORYNAME]
				  ,[ITEMNAME]
				  ,[SD_TICKET_NO]
				  ,[cr_stage_name] as STATUSNAME
				  ,[cr_technician_id]
					FROM [dbo].[v_changeRequests] C
			  left join VW_technicians T on (C.cr_technician_id=T.TECHNICIANID)
			  where convert(date,CREATEDTIME)>=convert(date,convert(date,convert(varchar,year(getdate())) + '-01-01') )

  End
  if(@chartTyp = 'sd_closed_created')  
  Begin

		Select 
		convert(varchar,Day(CREATEDTIME)) + '-' + datename(month,CREATEDTIME) _datename,
		count(WORKORDERID) as cnt_created,
		sum(case when convert(date,ResolvedDate)=convert(date,CREATEDTIME) then 1 else 0 end) as cnt_resolved
		from v_WorkDetail where convert(date,CREATEDTIME)<=convert(date,getdate()) and 
		convert(date,CREATEDTIME)>=convert(date,dateadd(day,-29,getdate()))
		Group by month(CREATEDTIME),Day(CREATEDTIME),datename(month,CREATEDTIME)
		Order by month(CREATEDTIME),Day(CREATEDTIME)

  End
	  
End


GO

-- Stored Procedure: sp_servicedesk_dashboard_test
GO
  
    
--  Exec [sp_servicedesk_dashboard] 'dash_summary', '00000247', '2021'    
-- Exec [sp_servicedesk_dashboard] 'survey_summary', 'sathish.kumar', '2021'    
--  Exec [sp_servicedesk_dashboard] 'servicedesk_det', 'sathish.kumar', '2021'    
--  Exec [sp_servicedesk_dashboard] 'changereq_det', 'sathish.kumar', '2021'    
    
    
CREATE  PROCEDURE [dbo].[sp_servicedesk_dashboard_test]      
 @chartTyp   varchar(50) = null,      
 @struser   varchar(20),    
 @stryear   int    
AS      
BEGIN      
SET NOCOUNT ON;      
  
  set @stryear = 2024
  
DECLARE @STDT DATETIME   
DECLARE @ENDDT DATETIME   
  
SET @STDT = CAST(CAST(@stryear AS VARCHAR) + '-01-01' AS DATETIME)  
SET @ENDDT = DATEADD(DAY,1,CAST(CAST(@stryear AS VARCHAR) + '-12-31' AS DATETIME))  
  
IF @ENDDT > GETDATE() SET @ENDDT = CAST(GETDATE() AS DATETIME)  
  
   PRINT @STDT  
   PRINT @ENDDT   
     
  if(@chartTyp = 'dash_summary')      
  Begin      
    
  Declare @changereq_cnt as bigint;    
  Declare @changereqclosed_cnt as bigint;    
  Declare @changereqawait_cnt as bigint;    
    
  Select @changereqclosed_cnt=sum(case when isnull(CR_stage,'')='completed' then 1 else 0 end),    
   @changereq_cnt =sum(case when isnull(CR_stage,'') not in ('completed','bizapproval') then 1 else 0 end),    
   @changereqawait_cnt=sum(case when isnull(CR_stage,'')='bizapproval' then 1 else 0 end)    
  from Change_Request where     
 -- CREATEDTIME>=convert(date,convert(date,convert(varchar,year(getdate())) + '-01-01') )   
  CREATEDTIME>=@STDT AND  CREATEDTIME < @ENDDT  
    
    
      
Declare @varCnt as bigint;    
Declare @varUsertyp as varchar(200);    
    
if exists (Select TECHNICIAN_EMPID from VW_technicians where TECHNICIAN_EMPID=@struser and isnull(ISDELETED,0)=0)    
   Begin    
   set @varCnt = isnull((Select count(WORKORDERID) from v_WorkDetail where technician_empid=@struser and STATUSID in (1,2) ),0)    
   if @varCnt=0    
  set @varUsertyp= 'No pending tickets';    
   else    
  set @varUsertyp= convert(varchar,isnull(@varCnt,0)) + ' Pending ' + (case when convert(varchar,isnull(@varCnt,0)) >1 then 'tickets' else 'ticket' end) ;    
   End    
else    
   Begin    
   set @varCnt = (Select count(WORKORDERID)  from v_WorkDetail where REQUESTER_Emp_ID=@struser and STATUSID in (1,2) )    
      
      if @varCnt=0    
   set @varUsertyp= '';    
   else    
   set @varUsertyp=  + 'Your ' + convert(varchar,isnull(@varCnt,0)) + (case when convert(varchar,isnull(@varCnt,0)) >1 then ' tickets are' else ' ticket is' end) + ' open';    
   End    
    
    
  Select     
   @stryear _year,    
   In_progress_cnt,    
   Onhold_cnt,    
   Resolved_cnt,    
   Closed_cnt,    
   Total_cnt,    
   @changereq_cnt as changereq_cnt,    
   @changereqclosed_cnt as changereqclosed_cnt,    
   @changereqawait_cnt as changereqawait_cnt,    
   round((Convert(float,In_progress_cnt)/Convert(float,Total_cnt))*100,2) as In_progress_per,    
   round((Convert(float,Onhold_cnt)/Convert(float,Total_cnt))*100,2) as Onhold_per,    
   round((Convert(float,Resolved_cnt)/Convert(float,Total_cnt))*100,2) as Resolved_per,    
   round((Convert(float,Closed_cnt)/Convert(float,Total_cnt))*100,2) as Closed_per,    
   @varUsertyp as homepage_count    
 from (Select sum(Case when (([STATUSNAME] ='Onhold' and dbo.Fun_getWO_approval_status(w.WORKORDERID)<>'Pending Approval' and isnull(is_waiting_clrfc,0)=0) or [STATUSNAME] ='In Progress' or [STATUSNAME] ='Resolved') then 1 else 0 end) as In_progress_cnt, 
  
   
    sum(Case when ([STATUSNAME] ='Onhold' and (dbo.Fun_getWO_approval_status(w.WORKORDERID)='Pending Approval' or isnull(is_waiting_clrfc,0)=1)) then 1 else 0 end) as Onhold_cnt,    
    sum(Case when STATUSNAME='Resolved' then 1 else 0 end) as Resolved_cnt,    
    sum(Case when STATUSNAME in ('Completed') then 1 else 0 end) as Closed_cnt,    
    sum(Case when STATUSNAME in ('Completed' ,'Resolved','Onhold', 'In Progress') then 1 else 0 end) Total_cnt    
   from [v_WorkDetail] w where     
   --year(CREATEDTIME)='2021'   
     
   ---convert(date,CREATEDTIME)>=convert(date,convert(date,convert(varchar,year(getdate())) + '-01-01') )    
  
   CREATEDTIME>=@STDT AND  CREATEDTIME < @ENDDT  
  
   ) tbl    
    
    
  End    
  if(@chartTyp = 'survey_summary')      
  Begin    
    
  Select     
   @stryear _year,    
   Happy_cnt,     
   Unhappy_cnt,    
   Neutral_cnt,    
   total_cnt,    
   SLA_cnt,    
   round((Convert(float,Happy_cnt)/Convert(float,total_cnt))*100,2) as Happy_per,    
   round((Convert(float,Neutral_cnt)/Convert(float,total_cnt))*100,2) as Neutral_per,    
   round((Convert(float,Unhappy_cnt)/Convert(float,total_cnt))*100,2) as Unhappy_per,    
   round((Convert(float,SLA_cnt)/Convert(float,total_cnt_for_sla))*100,2) as SLA_per    
       
  from (    
  Select     
  sum(case when User_survey_rating='Happy' then 1 else 0 end) Happy_cnt,    
  sum(case when User_survey_rating='Unhappy' then 1 else 0 end) Unhappy_cnt,    
  sum(case when User_survey_rating='Neutral' then 1 else 0 end) Neutral_cnt,    
  sum(case when User_survey_rating is not null then 1 else 0 end) total_cnt,    
  --sum(case when CREATEDTIME>='2021-06-01' then 1 else 0 end) total_cnt_for_sla,    
  sum(case when TECHNICIAN_EMPID is not null then 1 else 0 end) total_cnt_for_sla,    
  sum(case when SLA_Violations='Y' and CREATEDTIME>='2021-06-01' then 1 else 0 end) SLA_cnt    
  from [v_WorkDetail]    
    
  where 1=1 AND   
   CREATEDTIME>=@STDT AND  CREATEDTIME < @ENDDT  
  ---convert(date,CREATEDTIME)>=convert(date,convert(date,convert(varchar,year(getdate())) + '-01-01') )   
    
  ) tbl    
    
  End    
  if(@chartTyp = 'servicedesk_det')      
  Begin    
    
  select      
      [WORKORDERID]    
     ,[TITLE]    
     ,REQUESTERID    
     ,REQUESTERNAME    
     ,REQUESTER_EMAIL    
     ,isnull([REQUESTER_Department],Usersupport_location_name) as REQUESTER_Department    
     ,[REQUESTER_Emp_ID]    
     ,isnull([AssignedTo],'Not Assigned') as AssignedTo    
     ,isnull(SITENAME,'') as SITENAME    
     ,[DueDate]    
     ,(case when (([STATUSNAME] ='Onhold' and dbo.Fun_getWO_approval_status(w.WORKORDERID)<>'Pending Approval' and isnull(is_waiting_clrfc,0)=0) or [STATUSNAME] ='In Progress' or [STATUSNAME] ='Resolved')     
      then 'Open'     
      when ([STATUSNAME] ='Onhold' and (dbo.Fun_getWO_approval_status(w.WORKORDERID)='Pending Approval' or isnull(is_waiting_clrfc,0)=1)) then 'Waiting for Clarification'     
      when [STATUSNAME] ='Completed' then 'Closed' else [STATUSNAME] end) as STATUSNAME    
     ,[CREATEDBYID]    
     ,isnull([CREATEDBY_NAME],REQUESTERNAME) as CREATEDBY_NAME    
     ,[CREATEDTIME]    
     ,[PRIORITYNAME]    
     ,REQUESTTYPE_NAME    
     ,isnull(CATEGORYNAME,'Miscellaneous') as CATEGORYNAME    
     ,case when rtrim(ltrim(isnull(SUBCATEGORYNAME,'Miscellaneous')))='' then 'Miscellaneous' else isnull(SUBCATEGORYNAME,'Miscellaneous') end as SUBCATEGORYNAME    
     ,isnull(TEMPLATENAME,'Miscellaneous') as TEMPLATENAME    
     ,ResolvedDate    
     ,isnull(User_survey_rating,'') as User_survey_rating    
     ,User_survey_comments    
     ,technician_empid    
     ,isnull(SLA_Violations,'N') as SLA_Violations    
     ,isnull(STATUSNAME,'') Actual_status    
  from [v_WorkDetail] w where   
  1=1   
  ---AND convert(date,CREATEDTIME)>=convert(date,convert(date,convert(varchar,year(getdate())) + '-01-01') )   
  AND  CREATEDTIME>=@STDT AND  CREATEDTIME < @ENDDT  
  and [STATUSNAME] not in ('Moved to Change Request','Unassigned')    
  --and isnull(Usersupport_location_name,'')<>''    
    
    
  End    
  if(@chartTyp = 'changereq_det')      
  Begin    
    
   SELECT CR_NO as cr_no    
      ,[SUBJECT] as title    
      ,[CR_Type_Name] as cr_type_name    
      ,REQUESTERID as REQUESTERID    
      ,[REQUESTERNAME]  as REQUESTERNAME    
      ,[REQUESTER_EMAIL] as REQUESTER_EMAIL     
      ,[REQUESTER_Department] as REQUESTER_Department    
      ,[REQUESTER_Emp_ID] as REQUESTER_Emp_ID    
      ,isnull(t.Emp_Name,'Unassigned') as [AssignedTo]    
      ,t.TECHNICIAN_EMPID AssignedTo_EmpID    
      ,[CREATEDTIME] as CREATEDTIME     
      ,[PRIORITYNAME] as PRIORITYNAME    
      ,[URGENCY_DESCRIPTION]    
      ,[CATEGORYNAME]    
      ,[SUBCATEGORYNAME]    
      ,[ITEMNAME]    
      ,[SD_TICKET_NO]    
      ,[cr_stage_name] as STATUSNAME    
      ,[cr_technician_id]    
     FROM [dbo].[v_changeRequests] C    
     left join VW_technicians T on (C.cr_technician_id=T.TECHNICIANID)    
     where 1=1   
  ----AND convert(date,CREATEDTIME)>=convert(date,convert(date,convert(varchar,year(getdate())) + '-01-01') )    
  AND CREATEDTIME>=@STDT AND  CREATEDTIME < @ENDDT  
    
  End    
  if(@chartTyp = 'sd_closed_created')      
  Begin    
    
  Select     
  convert(varchar,Day(CREATEDTIME)) + '-' + datename(month,CREATEDTIME) _datename,    
  count(WORKORDERID) as cnt_created,    
  sum(case when convert(date,ResolvedDate)=convert(date,CREATEDTIME) then 1 else 0 end) as cnt_resolved    
  from v_WorkDetail where   
  convert(date,CREATEDTIME)<convert(date,@ENDDT) and     
  convert(date,CREATEDTIME)>=convert(date,dateadd(day,-29,@ENDDT))    
  Group by month(CREATEDTIME),Day(CREATEDTIME),datename(month,CREATEDTIME)    
  Order by month(CREATEDTIME),Day(CREATEDTIME)    
    
  End    
       
End    
GO

-- Stored Procedure: sp_stagewise_history
GO

CREATE Proc sp_stagewise_history(@workorderID bigint,@StageName  Varchar(200))
As
Begin
Declare @StageID Varchar(10)='';

	Select top 1 @StageID=isnull(IMPACTID,'0')  from ImpactDefinition where NAME=@StageName

	if not Exists (Select slno from WorkOrder_stage_wise where WorkorderID=@workorderID and StageID=@StageID and Endtime is null)
	Begin
			insert into WorkOrder_stage_wise (WorkorderID,StageID,Stagename,Starttime,Endtime,TotalMinutes)
			Select @workorderID,@StageID,@StageName,GETDATE(),null,null

	End
	if Exists (Select slno from WorkOrder_stage_wise where WorkorderID=@workorderID and StageID=@StageID and Endtime is null)
	Begin
			Update WorkOrder_stage_wise set Endtime=getdate(),TotalMinutes=datediff(MINUTE,Starttime,getdate()) where WorkorderID=@workorderID and StageID=@StageID and Endtime is null
			
	End

End
GO

-- Stored Procedure: Sp_update_WOstatus
GO

CREATE  proc [dbo].[Sp_update_WOstatus](@WOID bigint,@Updatedby varchar(100),@newStatusid bigint)
as
Begin

BEGIN TRY  

set nocount on

Declare @OldStatusvalue bigint
Select @OldStatusvalue=isnull(STATUSID,0) from WorkOrder where WORKORDERID=@WOID 

if not exists (Select STATUSID from Statusdefinition where STATUSID=@newStatusid)
RAISERROR ('Invalid Status ID', 16, 1 );  


if (@newStatusid=2)
	Begin
		if not exists (Select SLNO from WO_onhold_history where WOID=@WOID and Hold_start_time is not null and Hold_end_time is null)
		Begin 
			insert into WO_onhold_history (WOID,Hold_start_time,Hold_end_time,Onhold_by)
			Select @WOID,GETDATE(),null,@Updatedby
		End
	End
Else if (@newStatusid<>2 and isnull(@OldStatusvalue,0)=2)
	Begin
		if exists (Select SLNO from WO_onhold_history where WOID=@WOID and Hold_start_time is not null and Hold_end_time is null)
		Begin 
			Update WO_onhold_history set WOID=@WOID,Hold_end_time=GETDATE(),Onhold_by=@Updatedby where SLNO in (Select max(SLNO) from WO_onhold_history where WOID=@WOID and Hold_start_time is not null and Hold_end_time is null)
		End
	End

Update WorkOrder set STATUSID=@newStatusid where WORKORDERID=@WOID 

insert into WO_update_history (WOID,Field_name,Field_desc,Old_value,New_nValue,Updated_by,Updated_on)
Select @WOID,'STATUSID','Status',@OldStatusvalue,@newStatusid,@Updatedby,GETDATE()


END TRY  
BEGIN CATCH  
    
    DECLARE @ErrorMessage NVARCHAR(4000); DECLARE @ErrorSeverity INT; DECLARE @ErrorState INT;  
  
    SELECT  @ErrorMessage = ERROR_MESSAGE(),  @ErrorSeverity = ERROR_SEVERITY(), @ErrorState = ERROR_STATE();  

    RAISERROR (@ErrorMessage, -- Message text.  
               @ErrorSeverity, -- Severity.  
               @ErrorState -- State.  
               );  
END CATCH;

End



GO

-- Stored Procedure: sp_wo_attachment
GO
-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[sp_wo_attachment]
	@Id			int = 0,
	@WOId		int = 0,
	@Attachment	varchar(100) = null,
	@Filename	varchar(250) = null,
	@CreatedBy	varchar(50) = null,
	@Action		varchar(20)		
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

    if(@Action = 'add')
		begin			
			insert into WO_Attachments(WOID, Attachment_Path, Original_Name, Created_By)
					values (@WOId, @Attachment, @Filename, @CreatedBy);
		end
	else if(@Action = 'delete_wo')
		begin
			delete	
			from	WO_Attachments
			where	Created_By = @CreatedBy
			and		WOID = 0;
		end
	else if(@Action = 'delete_id')
		begin
			delete 
			from	WO_Attachments
			where	Id = @Id;
		end
	else if(@Action = 'latest_requesterid')
		begin
			select	top 1 w.WORKORDERID			
			from	WorkOrder w
			where	w.REQUESTERID = @Id
			order by w.WORKORDERID desc;
		end
	else if(@Action = 'list')
		begin
			select	a.Id, a.WOID, a.Attachment_Path, a.Original_Name
			from	WO_Attachments a
			where	1=1
			and		a.WOID = @WOId;
		end
	else if(@Action = 'list_bycb')
		begin
			select	a.Id, a.WOID, a.Attachment_Path, a.Original_Name
			from	WO_Attachments a
			where	WOID = 0 and Created_By = @CreatedBy;
		end
END

GO

-- Stored Procedure: sp_WO_AutoComplete
GO

CREATE PROCEDURE [dbo].[sp_WO_AutoComplete]
	-- Add the parameters for the stored procedure here
	--@WOID INT
	
AS
BEGIN
	SET NOCOUNT ON;

		Update WorkOrder 
			Set  AUTOCLOSETIME=GETDATE()
				,WO_Close_mode='System'
				,STATUSID=3
				,User_survey_rating='Neutral'
				,[User_survey_comments]='Updated by System'
		where STATUSID=4 and DATEDIFF(DAY,RESOLVEDTIME,GETDATE())>4
	
END

GO

-- Stored Procedure: sp_wo_conversation
GO
  
CREATE PROCEDURE [dbo].[sp_wo_conversation]            
 @Id   bigint = 0,            
 @WOId  bigint = 0,            
 @To   nvarchar(1000) = null,            
 @CC   nvarchar(1000) = null,            
 @Subj  nvarchar(500) = null,            
 @Desc  nvarchar(max) = null,            
 @Created_By varchar(20) = null,            
 @Action  varchar(20)            
AS            
BEGIN            
 -- SET NOCOUNT ON added to prevent extra result sets from            
 -- interfering with SELECT statements.            
 SET NOCOUNT ON;            
            
  if(@Action = 'add')            
  Begin            
   insert into WO_Conversation(WOID, Conv_To, Conv_CC, Conv_Title, Description, Created_By, Created_On)            
         values(@WOId, @To, @CC, @Subj, @Desc, @Created_By, GETDATE());            
               
   --get attachment paths            
   declare @Att_Path varchar(max) = null;            
   set @Att_Path = (select '==-==' + a.Attachment_Path from WO_Conversation_Attachment a where WoId = @WOId and Conversation_Id = 0 for xml path(''));            
             
   declare @orginal_filename varchar(max) = null;            
   set @orginal_filename = (select '==-==' + a.Original_Path from WO_Conversation_Attachment a where WoId = @WOId and Conversation_Id = 0 for xml path(''));            
              
   --insert email            
   Insert into dbo.SD_email_message(msg_to,msg_cc,msg_group,msg_subject,msgbody,created_on,msg_type,msg_Attachment,Attachment_filename)            
   select @To,@CC,1,@Subj,'<br/>' + @Desc,GETDATE(),'reply_forward',@Att_Path  ,@orginal_filename          
               
   --update conversation id            
   set @Id = (select top 1 c.Id from WO_Conversation c where c.WOID = @WOId order by c.Id desc);            
   Exec sp_wo_conversation_attachment 'update_convid', 0, @WOId, @Id, default, default;                  
            
          
 End            
 Else if(@Action = 'list')            
  begin            
    Select  c.Id as conv_id, (case when CONVERT(varchar, isnull(CB.First_Name,'') + ' ' + isnull(CB.Last_Name,''))=' ' then Created_By  else CONVERT(varchar, isnull(CB.First_Name,'') + ' ' + isnull(CB.Last_Name,'')) end          
   + ' on ' + CONVERT(varchar, c.Created_On)) as created,             
   c.Conv_To, c.Conv_CC, c.Conv_Title,            
   w.REQUESTERID,(r.First_Name + ' ' + r.Last_Name) as REQUESTERNAME, c.Description,isnull(convert(varchar,recieved_emailid),'') recieved_emailid            
    from WorkOrder w            
    inner join Requester r on w.REQUESTERID = r.requesterid            
    inner join WO_Conversation c on w.WORKORDERID = c.WOID            
    Left join Requester CB on (isnull(c.Created_By,'')  = cb.Ad_user)            
    where 1=1 and w.WORKORDERID = @WOId         
         
 AND c.id <> '42675'          
        
        
--'42761'        
--'42759'        
--'42753'        
--'42709'        
--'42707'        
--'42675'        
--'42512'        
--'42490'        
--'42324'        
--'42299'        
--'42297'        
--'42292'        
--'42259'        
        
        
    Order by Created_On desc;          
          
  end            
 else if(@Action = 'list_by_cid')            
  begin            
    Select c.Id as conv_id, (CONVERT(varchar, isnull(CB.First_Name,'') + isnull(CB.Last_Name,'')) + ' on ' + CONVERT(varchar, c.Created_On)) as created,             
   c.Conv_To, c.Conv_CC, c.Conv_Title,            
   w.REQUESTERID,(r.First_Name + ' ' + r.Last_Name) as REQUESTERNAME, c.Description            
    from WorkOrder w            
    inner join Requester r on w.REQUESTERID = r.requesterid            
    inner join WO_Conversation c on w.WORKORDERID = c.WOID            
    Left join Requester CB on (isnull(c.Created_By,'')  = cb.Ad_user )            
    where 1=1 and w.WORKORDERID = @WOId and c.Id = @Id;            
  end            
END       
  
GO

-- Stored Procedure: sp_wo_conversation_attachment
GO
-- =============================================  
-- Author:  <Author,,Name>  
-- Create date: <Create Date,,>  
-- Description: <Description,,>  
-- =============================================  
CREATE PROCEDURE [dbo].[sp_wo_conversation_attachment]  
 @Action   varchar(20),  
 @Id    int = 0,  
 @WOID   int = 0,  
 @Con_Id   int = 0,  
 @Prev_Con_Id int = 0,  
 @Attachment  nvarchar(500) = null,  
 @File_Path  nvarchar(500) = null  
   
AS  
BEGIN  
 -- SET NOCOUNT ON added to prevent extra result sets from  
 -- interfering with SELECT statements.  
 SET NOCOUNT ON;  
  
 if(@Action = 'add')  
  begin  
   insert into WO_Conversation_Attachment (WoId, Conversation_Id, Attachment_Path, Original_Path)  
           values (@WOID, @Con_Id, @Attachment, @File_Path);  
  end  
 else if(@Action = 'delete')  
  begin  
   delete   
   from WO_Conversation_Attachment  
   where Id = @Id;  
  end  
 else if(@Action = 'update_convid')  
  begin  
   update WO_Conversation_Attachment  
   set  Conversation_Id = @Con_Id  
   where Conversation_Id = 0  
   and  WoId = @WOID;  
  end  
    else if(@Action = 'list')  
  begin  
   select a.Id, a.WOID, a.Conversation_Id, a.Attachment_Path, a.Original_Path  
   from WO_Conversation_Attachment a  
   where a.WOID = @WOId and a.Conversation_Id = @Con_Id;  
  end  
 else if(@Action = 'list_bycb')  
  begin  
   select distinct x.Id, x.WOID, x.Conversation_Id, x.Attachment_Path, x.Original_Path  
   from (  
      select a.Id, a.WOID, a.Conversation_Id, a.Attachment_Path, a.Original_Path  
      from WO_Conversation_Attachment a  
      where a.Conversation_Id = 0 and a.WOID = @WOID  
      union all  
      select a.Id, a.WOID, a.Conversation_Id, a.Attachment_Path, a.Original_Path  
      from WO_Conversation_Attachment a  
      where a.WOID = @WOId and a.Conversation_Id = @Prev_Con_Id  
     ) x;  
  end  
END  


GO

-- Stored Procedure: sp_wo_home
GO



-- Exec sp_wo_home 'mskumar', default, default, 'tasks'

CREATE PROCEDURE [dbo].[sp_wo_home]  
 @EmpId   varchar(50) = null,  
 @P2    varchar(50) = null,  
 @P3    varchar(50) = null,  
 @Action   varchar(20)  
AS  
BEGIN  
 -- SET NOCOUNT ON added to prevent extra result sets from  
 -- interfering with SELECT statements.  
 SET NOCOUNT ON;  
  
    if(@Action = 'my_summary')  
  begin  
   select 1 as nbr, 'RO' as ReqType, 'Requests Overdue' as texxt, ISNULL(sum(case when w.IsScalated = 1 then 1 else 0 end),0) as req_count    
   from WorkOrder w  
   inner join Technicians t on w.TECHNICIANID = t.TECHNICIANID  
   inner join StatusDefinition s on w.STATUSID = s.STATUSID  
   where s.STATUSNAME in ('In Progress', 'Onhold')  
   and  t.TECHNICIAN_EMPID = @EmpId  
   union  
   select 2 as nbr, 'RDT' as ReqType, 'Requests Due Today' as texxt, ISNULL(SUM(case when (CONVERT(date, w.DUEBYTIME) = CONVERT(date, getdate())) then 1 else 0 end), 0) as req_duedate  
   from WorkOrder w  
   inner join Technicians t on w.TECHNICIANID = t.TECHNICIANID  
   inner join StatusDefinition s on w.STATUSID = s.STATUSID  
   where s.STATUSNAME in ('In Progress', 'Onhold')  
   and t.TECHNICIAN_EMPID = @EmpId  
   union  
   select 3 as nbr, 'PR' as ReqType, 'Pending Requests' as texxt, ISNULL(SUM(case when s.STATUSNAME in ('In Progress', 'Onhold') then 1 else 0 end) ,0) as req_pending  
   from WorkOrder w  
   inner join Technicians t on w.TECHNICIANID = t.TECHNICIANID  
   inner join StatusDefinition s on w.STATUSID = s.STATUSID  
   where s.STATUSNAME in ('In Progress', 'Onhold')   
   and  t.TECHNICIAN_EMPID = @EmpId  
  end  
 else if(@Action = 'tasks')  
  begin  
   select t.TASKID, t.WOID, (convert(varchar,t.TASKID) + ' - ' + t.Task_title) as Task_title, t.Task_description  
   from TaskDetails t  
   inner join WorkOrder w on t.WOID = w.WORKORDERID  
   inner join Technicians ts on t.OwnerID = ts.TECHNICIANID  
   where Task_Statusid in (1,2)  
   and ts.TECHNICIAN_EMPID = @EmpId;  
     
  end  
 else if(@Action = 'pending_reqs')  
  begin  
   select w.WORKORDERID, w.TITLE, g.TECHNICIANGROUPNAME, t.TECHNICIAN_EMPID,Temp.Emp_Name as Emp_Name, s.STATUSNAME, w.DUEBYTIME  
   from WorkOrder w  
   inner join Requester r on w.REQUESTERID = r.RequesterId  
   left outer join StatusDefinition s on w.STATUSID = s.STATUSID  
   left outer join TechnicianGroupDefinition g on w.TECHNICIANGROUPID = g.TECHNICIANGROUPID  
   left outer join Technicians t on w.TECHNICIANID = t.TECHNICIANID  
   left outer join dbo.EMPLOYEE_LIST Temp on t.TECHNICIAN_EMPID = temp.Emp_ID  
   where    
   --s.STATUSNAME in ('In Progress','Onhold') and   
   isnull(W.STATUSID,-1) in (1,-1,2) and  
   isnull(r.Ad_user,'') = @EmpId;  
  end  
  else if(@Action = 'all_reqs')  
  begin  
   
   select w.WORKORDERID, w.TITLE, g.TECHNICIANGROUPNAME, t.TECHNICIAN_EMPID,Temp.Emp_Name as Emp_Name, s.STATUSNAME, w.DUEBYTIME,  w.CREATEDTIME
   from WorkOrder w  
	   inner join Requester r on w.REQUESTERID = r.RequesterId  
	   left outer join StatusDefinition s on w.STATUSID = s.STATUSID  
	   left outer join TechnicianGroupDefinition g on w.TECHNICIANGROUPID = g.TECHNICIANGROUPID  
	   left outer join Technicians t on w.TECHNICIANID = t.TECHNICIANID  
	   left outer join dbo.EMPLOYEE_LIST Temp on t.TECHNICIAN_EMPID = temp.Emp_ID  
	   where --s.STATUSNAME in ('In Progress','Onhold') and   
	   isnull(W.STATUSID,-1) in (1,-1,2,3,4,901) and  
	   isnull(r.Ad_user,'') = @EmpId
	   Order by w.CREATEDTIME desc;

  end  
 else if(@Action = 'awaiting_approval')  
  begin  
   select w.WORKORDERID, w.TITLE, s.STATUSNAME, w.DUEBYTIME, temp.Emp_ID, temp.Emp_Name as approver  
   from WorkOrder w  
   inner join Requester r on w.REQUESTERID = r.RequesterId  
   inner join WO_approvals ap on w.WORKORDERID = ap.WOID  
   left outer join StatusDefinition s on w.STATUSID = s.STATUSID  
   left outer join dbo.EMPLOYEE_LIST Temp on ap.Approver_email = temp.email  
   where  (ap.Approval_status is null or ap.Approval_status = '') and w.STATUSID not in (3,4,602)  and isnull(r.Ad_user,'') = @EmpId;  
  end  
 else if(@Action = 'waiting_update')  
  begin  
   select ap.SLNO, w.WORKORDERID, w.TITLE, s.STATUSNAME, w.DUEBYTIME, temp.Emp_ID, temp.Emp_Name as requester  
   from WorkOrder w  
   inner join Requester r on w.REQUESTERID = r.RequesterId  
   inner join WO_approvals ap on w.WORKORDERID = ap.WOID  
   left outer join StatusDefinition s on w.STATUSID = s.STATUSID  
   left outer join dbo.EMPLOYEE_LIST Temp on r.Emp_ID = temp.Emp_ID  
   where  (ap.Approval_status is null or ap.Approval_status = '')  and w.STATUSID not in (3,4,602) and ap.Approver_email = @EmpId;  
  end  
END  



GO

-- Stored Procedure: sp_wo_merge
GO
-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[sp_wo_merge]
	@Action		varchar(20),
	@Prev_WOID	int = 0,
	@WOId		int = 0,
	@Conv_To	varchar(1000) = null,
	@Conv_CC	varchar(1000) = null,
	@Title		nvarchar(250) = null,
	@Desc		nvarchar(max) = null,
	@Created	varchar(20) = null,
	@EmailId	varchar(20) = null
	
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

	if(@Action = 'add_conversation')
		begin
			insert into WO_Conversation(WOID, Conv_To, Conv_Title, Description, Created_By, Created_On, recieved_emailid)
								values (@Prev_WOID, @Conv_To, @Title, @Desc, @Created, GETDATE(), @EmailId);
			
			insert into WO_Conversation_Attachment(WoId,Conversation_Id,Attachment_Path,Original_Path)
			Select @Prev_WOID ,WC.Id,T.ATTACHMENTPATH,T.ATTACHMENTNAME from SDeskAttachment T inner join WO_Conversation WC on (T.Email_id=WC.recieved_emailid)
									where isnull(T.isInline,0)<>1 and T.Email_id=@EmailId
			
		end
	else if(@Action = 'wo_tasks')
		begin
			update	TaskDetails
			set		WOID = @Prev_WOID
			where	WOID = @WOId;
		end
	else if(@Action = 'wo_conversation')
		begin
			update	WO_Conversation
			set		WOID = @Prev_WOID
			where	WOID = @WOId;
		end
	else if(@Action = 'wo_notes')
		begin
			update	Workorder_notes
			set		WOID = @Prev_WOID
			where	WOID = @WOId;
		end
	else if(@Action = 'delete_wo')
		begin
			delete
			from	WorkOrder
			where	WORKORDERID = @WOId;
		end
	--else if(@Action = 'wo_approval')
	--	begin
	--		update	WO_approvals
	--		set		WOID = @Prev_WOID
	--		where	WOID = @WOID;
	--	end
	--else if(@Action = 'wo_onhold_history')
	--	begin
	--		update	WO_onhold_history
	--		set		WOID = @Prev_WOID
	--		where	WOID = @WOID;
	--	end
	--else if(@Action = 'wo_update_history')
	--	begin
	--		update	WO_update_history
	--		set		WOID = @Prev_WOID
	--		where	WOID = @WOID;
	--	end
	--else if(@Action = 'wo_reopen_history')
	--	begin
	--		update	Wo_reopen_history
	--		set		WOID = @Prev_WOID
	--		where	WOID = @WOID;
	--	end    
END

GO

-- Stored Procedure: sp_WO_Scalated
GO

CREATE PROCEDURE [dbo].[sp_WO_Scalated]
	-- Add the parameters for the stored procedure here
	--@WOID INT
	
AS
BEGIN
SET NOCOUNT ON;

Update WorkOrder Set IsScalated=1 where isnull(STATUSID,-1) in (1,-1) and DUEBYTIME<=GETDATE()

Update WorkOrder Set IsScalated=0 where IsScalated=1 and DUEBYTIME>GETDATE()


END



GO

-- Stored Procedure: sp_woEditHistory
GO


CREATE Proc [dbo].[sp_woEditHistory](@WOid as bigint)  
As  
Begin   
  
 Select SLNO Edit_slno,WOID,Field_name,Field_desc,(case when isnull(Old_value,0)='0' then '' else Old_value end) as Old_value   
   ,(case when isnull(New_nValue,0) ='0' then ''   
    when New_nValue = 'Onhold' then New_nValue + isnull((select (case when (h.On_Hold_Reason is null or h.On_Hold_Reason = '') then ''   
                     else ' - ' + h.On_Hold_Reason   
                     end)   
                  from WO_onhold_history h where h.WOID = u.WOID and CONVERT(varchar(30), h.Hold_start_time, 100) = CONVERT(varchar(30), u.Updated_on, 100)  
                 ), '')  
    else New_nValue end) New_Value,  
   isnull(isnull(E.First_Name,'') + ' ' + isnull(e.Last_Name,''),U.Updated_by) as Updated_by,  
   replace(Convert(varchar,Updated_on ,106),' ','-') + ' ' + left(Convert(varchar,Updated_on ,108),5) as Updated_on   
 from WO_update_history U  
  Left join Requester E on (E.Ad_user=U.Updated_by)  
 where WOID=@WOid  
 Order by Convert(datetime,Updated_on) desc
 
End  

GO

-- Stored Procedure: usp_Approval_Create
GO
-- =============================================
-- Stored Procedure: usp_Approval_Create
-- Description: Creates a new approval request for a work order
-- =============================================
CREATE   PROCEDURE [dbo].[usp_Approval_Create]
    @WorkOrderId BIGINT,
    @ApproverId BIGINT,
    @ApproverEmail NVARCHAR(500),
    @ApproverName NVARCHAR(500),
    @Sequence INT,
    @EmailBody NVARCHAR(MAX),
    @CreatedBy VARCHAR(100),
    @ApprovalId BIGINT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO dbo.WO_approvals (
        WOID,
        ApproverID,
        Approver_email,
        ApproverName,
        Approval_stage,
        EmailBody,
        Status,
        CreatedBy,
        CreatedOn,
        IsActive
    )
    VALUES (
        @WorkOrderId,
        @ApproverId,
        @ApproverEmail,
        @ApproverName,
        @Sequence,
        @EmailBody,
        'Pending',
        @CreatedBy,
        GETDATE(),
        1
    );

    SET @ApprovalId = SCOPE_IDENTITY();

    SELECT @ApprovalId AS ApprovalId;
END

GO

-- Stored Procedure: usp_Approval_GetByWorkOrderId
GO
-- =============================================
-- Stored Procedure: usp_Approval_GetByWorkOrderId
-- Description: Gets all approvals for a work order
-- =============================================
CREATE   PROCEDURE [dbo].[usp_Approval_GetByWorkOrderId]
    @WorkOrderId BIGINT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        a.SLNO AS ApprovalId,
        a.WOID AS WorkOrderId,
        a.ApproverID AS ApproverId,
        a.Approver_email AS ApproverEmail,
        a.ApproverName,
        a.Approval_stage AS Sequence,
        a.Status,
        a.EmailBody,
        a.Approver_remarks AS ApproverComments,
        a.Approve_date AS ActionDate,
        a.CreatedBy,
        a.CreatedOn,
        a.IsActive,
        CASE
            WHEN a.Status = 'Pending' AND a.Approval_stage = (
                SELECT MIN(Approval_stage)
                FROM dbo.WO_approvals
                WHERE WOID = @WorkOrderId
                AND Status = 'Pending'
                AND IsActive = 1
            ) THEN 1
            ELSE 0
        END AS IsCurrentApprover
    FROM dbo.WO_approvals a
    WHERE a.WOID = @WorkOrderId
    AND a.IsActive = 1
    ORDER BY a.Approval_stage ASC;
END

GO

-- Stored Procedure: usp_Approval_UpdateStatus
GO
-- =============================================
-- Stored Procedure: usp_Approval_UpdateStatus
-- Description: Updates the status of an approval (Approve/Reject)
-- =============================================
CREATE   PROCEDURE [dbo].[usp_Approval_UpdateStatus]
    @ApprovalId BIGINT,
    @Status NVARCHAR(50),
    @Comments NVARCHAR(MAX) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @WorkOrderId BIGINT;
    DECLARE @CurrentSequence INT;
    DECLARE @NextPendingCount INT;

    -- Get the work order ID and sequence for this approval
    SELECT @WorkOrderId = WOID, @CurrentSequence = Approval_stage
    FROM dbo.WO_approvals
    WHERE SLNO = @ApprovalId;

    -- Update the approval status
    UPDATE dbo.WO_approvals
    SET Status = @Status,
        Approver_remarks = @Comments,
        Approve_date = GETDATE()
    WHERE SLNO = @ApprovalId;

    -- Check if there are more pending approvals
    SELECT @NextPendingCount = COUNT(*)
    FROM dbo.WO_approvals
    WHERE WOID = @WorkOrderId
    AND Status = 'Pending'
    AND IsActive = 1;

    -- Return the result
    SELECT
        @ApprovalId AS ApprovalId,
        @WorkOrderId AS WorkOrderId,
        @Status AS Status,
        @NextPendingCount AS RemainingApprovals,
        CASE
            WHEN @Status = 'Rejected' THEN 'Rejected'
            WHEN @NextPendingCount = 0 AND @Status = 'Approved' THEN 'AllApproved'
            ELSE 'PendingMore'
        END AS ApprovalResult;
END

GO

-- Stored Procedure: usp_Attachment_Insert
GO
-- =============================================
-- Stored Procedure: usp_Attachment_Insert
-- Description: Inserts a new attachment record into WO_Attachments
-- =============================================
CREATE   PROCEDURE [dbo].[usp_Attachment_Insert]
    @WOID BIGINT,
    @Original_Name NVARCHAR(1000),
    @Attachment_Path NVARCHAR(1000)
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO dbo.WO_Attachments (WOID, Original_Name, Attachment_Path)
    VALUES (@WOID, @Original_Name, @Attachment_Path);
END

GO

-- Stored Procedure: usp_CalculateBusinessHours
GO
-- =============================================
-- Stored Procedure: usp_CalculateBusinessHours
-- Description: Counts the number of business minutes between two dates,
--              accounting for working hours and holidays.
--              Used to calculate hold duration in business time.
-- =============================================
CREATE   PROCEDURE [dbo].[usp_CalculateBusinessHours]
    @FromDate DATETIME,
    @ToDate DATETIME,
    @BusinessMinutes INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    SET @BusinessMinutes = 0;

    IF @FromDate >= @ToDate
        RETURN;

    -- 1. Read working hours configuration (default: 9AM-6PM Mon-Fri)
    DECLARE @WH_StartTime TIME = '09:00:00';
    DECLARE @WH_EndTime TIME = '18:00:00';
    DECLARE @MonWorking BIT = 1, @TueWorking BIT = 1, @WedWorking BIT = 1;
    DECLARE @ThuWorking BIT = 1, @FriWorking BIT = 1, @SatWorking BIT = 0, @SunWorking BIT = 0;

    SELECT TOP 1
        @WH_StartTime  = ISNULL(StartTime, '09:00:00'),
        @WH_EndTime    = ISNULL(EndTime, '18:00:00'),
        @MonWorking    = ISNULL(MondayWorking, 1),
        @TueWorking    = ISNULL(TuesdayWorking, 1),
        @WedWorking    = ISNULL(WednesdayWorking, 1),
        @ThuWorking    = ISNULL(ThursdayWorking, 1),
        @FriWorking    = ISNULL(FridayWorking, 1),
        @SatWorking    = ISNULL(SaturdayWorking, 0),
        @SunWorking    = ISNULL(SundayWorking, 0)
    FROM dbo.WorkingHours;

    DECLARE @Current DATETIME = @FromDate;
    DECLARE @CurrentTime TIME;
    DECLARE @EndOfWorkToday DATETIME;
    DECLARE @EffectiveEnd DATETIME;

    -- 2. Iterate day by day, accumulating business minutes
    WHILE @Current < @ToDate
    BEGIN
        -- Skip non-working days
        IF dbo.fn_IsWorkingDay(@Current, @MonWorking, @TueWorking,
           @WedWorking, @ThuWorking, @FriWorking, @SatWorking, @SunWorking) = 0
        BEGIN
            SET @Current = CAST(DATEADD(DAY, 1, CAST(@Current AS DATE)) AS DATETIME)
                           + CAST(CAST(@WH_StartTime AS DATETIME) AS DATETIME);
            CONTINUE;
        END

        SET @CurrentTime = CAST(@Current AS TIME);

        -- Clamp to working hours start
        IF @CurrentTime < @WH_StartTime
        BEGIN
            SET @Current = CAST(CAST(@Current AS DATE) AS DATETIME)
                           + CAST(CAST(@WH_StartTime AS DATETIME) AS DATETIME);
            SET @CurrentTime = @WH_StartTime;
        END

        -- Skip to next day if at/past end of work
        IF @CurrentTime >= @WH_EndTime
        BEGIN
            SET @Current = CAST(DATEADD(DAY, 1, CAST(@Current AS DATE)) AS DATETIME)
                           + CAST(CAST(@WH_StartTime AS DATETIME) AS DATETIME);
            CONTINUE;
        END

        -- End of work today
        SET @EndOfWorkToday = CAST(CAST(@Current AS DATE) AS DATETIME)
                              + CAST(CAST(@WH_EndTime AS DATETIME) AS DATETIME);

        -- Effective end is the earlier of @ToDate and end of work today
        SET @EffectiveEnd = CASE
            WHEN @ToDate < @EndOfWorkToday THEN @ToDate
            ELSE @EndOfWorkToday
        END;

        -- Also clamp: if @ToDate's time is before working hours on this day, skip
        IF @EffectiveEnd > @Current
            SET @BusinessMinutes = @BusinessMinutes + DATEDIFF(MINUTE, @Current, @EffectiveEnd);

        -- Advance to next day
        SET @Current = CAST(DATEADD(DAY, 1, CAST(@Current AS DATE)) AS DATETIME)
                       + CAST(CAST(@WH_StartTime AS DATETIME) AS DATETIME);
    END
END

GO

-- Stored Procedure: usp_CalculateDueDate
GO
-- =============================================
-- Stored Procedure: usp_CalculateDueDate
-- Description: Calculates a due date by adding SLA business hours/minutes
--              to a start date, accounting for working hours and holidays.
--              Mirrors the logic from DueDateCalculator.cs
-- =============================================
CREATE   PROCEDURE [dbo].[usp_CalculateDueDate]
    @StartDate DATETIME,
    @SLAHours INT = 0,
    @SLAMinutes INT = NULL,    -- If provided, takes precedence over @SLAHours
    @DueDate DATETIME OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    -- 1. Read working hours configuration (default: 9AM-6PM Mon-Fri)
    DECLARE @WH_StartTime TIME = '09:00:00';
    DECLARE @WH_EndTime TIME = '18:00:00';
    DECLARE @MonWorking BIT = 1, @TueWorking BIT = 1, @WedWorking BIT = 1;
    DECLARE @ThuWorking BIT = 1, @FriWorking BIT = 1, @SatWorking BIT = 0, @SunWorking BIT = 0;

    SELECT TOP 1
        @WH_StartTime  = ISNULL(StartTime, '09:00:00'),
        @WH_EndTime    = ISNULL(EndTime, '18:00:00'),
        @MonWorking    = ISNULL(MondayWorking, 1),
        @TueWorking    = ISNULL(TuesdayWorking, 1),
        @WedWorking    = ISNULL(WednesdayWorking, 1),
        @ThuWorking    = ISNULL(ThursdayWorking, 1),
        @FriWorking    = ISNULL(FridayWorking, 1),
        @SatWorking    = ISNULL(SaturdayWorking, 0),
        @SunWorking    = ISNULL(SundayWorking, 0)
    FROM dbo.WorkingHours;

    -- 2. Determine remaining minutes
    DECLARE @RemainingMinutes FLOAT;
    IF @SLAMinutes IS NOT NULL
        SET @RemainingMinutes = CAST(@SLAMinutes AS FLOAT);
    ELSE
        SET @RemainingMinutes = CAST(@SLAHours AS FLOAT) * 60.0;

    -- Edge case: if no time to add, return start date
    IF @RemainingMinutes <= 0
    BEGIN
        SET @DueDate = @StartDate;
        RETURN;
    END

    -- 3. Calculate working minutes per day
    DECLARE @WorkingMinutesPerDay INT = DATEDIFF(MINUTE, @WH_StartTime, @WH_EndTime);
    IF @WorkingMinutesPerDay <= 0
        SET @WorkingMinutesPerDay = 540; -- default 9 hours

    DECLARE @CurrentDate DATETIME = @StartDate;
    DECLARE @CurrentTime TIME;

    -- 4. Adjust to working hours if starting outside them

    -- Advance past non-working days
    WHILE dbo.fn_IsWorkingDay(@CurrentDate, @MonWorking, @TueWorking,
          @WedWorking, @ThuWorking, @FriWorking, @SatWorking, @SunWorking) = 0
    BEGIN
        SET @CurrentDate = CAST(DATEADD(DAY, 1, CAST(@CurrentDate AS DATE)) AS DATETIME)
                           + CAST(CAST(@WH_StartTime AS DATETIME) AS DATETIME);
    END

    -- If before start time, snap to start
    SET @CurrentTime = CAST(@CurrentDate AS TIME);
    IF @CurrentTime < @WH_StartTime
        SET @CurrentDate = CAST(CAST(@CurrentDate AS DATE) AS DATETIME)
                           + CAST(CAST(@WH_StartTime AS DATETIME) AS DATETIME);

    -- If at or after end time, advance to next working day
    SET @CurrentTime = CAST(@CurrentDate AS TIME);
    IF @CurrentTime >= @WH_EndTime
    BEGIN
        SET @CurrentDate = CAST(DATEADD(DAY, 1, CAST(@CurrentDate AS DATE)) AS DATETIME)
                           + CAST(CAST(@WH_StartTime AS DATETIME) AS DATETIME);

        -- Advance past non-working days
        WHILE dbo.fn_IsWorkingDay(@CurrentDate, @MonWorking, @TueWorking,
              @WedWorking, @ThuWorking, @FriWorking, @SatWorking, @SunWorking) = 0
        BEGIN
            SET @CurrentDate = CAST(DATEADD(DAY, 1, CAST(@CurrentDate AS DATE)) AS DATETIME)
                               + CAST(CAST(@WH_StartTime AS DATETIME) AS DATETIME);
        END
    END

    -- 5. Main loop: consume remaining minutes day by day
    DECLARE @MinutesLeftToday INT;

    WHILE @RemainingMinutes > 0
    BEGIN
        -- Skip non-working days
        IF dbo.fn_IsWorkingDay(@CurrentDate, @MonWorking, @TueWorking,
           @WedWorking, @ThuWorking, @FriWorking, @SatWorking, @SunWorking) = 0
        BEGIN
            SET @CurrentDate = CAST(DATEADD(DAY, 1, CAST(@CurrentDate AS DATE)) AS DATETIME)
                               + CAST(CAST(@WH_StartTime AS DATETIME) AS DATETIME);
            CONTINUE;
        END

        SET @CurrentTime = CAST(@CurrentDate AS TIME);

        -- Snap to start if before working hours
        IF @CurrentTime < @WH_StartTime
        BEGIN
            SET @CurrentDate = CAST(CAST(@CurrentDate AS DATE) AS DATETIME)
                               + CAST(CAST(@WH_StartTime AS DATETIME) AS DATETIME);
            SET @CurrentTime = @WH_StartTime;
        END

        -- Skip to next day if at/past end
        IF @CurrentTime >= @WH_EndTime
        BEGIN
            SET @CurrentDate = CAST(DATEADD(DAY, 1, CAST(@CurrentDate AS DATE)) AS DATETIME)
                               + CAST(CAST(@WH_StartTime AS DATETIME) AS DATETIME);
            CONTINUE;
        END

        -- Calculate minutes left in today's working period
        SET @MinutesLeftToday = DATEDIFF(MINUTE, @CurrentTime, @WH_EndTime);

        IF @RemainingMinutes <= @MinutesLeftToday
        BEGIN
            -- SLA fulfilled today
            SET @CurrentDate = DATEADD(MINUTE, CAST(CEILING(@RemainingMinutes) AS INT), @CurrentDate);
            SET @RemainingMinutes = 0;
        END
        ELSE
        BEGIN
            -- Use up today's hours and advance to next day
            SET @RemainingMinutes = @RemainingMinutes - @MinutesLeftToday;
            SET @CurrentDate = CAST(DATEADD(DAY, 1, CAST(@CurrentDate AS DATE)) AS DATETIME)
                               + CAST(CAST(@WH_StartTime AS DATETIME) AS DATETIME);
        END
    END

    SET @DueDate = @CurrentDate;
END

GO

-- Stored Procedure: usp_Category_List
GO

-- =============================================
-- Stored Procedure: usp_Category_List
-- Description: Gets all categories
-- =============================================
CREATE   PROCEDURE [dbo].[usp_Category_List]
AS
BEGIN
    SET NOCOUNT ON;
    SELECT CATEGORYID AS CategoryId, CATEGORYNAME AS CategoryName, CATEGORYDESCRIPTION AS Description, 1 AS IsActive
    FROM dbo.CategoryDefinition
    WHERE ISDELETED = 0 OR ISDELETED IS NULL
    ORDER BY CATEGORYNAME;
END

GO

-- Stored Procedure: usp_Conversation_Create
GO
-- =============================================
-- Stored Procedure: usp_Conversation_Create
-- Description: Creates a new outgoing conversation (reply) for a work order
-- =============================================
CREATE   PROCEDURE [dbo].[usp_Conversation_Create]
    @WOID BIGINT,
    @ConvTo NVARCHAR(500),
    @ConvCC NVARCHAR(500) = NULL,
    @ConvTitle NVARCHAR(500),
    @Description NVARCHAR(MAX),
    @CreatedBy BIGINT
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO dbo.WO_Conversation (WOID, Conv_To, Conv_CC, Conv_Title, [Description], Created_By, Created_On)
    VALUES (@WOID, @ConvTo, @ConvCC, @ConvTitle, @Description, @CreatedBy, GETDATE());

    SELECT SCOPE_IDENTITY() AS Id;
END

GO

-- Stored Procedure: usp_Conversation_GetById
GO
-- =============================================
-- Stored Procedure: usp_Conversation_GetById
-- Description: Gets conversation details by ID
--              Supports both incoming emails and outgoing replies
-- =============================================
CREATE   PROCEDURE [dbo].[usp_Conversation_GetById]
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
        COALESCE(re.Email_from, e.emp_name, 'Unknown') AS SenderName,
        COALESCE(re.Email_from, e.email) AS SenderEmail,
        c.Created_On AS CreatedOn,
        CAST(NULL AS NVARCHAR(500)) AS AttachmentPath,
        CAST(CASE WHEN c.recieved_emailid IS NOT NULL AND c.recieved_emailid <> '' THEN 1 ELSE 0 END AS BIT) AS IsIncoming
    FROM dbo.WO_Conversation c WITH (NOLOCK)
    LEFT JOIN EWS_received_emails re WITH (NOLOCK) ON TRY_CAST(c.recieved_emailid AS BIGINT) = re.SLNO
      LEFT JOIN dbo.EMPLOYEE_LIST e ON c.Created_By = e.AD_User
  
    WHERE c.Id = @ConversationId;
END

GO

-- Stored Procedure: usp_Conversation_ListByWorkOrderId
GO
-- =============================================
-- Stored Procedure: usp_Conversation_ListByWorkOrderId
-- Description: Gets all conversations for a work order
--              (both incoming emails and outgoing replies)
-- =============================================
CREATE   PROCEDURE [dbo].[usp_Conversation_ListByWorkOrderId]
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
        COALESCE(e.Emp_name, u.FullName, c.Created_By, 'System') AS SenderName,
        CAST(CASE WHEN c.recieved_emailid IS NOT NULL AND c.recieved_emailid <> '' THEN 1 ELSE 0 END AS BIT) AS IsIncoming
    FROM dbo.WO_Conversation c
    LEFT JOIN dbo.EMPLOYEE_LIST e ON c.Created_By = e.email
    LEFT JOIN dbo.Users u ON c.Created_By = u.Username
    WHERE c.WOID = @WorkOrderId
    ORDER BY c.Created_On DESC;

END

GO

-- Stored Procedure: usp_ConversationAttachment_Insert
GO
-- =============================================
-- Stored Procedure: usp_ConversationAttachment_Insert
-- Description: Inserts an attachment record for a conversation
-- =============================================
CREATE   PROCEDURE [dbo].[usp_ConversationAttachment_Insert]
    @ConversationId BIGINT,
    @WoId BIGINT,
    @AttachmentPath NVARCHAR(1000),
    @OriginalPath NVARCHAR(1000)
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO dbo.WO_Conversation_Attachment (Conversation_Id, WoId, Attachment_Path, Original_Path)
    VALUES (@ConversationId, @WoId, @AttachmentPath, @OriginalPath);
END

GO

-- Stored Procedure: usp_EmailConfig_Get
GO
-- =============================================
-- Procedure: usp_EmailConfig_Get
-- Description: Gets SMTP configuration from SD_controlfile table
-- NOTE: Adjust column names to match your SD_controlfile table structure
-- =============================================
CREATE   PROCEDURE [dbo].[usp_EmailConfig_Get]
AS
BEGIN
    SET NOCOUNT ON;

    -- Adjust these column mappings to match your SD_controlfile table structure
    SELECT TOP 1
        Host AS SmtpHost,
        port AS SmtpPort,
        Email_id AS SmtpUser,
        password AS SmtpPassword,
        Email_id AS FromEmail,
        Email_id AS FromName,
        1 AS EnableSsl
    FROM dbo.SD_controlfile WITH (NOLOCK)
   -- WHERE ISNULL(is_active, 1) = 1;
END

GO

-- Stored Procedure: usp_EmailFormat_GetAll
GO
-- =============================================
-- Stored Procedure: usp_EmailFormat_GetAll
-- Description: Gets all active email formats
-- =============================================
CREATE   PROCEDURE [dbo].[usp_EmailFormat_GetAll]
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        SLNO AS EmailFormatId,
        Format_name FormatType,
        Email_Subject AS EmailSubject,
        Email_Content AS EmailBody,
        1 as IsActive
    FROM dbo.Email_formats
   -- WHERE IsActive = 1
    ORDER BY FormatType;
END

GO

-- Stored Procedure: usp_EmailFormat_GetByType
GO
-- =============================================
-- Stored Procedure: usp_EmailFormat_GetByType
-- Description: Gets email format/template by type
-- =============================================
CREATE   PROCEDURE [dbo].[usp_EmailFormat_GetByType]
    @FormatType NVARCHAR(100)
AS
BEGIN
    SET NOCOUNT ON;

    SELECT TOP 1
        SLNO AS EmailFormatId,
        Format_name as FormatType,
        Email_Subject AS EmailSubject,
        Email_Content AS EmailBody,
        1 as IsActive
    FROM dbo.Email_formats
    WHERE Format_name = @FormatType
    --AND IsActive = 1;
END

GO

-- Stored Procedure: usp_EmailMessage_GetPending
GO
-- =============================================
-- Procedure: usp_EmailMessage_GetPending
-- Description: Gets pending email messages for batch sending
-- NOTE: Adjust column names to match your SD_email_message table structure
-- =============================================
CREATE   PROCEDURE [dbo].[usp_EmailMessage_GetPending]
    @MaxCount INT = 50
AS
BEGIN
    SET NOCOUNT ON;

    -- Adjust column names to match your SD_email_message table structure
    SELECT TOP (@MaxCount)
        row_id AS Id,
        --work_order_id AS WorkOrderId,
        msg_to AS ToEmail,
       -- to_name AS ToName,
       -- from_email AS FromEmail,
        msg_subject AS Subject,
        msgbody AS Body,
        msg_type AS EmailType,
        CASE When is_send=0 Then 'Pending' Else 'Sent' End AS Status,
        created_on AS CreatedOn,
        send_on AS SentOn
      --  error_message AS ErrorMessage,
     --   retry_count AS RetryCount
    FROM dbo.SD_email_message WITH (NOLOCK)
    WHERE is_send = 0
     -- AND retry_count < 3
    ORDER BY created_on ASC;
END

GO

-- Stored Procedure: usp_EmailMessage_Insert
GO
-- =============================================
-- Procedure: usp_EmailMessage_Insert
-- Description: Inserts a new email message into SD_email_message table
-- NOTE: Adjust column names to match your SD_email_message table structure
-- =============================================
CREATE   PROCEDURE [dbo].[usp_EmailMessage_Insert]
    @WorkOrderId BIGINT = NULL,
    @ToEmail NVARCHAR(255),
    @ToName NVARCHAR(255) = NULL,
    @FromEmail NVARCHAR(255) = NULL,
    @Subject NVARCHAR(500),
    @Body NVARCHAR(MAX),
    @EmailType NVARCHAR(50) = 'Notification',
    @Status NVARCHAR(50) = 'Pending'
AS
BEGIN
    SET NOCOUNT ON;

    -- Adjust these column names to match your SD_email_message table structure
    INSERT INTO dbo.SD_email_message (
        --work_order_id,
        msg_to,
   --     to_name,
   --     from_email,
        msg_subject,
        msgbody,
        msg_type,
      --  status,
        created_on,
        scheduled_to
        --,retry_count
    )
    VALUES (
      --  @WorkOrderId,
        @ToEmail,
   --     @ToName,
  --      @FromEmail,
        @Subject,
        @Body,
        @EmailType,
      --  @Status,
        GETDATE(),
        GETDATE()
      --  ,0
    );

    -- Return the new ID
    SELECT SCOPE_IDENTITY() AS Id;
END

GO

-- Stored Procedure: usp_EmailMessage_UpdateStatus
GO
-- =============================================
-- Procedure: usp_EmailMessage_UpdateStatus
-- Description: Updates the status of an email message after sending
-- NOTE: Adjust column names to match your SD_email_message table structure
-- =============================================
CREATE   PROCEDURE [dbo].[usp_EmailMessage_UpdateStatus]
    @Id BIGINT,
    @Status NVARCHAR(50),
    @ErrorMessage NVARCHAR(MAX) = NULL,
    @SentOn DATETIME = NULL
AS
BEGIN
    SET NOCOUNT ON;

    -- Adjust column names to match your SD_email_message table structure
    iNSERT INTO dbo.SD_email_errorlog
    (
    error_msg
    ,error_time
    ,email_rowid
    )
    vALUES
    (  -- status = @Status,
        
        @ErrorMessage,
        @SentOn,
        @Id
     --  , retry_count = CASE WHEN @Status = 'Failed' THEN retry_count + 1 ELSE retry_count END
  )
  --  WHERE id = @Id;
END

GO

-- Stored Procedure: usp_Holiday_Create
GO

-- =============================================
-- Stored Procedure: usp_Holiday_Create
-- Description: Creates a new holiday
-- =============================================
CREATE   PROCEDURE [dbo].[usp_Holiday_Create]
    @HolidayDate DATE,
    @Description NVARCHAR(200) = NULL,
    @NewHolidayId INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO dbo.Holidays (HolidayDate, Description, CreatedDate)
    VALUES (@HolidayDate, @Description, GETDATE());

    SET @NewHolidayId = SCOPE_IDENTITY();
END

GO

-- Stored Procedure: usp_Holiday_Delete
GO

-- =============================================
-- Stored Procedure: usp_Holiday_Delete
-- Description: Deletes a holiday
-- =============================================
CREATE   PROCEDURE [dbo].[usp_Holiday_Delete]
    @HolidayId INT
AS
BEGIN
    SET NOCOUNT ON;

    DELETE FROM dbo.Holidays
    WHERE HolidayId = @HolidayId;

    SELECT @@ROWCOUNT AS RowsAffected;
END

GO

-- Stored Procedure: usp_Holiday_GetByDateRange
GO

-- =============================================
-- Stored Procedure: usp_Holiday_GetByDateRange
-- Description: Gets holidays within a date range
-- =============================================
CREATE   PROCEDURE [dbo].[usp_Holiday_GetByDateRange]
    @StartDate DATE,
    @EndDate DATE
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        HolidayId,
        HolidayDate,
        Description,
        CreatedDate
    FROM dbo.Holidays
    WHERE HolidayDate >= @StartDate
      AND HolidayDate <= @EndDate
    ORDER BY HolidayDate;
END

GO

-- Stored Procedure: usp_Holiday_List
GO
-- =============================================
-- Stored Procedure: usp_Holiday_List
-- Description: Gets all holidays
-- =============================================
CREATE   PROCEDURE [dbo].[usp_Holiday_List]
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        HolidayId,
        HolidayDate,
        Description,
        CreatedDate
    FROM dbo.Holidays
    ORDER BY HolidayDate DESC;
END

GO

-- Stored Procedure: usp_M365Config_Get
GO
CREATE   PROCEDURE [dbo].[usp_M365Config_Get]
AS
BEGIN
    SET NOCOUNT ON;

    SELECT TOP 1
        AppID AS ClientId,
        TenantID AS TenantId
    FROM dbo.SD_controlfile;
END

GO

-- Stored Procedure: usp_Mode_List
GO

-- =============================================
-- Stored Procedure: usp_Mode_List
-- Description: Gets all modes
-- =============================================
CREATE   PROCEDURE [dbo].[usp_Mode_List]
AS
BEGIN
    SET NOCOUNT ON;
    SELECT MODEID AS ModeId, MODENAME AS ModeName, MODEDESCRIPTION AS Description, ISDELETED AS IsActive
    FROM dbo.ModeDefinition
    WHERE ISDELETED = 0 OR ISDELETED IS NULL
    ORDER BY MODENAME;
END

GO

-- Stored Procedure: usp_Permission_GetAll
GO
-- =============================================
-- Stored Procedure: usp_Permission_GetAll
-- Description: Returns all permission definitions ordered by DisplayOrder
-- =============================================
CREATE   PROCEDURE [dbo].[usp_Permission_GetAll]
AS
BEGIN
    SET NOCOUNT ON;

    SELECT PermissionId, PermissionKey, Module, DisplayName, DisplayOrder
    FROM dbo.Permission
    ORDER BY DisplayOrder, PermissionKey;
END

GO

-- Stored Procedure: usp_Priority_List
GO

-- =============================================
-- Stored Procedure: usp_Priority_List
-- Description: Gets all priorities
-- =============================================
CREATE   PROCEDURE [dbo].[usp_Priority_List]
AS
BEGIN
    SET NOCOUNT ON;
    SELECT PRIORITYID AS PriorityId, PRIORITYNAME AS PriorityName, PRIORITYDESCRIPTION AS Description, PRIORITYCOLOR AS ColorCode, PRIORITYORDER AS DisplayOrder, 1 AS IsActive
    FROM dbo.PriorityDefinition
    ORDER BY DISPLAYORDER, PRIORITYNAME;
END

GO

-- Stored Procedure: usp_Requester_GetByEmail
GO

-- =============================================
-- Stored Procedure: usp_Requester_GetByEmail
-- Description: Gets requester by email address
-- =============================================
CREATE   PROCEDURE [dbo].[usp_Requester_GetByEmail]
    @Email NVARCHAR(255)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        RequesterId,
        e.emp_name as Name,
        Email_Address AS Email,
        con.mobile_number as Phone,
        e.department as Department,
        e.company_name as Location,
        e.emp_id AS EmployeeId,
        CASE When e.Status='A' Then 1 else 0 end AS IsActive
    FROM dbo.Requester r
     LEFT JOIN dbo.EMPLOYEE_LIST e ON r.Email_Address = e.email
     left Join dbo.tbl_employee_contact_detail con on e.emp_id=con.Emp_id
    WHERE r.Email_Address = @Email;
END

GO

-- Stored Procedure: usp_Requester_GetById
GO

-- =============================================
-- Stored Procedure: usp_Requester_GetById
-- Description: Gets requester by ID
-- =============================================
CREATE   PROCEDURE [dbo].[usp_Requester_GetById]
    @RequesterId BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        RequesterId,
        e.emp_name as  Name,
        Email_Address AS Email,
        con.mobile_number as  Phone,
        e.department as Department,
        e.company_name as Location,
        e.emp_id AS EmployeeId,
        CASE When e.Status='A' Then 1 else 0 end  AS IsActive
    FROM dbo.Requester r
     LEFT JOIN dbo.EMPLOYEE_LIST e ON r.Email_Address = e.email
     left Join dbo.tbl_employee_contact_detail con on e.emp_id=con.Emp_id
    WHERE RequesterId = @RequesterId;
END

GO

-- Stored Procedure: usp_Requester_List
GO

-- =============================================
-- Stored Procedure: usp_Requester_List
-- Description: Gets all unique requesters from Requester view
-- =============================================
CREATE   PROCEDURE [dbo].[usp_Requester_List]
AS
BEGIN
    SET NOCOUNT ON;
    SELECT DISTINCT
        0 AS RequesterId,
        Full_Name AS Name,
        Email_Address AS Email,
        NULL AS Phone,
        NULL AS Department,
        NULL AS Location,
        NULL AS EmployeeId,
        1 AS IsActive
    FROM dbo.Requester
    WHERE Email_Address IS NOT NULL AND Email_Address <> ''
    ORDER BY Full_Name;
END

GO

-- Stored Procedure: usp_Requester_Search
GO

-- =============================================
-- Stored Procedure: usp_Requester_Search
-- Description: Searches requesters by name or email
-- =============================================
CREATE   PROCEDURE [dbo].[usp_Requester_Search]
    @SearchTerm NVARCHAR(100)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT TOP 50
        RequesterId,
        e.emp_name as  Name,
        Email_Address AS Email,
        con.mobile_number as  Phone,
        e.department as Department,
        e.company_name as Location,
        e.emp_id AS EmployeeId,
        CASE When e.Status='A' Then 1 else 0 end  AS IsActive
    FROM dbo.Requester r
        LEFT JOIN dbo.EMPLOYEE_LIST e ON r.Email_Address = e.email
     left Join dbo.tbl_employee_contact_detail con on e.emp_id=con.Emp_id

    WHERE (e.emp_name LIKE '%' + @SearchTerm + '%'
           OR e.email LIKE '%' + @SearchTerm + '%'
           OR e.emp_id LIKE '%' + @SearchTerm + '%')
--      AND ( r.= 0 OR IsDeleted IS NULL)
    ORDER BY Name;
END

GO

-- Stored Procedure: usp_RequestType_List
GO

-- =============================================
-- Stored Procedure: usp_RequestType_List
-- Description: Gets all request types
-- =============================================
CREATE   PROCEDURE [dbo].[usp_RequestType_List]
AS
BEGIN
    SET NOCOUNT ON;
    SELECT REQUESTTYPEID AS RequestTypeId, Name AS RequestTypeName, DESCRIPTION AS Description, ISDELETED AS IsActive
    FROM dbo.RequestTypeDefinition
    WHERE ISDELETED = 0 OR ISDELETED IS NULL
    ORDER BY REQUESTTYPENAME;
END

GO

-- Stored Procedure: usp_Role_Create
GO
-- =============================================
-- Stored Procedure: usp_Role_Create
-- Description: Creates a new role with duplicate check
-- =============================================
CREATE   PROCEDURE [dbo].[usp_Role_Create]
    @RoleName NVARCHAR(50),
    @Description NVARCHAR(200) = NULL,
    @TicketScope NVARCHAR(20) = 'all',
    @NewRoleId INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1 FROM dbo.RoleDefinition WHERE RoleName = @RoleName)
    BEGIN
        RAISERROR('A role with this name already exists.', 16, 1);
        RETURN;
    END

    INSERT INTO dbo.RoleDefinition (RoleName, [Description], IsActive, CreatedDate, TicketScope)
    VALUES (@RoleName, @Description, 1, GETDATE(), @TicketScope);

    SET @NewRoleId = SCOPE_IDENTITY();
END

GO

-- Stored Procedure: usp_Role_Delete
GO
-- =============================================
-- Stored Procedure: usp_Role_Delete
-- Description: Deletes a role (blocked if assigned to users)
-- =============================================
CREATE   PROCEDURE [dbo].[usp_Role_Delete]
    @RoleId INT
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1 FROM dbo.Users WHERE RoleId = @RoleId)
    BEGIN
        RAISERROR('Cannot delete role: it is assigned to one or more users.', 16, 1);
        RETURN;
    END

    DELETE FROM dbo.RolePermission WHERE RoleId = @RoleId;
    DELETE FROM dbo.RoleDefinition WHERE RoleId = @RoleId;
    SELECT @@ROWCOUNT AS RowsAffected;
END

GO

-- Stored Procedure: usp_Role_GetActiveList
GO
-- =============================================
-- Stored Procedure: usp_Role_GetActiveList
-- Description: Gets active roles for dropdowns
-- =============================================
CREATE   PROCEDURE [dbo].[usp_Role_GetActiveList]
AS
BEGIN
    SET NOCOUNT ON;

    SELECT RoleId, RoleName
    FROM dbo.RoleDefinition
    WHERE IsActive = 1
    ORDER BY RoleName;
END

GO

-- Stored Procedure: usp_Role_GetById
GO
-- =============================================
-- Stored Procedure: usp_Role_GetById
-- Description: Gets a role by ID
-- =============================================
CREATE   PROCEDURE [dbo].[usp_Role_GetById]
    @RoleId INT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT RoleId, RoleName, [Description], IsActive, CreatedDate, TicketScope
    FROM dbo.RoleDefinition
    WHERE RoleId = @RoleId;
END

GO

-- Stored Procedure: usp_Role_List
GO
-- =============================================
-- Stored Procedure: usp_Role_List
-- Description: Gets all roles
-- =============================================
CREATE   PROCEDURE [dbo].[usp_Role_List]
AS
BEGIN
    SET NOCOUNT ON;

    SELECT RoleId, RoleName, [Description], IsActive, CreatedDate, TicketScope
    FROM dbo.RoleDefinition
    ORDER BY RoleName;
END

GO

-- Stored Procedure: usp_Role_Update
GO
-- =============================================
-- Stored Procedure: usp_Role_Update
-- Description: Updates a role and cascades name changes to Users
-- =============================================
CREATE   PROCEDURE [dbo].[usp_Role_Update]
    @RoleId INT,
    @RoleName NVARCHAR(50),
    @Description NVARCHAR(200) = NULL,
    @IsActive BIT = 1,
    @TicketScope NVARCHAR(20) = 'all'
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1 FROM dbo.RoleDefinition WHERE RoleName = @RoleName AND RoleId <> @RoleId)
    BEGIN
        RAISERROR('A role with this name already exists.', 16, 1);
        RETURN;
    END

    DECLARE @OldRoleName NVARCHAR(50);
    SELECT @OldRoleName = RoleName FROM dbo.RoleDefinition WHERE RoleId = @RoleId;

    UPDATE dbo.RoleDefinition
    SET RoleName = @RoleName,
        [Description] = @Description,
        IsActive = @IsActive,
        TicketScope = @TicketScope
    WHERE RoleId = @RoleId;

    -- Cascade role name change to Users table
    IF @OldRoleName <> @RoleName
    BEGIN
        UPDATE dbo.Users SET [Role] = @RoleName WHERE RoleId = @RoleId;
    END

    SELECT @@ROWCOUNT AS RowsAffected;
END

GO

-- Stored Procedure: usp_RolePermission_GetByRoleId
GO
-- =============================================
-- Stored Procedure: usp_RolePermission_GetByRoleId
-- Description: Returns permission keys and IDs for a specific role
-- =============================================
CREATE   PROCEDURE [dbo].[usp_RolePermission_GetByRoleId]
    @RoleId INT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT p.PermissionId, p.PermissionKey
    FROM dbo.RolePermission rp
    INNER JOIN dbo.Permission p ON rp.PermissionId = p.PermissionId
    WHERE rp.RoleId = @RoleId
    ORDER BY p.DisplayOrder;
END

GO

-- Stored Procedure: usp_RolePermission_Save
GO
CREATE   PROCEDURE [dbo].[usp_RolePermission_Save]
    @RoleId INT,
    @PermissionIds NVARCHAR(MAX),
    @TicketScope NVARCHAR(20) = 'all'
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRANSACTION;

    DELETE FROM dbo.RolePermission WHERE RoleId = @RoleId;

    IF @PermissionIds IS NOT NULL AND LEN(LTRIM(RTRIM(@PermissionIds))) > 0
    BEGIN
        INSERT INTO dbo.RolePermission (RoleId, PermissionId)
        SELECT @RoleId, CAST(value AS INT)
        FROM STRING_SPLIT(@PermissionIds, ',')
        WHERE LTRIM(RTRIM(value)) <> '';
    END

    UPDATE dbo.RoleDefinition
    SET TicketScope = @TicketScope
    WHERE RoleId = @RoleId;

    COMMIT TRANSACTION;
END

GO

-- Stored Procedure: usp_Site_List
GO

-- =============================================
-- Stored Procedure: usp_Site_List
-- Description: Gets all sites
-- =============================================
CREATE   PROCEDURE [dbo].[usp_Site_List]
AS
BEGIN
    SET NOCOUNT ON;
    SELECT SITEID AS SiteId, SITENAME AS SiteName, NULL AS Address, ISDELETED AS IsActive
    FROM dbo.SiteDefinition
    WHERE ISDELETED = 0 OR ISDELETED IS NULL
    ORDER BY SITENAME;
END

GO

-- Stored Procedure: usp_SLA_Create
GO

-- =============================================
-- Stored Procedure: usp_SLA_Create
-- Description: Creates a new SLA
-- =============================================
CREATE   PROCEDURE [dbo].[usp_SLA_Create]
    @SLAName NVARCHAR(200),
    @CategoryId BIGINT,
    @SubCategoryId BIGINT = NULL,
    @ResolutionDays INT = 0,
    @ResolutionHours INT = 0,
    @NewSLAId BIGINT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    -- Auto-generate SLAID (not an identity column)
    SELECT @NewSLAId = ISNULL(MAX(SLAID), 0) + 1 FROM dbo.SLADefinition;

    INSERT INTO dbo.SLADefinition (
        SLAID,
        SLANAME,
        CatalogID,
        SUBCATEGORYID,
        DUEBYDAYS,
        DUEBYHOURS,
        IsActive,
        CREATEDTIME
    )
    VALUES (
        @NewSLAId,
        @SLAName,
        @CategoryId,
        @SubCategoryId,
        @ResolutionDays,
        @ResolutionHours,
        1,
        GETDATE()
    );

    SET @NewSLAId = SCOPE_IDENTITY();
END

GO

-- Stored Procedure: usp_SLA_Delete
GO

-- =============================================
-- Stored Procedure: usp_SLA_Delete
-- Description: Deletes (deactivates) an SLA
-- =============================================
CREATE   PROCEDURE [dbo].[usp_SLA_Delete]
    @SLAId BIGINT
AS
BEGIN
    SET NOCOUNT ON;

    UPDATE dbo.SLADefinition
    SET IsActive = 0,
        MODIFIEDTIME = GETDATE()
    WHERE SLAID = @SLAId;

    SELECT @@ROWCOUNT AS RowsAffected;
END

GO

-- Stored Procedure: usp_SLA_GetByCategory
GO

-- =============================================
-- Stored Procedure: usp_SLA_GetByCategory
-- Description: Gets SLA for a category (and optionally subcategory)
-- =============================================
CREATE   PROCEDURE [dbo].[usp_SLA_GetByCategory]
    @CategoryId BIGINT,
    @SubCategoryId BIGINT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    SELECT TOP 1
        s.SLAID AS SLAId,
        s.SLANAME AS SLAName,
        s.CatalogID AS CategoryId,
        c.CATEGORYNAME AS CategoryName,
        s.SUBCATEGORYID AS SubCategoryId,
        sc.NAME AS SubCategoryName,
        ISNULL(s.DUEBYDAYS, 0) AS ResolutionDays,
        ISNULL(s.DUEBYHOURS, 0) AS ResolutionHours,
        ISNULL(s.IsActive, 1) AS IsActive,
        s.CREATEDTIME AS CreatedDate,
        s.MODIFIEDTIME AS ModifiedDate
    FROM dbo.SLADefinition s
    LEFT JOIN dbo.CategoryDefinition c ON s.CatalogID = c.CATEGORYID
    LEFT JOIN dbo.SubCategoryDefinition sc ON s.SUBCATEGORYID = sc.SUBCATEGORYID
    WHERE s.CatalogID = @CategoryId
      AND (@SubCategoryId IS NULL OR s.SUBCATEGORYID = @SubCategoryId)
      AND ISNULL(s.ISDELETED, 0) = 0
    ORDER BY s.SUBCATEGORYID DESC;
END

GO

-- Stored Procedure: usp_SLA_GetById
GO

-- =============================================
-- Stored Procedure: usp_SLA_GetById
-- Description: Gets SLA by ID
-- =============================================
CREATE   PROCEDURE [dbo].[usp_SLA_GetById]
    @SLAId BIGINT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        s.SLAID AS SLAId,
        s.SLANAME AS SLAName,
        s.CatalogID AS CategoryId,
        c.CATEGORYNAME AS CategoryName,
        s.SUBCATEGORYID AS SubCategoryId,
        sc.NAME AS SubCategoryName,
        ISNULL(s.DUEBYDAYS, 0) AS ResolutionDays,
        ISNULL(s.DUEBYHOURS, 0) AS ResolutionHours,
        ISNULL(s.IsActive, 1) AS IsActive,
        s.CREATEDTIME AS CreatedDate,
        s.MODIFIEDTIME AS ModifiedDate
    FROM dbo.SLADefinition s
    LEFT JOIN dbo.CategoryDefinition c ON s.CatalogID = c.CATEGORYID
    LEFT JOIN dbo.SubCategoryDefinition sc ON c.CATEGORYID = sc.CATEGORYID
    WHERE s.SLAID = @SLAId;
END

GO

-- Stored Procedure: usp_SLA_List
GO
-- =============================================
-- Stored Procedure: usp_SLA_List
-- Description: Gets all SLA configurations
-- =============================================
CREATE   PROCEDURE [dbo].[usp_SLA_List]
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        s.SLAID AS SLAId,
        s.SLANAME AS SLAName,
        s.CatalogID AS CategoryId,
        c.CATEGORYNAME AS CategoryName,
        s.SUBCATEGORYID AS SubCategoryId,
        sc.NAME AS SubCategoryName,
        ISNULL(s.DUEBYDAYS, 0) AS ResolutionDays,
        ISNULL(s.DUEBYHOURS, 0) AS ResolutionHours,
        ISNULL(s.IsActive, 1) AS IsActive,
        s.CREATEDTIME AS CreatedDate,
        s.MODIFIEDTIME AS ModifiedDate
    FROM dbo.SLADefinition s
    LEFT JOIN dbo.CategoryDefinition c ON s.CatalogID = c.CATEGORYID
    LEFT JOIN dbo.SubCategoryDefinition sc ON s.CatalogID = sc.CATEGORYID
    ORDER BY c.CATEGORYNAME, sc.NAME;
END

GO

-- Stored Procedure: usp_SLA_Update
GO

-- =============================================
-- Stored Procedure: usp_SLA_Update
-- Description: Updates an SLA
-- =============================================
CREATE   PROCEDURE [dbo].[usp_SLA_Update]
    @SLAId BIGINT,
    @SLAName NVARCHAR(200) = NULL,
    @ResolutionDays INT = NULL,
    @ResolutionHours INT = NULL,
    @IsActive BIT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    UPDATE dbo.SLADefinition
    SET
        SLANAME = COALESCE(@SLAName, SLANAME),
        DUEBYDAYS = COALESCE(@ResolutionDays, DUEBYDAYS),
        DUEBYHOURS = COALESCE(@ResolutionHours, DUEBYHOURS),
        IsActive = COALESCE(@IsActive, IsActive),
        MODIFIEDTIME = GETDATE()
    WHERE SLAID = @SLAId;

    SELECT @@ROWCOUNT AS RowsAffected;
END

GO

-- Stored Procedure: usp_Status_List
GO
-- =============================================
-- Stored Procedure: usp_Status_List
-- Description: Gets all statuses (optionally only active ones)
-- =============================================
CREATE   PROCEDURE [dbo].[usp_Status_List]
    @ActiveOnly BIT = 0
AS
BEGIN
    SET NOCOUNT ON;
    SELECT STATUSID AS StatusId, STATUSNAME AS StatusName, STATUSDESCRIPTION AS Description,  1 AS DisplayOrder, 1 AS IsActive
    FROM dbo.StatusDefinition
    WHERE (@ActiveOnly = 0 OR ISDELETED = 0 OR ISDELETED IS NULL)
    ORDER BY DISPLAYORDER, STATUSNAME;
END

GO

-- Stored Procedure: usp_StatusReason_ListByStatus
GO
-- =============================================
-- Stored Procedure: usp_StatusReason_ListByStatus
-- Description: Gets active predefined reasons for a specific status
-- =============================================
CREATE   PROCEDURE [dbo].[usp_StatusReason_ListByStatus]
    @StatusId BIGINT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        Id,
        StatusId,
        ReasonText,
        DisplayOrder,
        IsActive
    FROM dbo.StatusReasonDefinition
    WHERE StatusId = @StatusId
      AND IsActive = 1
    ORDER BY DisplayOrder, ReasonText;
END

GO

-- Stored Procedure: usp_SubCategory_ListByCategory
GO

-- =============================================
-- Stored Procedure: usp_SubCategory_ListByCategory
-- Description: Gets subcategories for a category
-- =============================================
CREATE   PROCEDURE [dbo].[usp_SubCategory_ListByCategory]
    @CategoryId BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT SUBCATEGORYID AS SubCategoryId, CATEGORYID AS CategoryId, NAME AS SubCategoryName, DESCRIPTION AS Description, 1 AS IsActive
    FROM dbo.SubCategoryDefinition
    WHERE CATEGORYID = @CategoryId
      AND (ISDELETED = 0 OR ISDELETED IS NULL)
    ORDER BY SUBCATEGORYNAME;
END

GO

-- Stored Procedure: usp_Technician_List
GO

-- =============================================
-- Stored Procedure: usp_Technician_List
-- Description: Gets all technicians
-- =============================================
CREATE   PROCEDURE [dbo].[usp_Technician_List]
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        t.TECHNICIANID AS TechnicianId,
        COALESCE(e.emp_name, t.[TECHNICIAN_NAME]) AS TechnicianName,
        COALESCE(e.email, t.[Emp_EmailID]) AS Email,
        con.telephone_number AS Phone,
        t.TECHNICIANGROUPID AS TechnicianGroupId,
        tg.TECHNICIANGROUPNAME AS TechnicianGroupName,
        t.TECHNICIAN_EMPID AS EmployeeId,
        1 AS IsActive
    FROM dbo.Technicians t
    LEFT JOIN dbo.TechnicianGroupDefinition tg ON t.TECHNICIANGROUPID = tg.TECHNICIANGROUPID
    LEFT JOIN dbo.EMPLOYEE_LIST e ON t.TECHNICIAN_EMPID = e.emp_id
    left Join dbo.tbl_employee_contact_detail con on e.emp_id=con.Emp_id
    WHERE t.ISDELETED = 0 OR t.ISDELETED IS NULL
    ORDER BY COALESCE(e.emp_name, t.[TECHNICIAN_NAME]);
END

GO

-- Stored Procedure: usp_Technician_ListByCategory
GO

-- =============================================
-- Stored Procedure: usp_Technician_ListByCategory
-- Description: Gets technicians mapped to a category
-- =============================================
CREATE   PROCEDURE [dbo].[usp_Technician_ListByCategory]
    @CategoryId BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        t.TECHNICIANID AS TechnicianId,
        COALESCE(e.emp_name, t.[TECHNICIAN_NAME]) AS TechnicianName,
        COALESCE(e.email, t.[Emp_EmailID]) AS Email,
        con.telephone_number AS Phone,
        t.TECHNICIANGROUPID AS TechnicianGroupId,
        tg.TECHNICIANGROUPNAME AS TechnicianGroupName,
        t.TECHNICIAN_EMPID AS EmployeeId,
        1 AS IsActive
    FROM dbo.CategoryConsultantMapping cm
    INNER JOIN dbo.Technicians t ON cm.[TechnicianId] = t.TECHNICIANID
    LEFT JOIN dbo.TechnicianGroupDefinition tg ON t.TECHNICIANGROUPID = tg.TECHNICIANGROUPID
    LEFT JOIN dbo.EMPLOYEE_LIST e ON t.TECHNICIAN_EMPID = e.emp_id
     left Join dbo.tbl_employee_contact_detail con on e.emp_id=con.Emp_id
    WHERE cm.CategoryId = @CategoryId
      AND cm.IsActive = 1
      AND (t.ISDELETED = 0 OR t.ISDELETED IS NULL)
    ORDER BY cm.AssignmentOrder, COALESCE(e.emp_name, t.[TECHNICIAN_NAME]);
END

GO

-- Stored Procedure: usp_TechnicianGroup_List
GO

-- =============================================
-- Stored Procedure: usp_TechnicianGroup_List
-- Description: Gets all technician groups
-- =============================================
CREATE   PROCEDURE [dbo].[usp_TechnicianGroup_List]
AS
BEGIN
    SET NOCOUNT ON;
    SELECT TECHNICIANGROUPID AS TechnicianGroupId, TECHNICIANGROUPNAME AS GroupName, TECHNICIANGROUPNAME AS Description, ISDELETED AS IsActive
    FROM dbo.TechnicianGroupDefinition
    WHERE ISDELETED = 0 OR ISDELETED IS NULL
    ORDER BY TECHNICIANGROUPNAME;
END

GO

-- Stored Procedure: usp_User_Create
GO
-- =============================================
-- Stored Procedure: usp_User_Create
-- Description: Creates a new user with role assignment
-- =============================================
CREATE   PROCEDURE [dbo].[usp_User_Create]
    @Username NVARCHAR(100),
    @PasswordHash NVARCHAR(500),
    @Email NVARCHAR(200) = NULL,
    @FullName NVARCHAR(200) = NULL,
    @RoleId INT,
    @NewUserId INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1 FROM dbo.Users WHERE Username = @Username)
    BEGIN
        RAISERROR('A user with this username already exists.', 16, 1);
        RETURN;
    END

    DECLARE @RoleName NVARCHAR(50);
    SELECT @RoleName = RoleName FROM dbo.RoleDefinition WHERE RoleId = @RoleId;

    IF @RoleName IS NULL
    BEGIN
        RAISERROR('Invalid role specified.', 16, 1);
        RETURN;
    END

    INSERT INTO dbo.Users (Username, PasswordHash, Email, FullName, [Role], RoleId, IsActive, CreatedDate)
    VALUES (@Username, @PasswordHash, @Email, @FullName, @RoleName, @RoleId, 1, GETDATE());

    SET @NewUserId = SCOPE_IDENTITY();
END

GO

-- Stored Procedure: usp_User_GetById
GO
-- =============================================
-- Stored Procedure: usp_User_GetById
-- Description: Gets user details by user ID
-- =============================================
CREATE   PROCEDURE [dbo].[usp_User_GetById]
    @UserId INT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        UserId,
        Username,
        PasswordHash,
        Email,
        FullName,
        Role,
        IsActive,
        CreatedDate
    FROM [dbo].[Users]
    WHERE UserId = @UserId;
END

GO

-- Stored Procedure: usp_User_GetByUsername
GO
-- =============================================
-- Stored Procedure: usp_User_GetByUsername
-- Description: Gets user details by username
-- =============================================
CREATE   PROCEDURE [dbo].[usp_User_GetByUsername]
    @Username NVARCHAR(100)
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        UserId,
        Username,
        PasswordHash,
        Email,
        FullName,
        Role,
        IsActive,
        CreatedDate
    FROM [dbo].[Users]
    WHERE Username = @Username;
END

GO

-- Stored Procedure: usp_User_GetPermissions
GO
-- =============================================
-- Stored Procedure: usp_User_GetPermissions
-- Description: Returns permission keys and ticket scope for a user
-- =============================================
CREATE   PROCEDURE [dbo].[usp_User_GetPermissions]
    @UserId INT
AS
BEGIN
    SET NOCOUNT ON;

    -- Return permission keys
    SELECT p.PermissionKey
    FROM dbo.Users u
    INNER JOIN dbo.RolePermission rp ON u.RoleId = rp.RoleId
    INNER JOIN dbo.Permission p ON rp.PermissionId = p.PermissionId
    WHERE u.UserId = @UserId;

    -- Return ticket scope
    SELECT rd.TicketScope
    FROM dbo.Users u
    INNER JOIN dbo.RoleDefinition rd ON u.RoleId = rd.RoleId
    WHERE u.UserId = @UserId;
END

GO

-- Stored Procedure: usp_User_List
GO
-- =============================================
-- Stored Procedure: usp_User_List
-- Description: Paginated user list with search and filters
-- =============================================
CREATE   PROCEDURE [dbo].[usp_User_List]
    @Page INT = 1,
    @PageSize INT = 20,
    @SearchTerm NVARCHAR(200) = NULL,
    @Role NVARCHAR(50) = NULL,
    @IsActive BIT = NULL,
    @SortBy NVARCHAR(50) = 'CreatedDate',
    @SortDirection NVARCHAR(4) = 'DESC',
    @TotalCount INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @Offset INT = (@Page - 1) * @PageSize;

    SELECT @TotalCount = COUNT(*)
    FROM dbo.Users u
    WHERE (@SearchTerm IS NULL OR u.Username LIKE '%' + @SearchTerm + '%'
           OR u.FullName LIKE '%' + @SearchTerm + '%' OR u.Email LIKE '%' + @SearchTerm + '%')
      AND (@Role IS NULL OR u.[Role] = @Role)
      AND (@IsActive IS NULL OR u.IsActive = @IsActive);

    SELECT
        u.UserId,
        u.Username,
        u.Email,
        u.FullName,
        u.[Role],
        u.RoleId,
        u.IsActive,
        u.CreatedDate
    FROM dbo.Users u
    WHERE (@SearchTerm IS NULL OR u.Username LIKE '%' + @SearchTerm + '%'
           OR u.FullName LIKE '%' + @SearchTerm + '%' OR u.Email LIKE '%' + @SearchTerm + '%')
      AND (@Role IS NULL OR u.[Role] = @Role)
      AND (@IsActive IS NULL OR u.IsActive = @IsActive)
    ORDER BY
        CASE WHEN @SortBy = 'CreatedDate' AND @SortDirection = 'DESC' THEN u.CreatedDate END DESC,
        CASE WHEN @SortBy = 'CreatedDate' AND @SortDirection = 'ASC' THEN u.CreatedDate END ASC,
        CASE WHEN @SortBy = 'Username' AND @SortDirection = 'ASC' THEN u.Username END ASC,
        CASE WHEN @SortBy = 'Username' AND @SortDirection = 'DESC' THEN u.Username END DESC,
        u.CreatedDate DESC
    OFFSET @Offset ROWS
    FETCH NEXT @PageSize ROWS ONLY;
END

GO

-- Stored Procedure: usp_User_ResetPassword
GO
-- =============================================
-- Stored Procedure: usp_User_ResetPassword
-- Description: Resets a user's password
-- =============================================
CREATE   PROCEDURE [dbo].[usp_User_ResetPassword]
    @UserId INT,
    @NewPasswordHash NVARCHAR(500)
AS
BEGIN
    SET NOCOUNT ON;

    UPDATE dbo.Users
    SET PasswordHash = @NewPasswordHash
    WHERE UserId = @UserId;

    SELECT @@ROWCOUNT AS RowsAffected;
END

GO

-- Stored Procedure: usp_User_ToggleActive
GO
-- =============================================
-- Stored Procedure: usp_User_ToggleActive
-- Description: Activates or deactivates a user
-- =============================================
CREATE   PROCEDURE [dbo].[usp_User_ToggleActive]
    @UserId INT,
    @IsActive BIT
AS
BEGIN
    SET NOCOUNT ON;

    UPDATE dbo.Users
    SET IsActive = @IsActive
    WHERE UserId = @UserId;

    SELECT @@ROWCOUNT AS RowsAffected;
END

GO

-- Stored Procedure: usp_User_Update
GO
-- =============================================
-- Stored Procedure: usp_User_Update
-- Description: Updates user details and role
-- =============================================
CREATE   PROCEDURE [dbo].[usp_User_Update]
    @UserId INT,
    @Email NVARCHAR(200) = NULL,
    @FullName NVARCHAR(200) = NULL,
    @RoleId INT,
    @IsActive BIT = 1
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @RoleName NVARCHAR(50);
    SELECT @RoleName = RoleName FROM dbo.RoleDefinition WHERE RoleId = @RoleId;

    IF @RoleName IS NULL
    BEGIN
        RAISERROR('Invalid role specified.', 16, 1);
        RETURN;
    END

    UPDATE dbo.Users
    SET Email = @Email,
        FullName = @FullName,
        [Role] = @RoleName,
        RoleId = @RoleId,
        IsActive = @IsActive
    WHERE UserId = @UserId;

    SELECT @@ROWCOUNT AS RowsAffected;
END

GO

-- Stored Procedure: usp_WorkingHours_Get
GO

-- =============================================
-- Stored Procedure: usp_WorkingHours_Get
-- Description: Gets working hours configuration
-- =============================================
CREATE   PROCEDURE [dbo].[usp_WorkingHours_Get]
AS
BEGIN
    SET NOCOUNT ON;

    SELECT TOP 1
        Id,
        StartTime,
        EndTime,
        MondayWorking,
        TuesdayWorking,
        WednesdayWorking,
        ThursdayWorking,
        FridayWorking,
        SaturdayWorking,
        SundayWorking
    FROM dbo.WorkingHours;
END

GO

-- Stored Procedure: usp_WorkingHours_Update
GO

-- =============================================
-- Stored Procedure: usp_WorkingHours_Update
-- Description: Updates working hours configuration
-- =============================================
CREATE   PROCEDURE [dbo].[usp_WorkingHours_Update]
    @StartTime TIME,
    @EndTime TIME,
    @MondayWorking BIT,
    @TuesdayWorking BIT,
    @WednesdayWorking BIT,
    @ThursdayWorking BIT,
    @FridayWorking BIT,
    @SaturdayWorking BIT,
    @SundayWorking BIT
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1 FROM dbo.WorkingHours)
    BEGIN
        UPDATE dbo.WorkingHours
        SET
            StartTime = @StartTime,
            EndTime = @EndTime,
            MondayWorking = @MondayWorking,
            TuesdayWorking = @TuesdayWorking,
            WednesdayWorking = @WednesdayWorking,
            ThursdayWorking = @ThursdayWorking,
            FridayWorking = @FridayWorking,
            SaturdayWorking = @SaturdayWorking,
            SundayWorking = @SundayWorking;
    END
    ELSE
    BEGIN
        INSERT INTO dbo.WorkingHours (
            StartTime, EndTime,
            MondayWorking, TuesdayWorking, WednesdayWorking,
            ThursdayWorking, FridayWorking, SaturdayWorking, SundayWorking
        )
        VALUES (
            @StartTime, @EndTime,
            @MondayWorking, @TuesdayWorking, @WednesdayWorking,
            @ThursdayWorking, @FridayWorking, @SaturdayWorking, @SundayWorking
        );
    END

    SELECT @@ROWCOUNT AS RowsAffected;
END

GO

-- Stored Procedure: usp_WorkOrder_Create
GO
-- =============================================
-- Stored Procedure: usp_WorkOrder_Create
-- Description: Creates a new work order with auto-calculated due date
-- =============================================
CREATE   PROCEDURE [dbo].[usp_WorkOrder_Create]
    @Title NVARCHAR(500),
    @Description NVARCHAR(MAX) = NULL,
    @RequesterId BIGINT,
    @PriorityId BIGINT = NULL,
    @CategoryId BIGINT,
    @SubCategoryId BIGINT = NULL,
    @TechnicianId BIGINT = NULL,
    @SiteId BIGINT = NULL,
    @RequestTypeId BIGINT = NULL,
    @ModeId BIGINT = NULL,
    @CreatedBy BIGINT = NULL,
    @NewWorkOrderId BIGINT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    -- Default priority to Normal (3) if not specified
    IF @PriorityId IS NULL SET @PriorityId = 3;

    -- If no technician assigned, ticket starts as Unassigned (301); otherwise In Progress (1)
    DECLARE @StatusId BIGINT = CASE WHEN @TechnicianId IS NULL THEN 301 ELSE 1 END;
    DECLARE @SLAId BIGINT;

    -- Get SLA for the category (fixed NULL handling)
    SELECT TOP 1 @SLAId = SLAID
    FROM dbo.SLADefinition
    WHERE CatalogID = @CategoryId
      AND (@SubCategoryId IS NULL OR SUBCATEGORYID = @SubCategoryId)
      AND ISNULL(ISACTIVE, 1) = 1
      AND ISNULL(ISDELETED, 0) = 0
    ORDER BY SUBCATEGORYID DESC;

    -- Calculate due date from SLA using business hours
    DECLARE @DueDate DATETIME = NULL;
    DECLARE @SLADays INT = 0;
    DECLARE @SLAHours INT = 0;
    DECLARE @Now DATETIME = GETDATE();

    IF @SLAId IS NOT NULL
    BEGIN
        SELECT @SLADays = ISNULL(DUEBYDAYS, 0),
               @SLAHours = ISNULL(DUEBYHOURS, 0)
        FROM dbo.SLADefinition
        WHERE SLAID = @SLAId;

        IF (@SLADays > 0 OR @SLAHours > 0)
        BEGIN
            DECLARE @WH_Start TIME = '09:00:00';
            DECLARE @WH_End TIME = '18:00:00';

            SELECT TOP 1
                @WH_Start = ISNULL(StartTime, '09:00:00'),
                @WH_End   = ISNULL(EndTime, '18:00:00')
            FROM dbo.WorkingHours;

            DECLARE @WorkMinsPerDay INT = DATEDIFF(MINUTE, @WH_Start, @WH_End);
            IF @WorkMinsPerDay <= 0 SET @WorkMinsPerDay = 540;

            DECLARE @TotalSLAMinutes INT = (@SLADays * @WorkMinsPerDay) + (@SLAHours * 60);

            IF @TotalSLAMinutes > 0
            BEGIN
                EXEC dbo.usp_CalculateDueDate
                    @StartDate = @Now,
                    @SLAMinutes = @TotalSLAMinutes,
                    @DueDate = @DueDate OUTPUT;
            END
        END
    END

    INSERT INTO dbo.WorkOrder (
        TITLE, DESCRIPTION, REQUESTERID, STATUSID, PRIORITYID,
        CATEGORYID, SUBCATEGORYID, TECHNICIANID, SITEID,
        REQUESTTYPEID, MODEID, SLAID, DUEBYTIME, CREATEDTIME, CREATEDBYID
    )
    VALUES (
        @Title, @Description, @RequesterId, @StatusId, @PriorityId,
        @CategoryId, @SubCategoryId, @TechnicianId, @SiteId,
        @RequestTypeId, @ModeId, @SLAId, @DueDate, GETDATE(), @CreatedBy
    );

    SET @NewWorkOrderId = SCOPE_IDENTITY();

    IF @TechnicianId IS NOT NULL
    BEGIN
        IF EXISTS (SELECT 1 FROM dbo.CategoryAssignmentTracker WHERE CategoryId = @CategoryId)
        BEGIN
            UPDATE dbo.CategoryAssignmentTracker
            SET LastAssignedTechnicianId = @TechnicianId,
                LastAssignedDate = GETDATE()
            WHERE CategoryId = @CategoryId;
        END
        ELSE
        BEGIN
            INSERT INTO dbo.CategoryAssignmentTracker (CategoryId, LastAssignedTechnicianId, LastAssignedDate)
            VALUES (@CategoryId, @TechnicianId, GETDATE());
        END
    END
END

GO

-- Stored Procedure: usp_WorkOrder_GetById
GO
-- =============================================
-- Stored Procedure: usp_WorkOrder_GetById
-- Description: Gets detailed work order information by ID
-- =============================================
CREATE   PROCEDURE [dbo].[usp_WorkOrder_GetById]
    @WorkOrderId BIGINT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        w.WORKORDERID AS WorkOrderId,
        w.TITLE AS Title,
        w.DESCRIPTION AS Description,
        w.RESOLUTION AS Resolution,
        w.OnHoldReason AS OnHoldReason,

        -- Requester Info
        w.REQUESTERID AS RequesterId,
        Cont.Emp_name AS RequesterName,
        Cont.email AS RequesterEmail,
        cnt.mobile_number AS RequesterPhone,
        cont.department AS RequesterDepartment,
        Cont.company_name AS RequesterLocation,

        -- Status & Priority
        w.STATUSID AS StatusId,
        s.STATUSNAME AS StatusName,
        w.PRIORITYID AS PriorityId,
        p.PRIORITYNAME AS PriorityName,

        -- Category Info
        w.CATEGORYID AS CategoryId,
        cat.CATEGORYNAME AS CategoryName,
        w.SUBCATEGORYID AS SubCategoryId,
        subcat.NAME AS SubCategoryName,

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
        SLA.SLANAME AS SLAName,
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
        Item.NAME AS ItemName,
        w.ServiceCategoryID AS ServiceCategoryId,
        scat.ServiceCategory_name AS ServiceCategoryName

    FROM dbo.WorkOrder w
    INNER JOIN dbo.Requester AS r ON w.REQUESTERID = r.RequesterId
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
    WHERE w.WORKORDERID = @WorkOrderId;
END

GO

-- Stored Procedure: usp_WorkOrder_GetNextConsultantByCategory
GO
-- =============================================
-- Stored Procedure: usp_WorkOrder_GetNextConsultantByCategory
-- Description: Gets the next consultant for round-robin assignment by category
-- =============================================
CREATE   PROCEDURE [dbo].[usp_WorkOrder_GetNextConsultantByCategory]
    @CategoryId BIGINT
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @LastAssignedTechnicianId BIGINT;
    DECLARE @NextTechnicianId BIGINT;

    -- Get last assigned technician for this category
    SELECT @LastAssignedTechnicianId = LastAssignedTechnicianId
    FROM dbo.CategoryAssignmentTracker
    WHERE CategoryId = @CategoryId;

    -- Get next technician in rotation
    IF @LastAssignedTechnicianId IS NULL
    BEGIN
        -- First assignment - get technician with lowest order
        SELECT TOP 1 @NextTechnicianId = TechnicianId
        FROM dbo.CategoryConsultantMapping
        WHERE CategoryId = @CategoryId
          AND IsActive = 1
        ORDER BY AssignmentOrder ASC;
    END
    ELSE
    BEGIN
        -- Get the order of last assigned technician
        DECLARE @LastOrder INT;
        SELECT @LastOrder = AssignmentOrder
        FROM dbo.CategoryConsultantMapping
        WHERE CategoryId = @CategoryId
          AND TechnicianId = @LastAssignedTechnicianId
          AND IsActive = 1;

        -- Get next technician (after last assigned)
        SELECT TOP 1 @NextTechnicianId = TechnicianId
        FROM dbo.CategoryConsultantMapping
        WHERE CategoryId = @CategoryId
          AND IsActive = 1
          AND AssignmentOrder > ISNULL(@LastOrder, 0)
        ORDER BY AssignmentOrder ASC;

        -- If no next technician found, wrap around to first
        IF @NextTechnicianId IS NULL
        BEGIN
            SELECT TOP 1 @NextTechnicianId = TechnicianId
            FROM dbo.CategoryConsultantMapping
            WHERE CategoryId = @CategoryId
              AND IsActive = 1
            ORDER BY AssignmentOrder ASC;
        END
    END

    -- If still no technician found from mapping, get any active technician
    IF @NextTechnicianId IS NULL
    BEGIN
        SELECT TOP 1 @NextTechnicianId = TECHNICIANID
        FROM dbo.Technicians
        WHERE ISDELETED = 0 OR ISDELETED IS NULL
        ORDER BY TECHNICIANID;
    END

    SELECT @NextTechnicianId AS NextTechnicianId;
END

GO

-- Stored Procedure: usp_WorkOrder_GetOnHoldHistory
GO
-- =============================================
-- Stored Procedure: usp_WorkOrder_GetOnHoldHistory
-- Description: Gets on-hold history for a work order
-- =============================================
CREATE   PROCEDURE [dbo].[usp_WorkOrder_GetOnHoldHistory]
    @WorkOrderId BIGINT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        h.Id,
        h.WorkOrderId,
        h.HoldStartTime,
        h.HoldEndTime,
        h.HoldDurationMinutes,
        h.Reason,
        h.HeldByUserId,
        COALESCE(heldBy.FullName, heldBy.Username) AS HeldByUserName,
        h.ResumedByUserId,
        COALESCE(resumedBy.FullName, resumedBy.Username) AS ResumedByUserName
    FROM dbo.WorkOrder_OnHoldHistory h
    LEFT JOIN dbo.Users heldBy ON h.HeldByUserId = heldBy.UserId
    LEFT JOIN dbo.Users resumedBy ON h.ResumedByUserId = resumedBy.UserId
    WHERE h.WorkOrderId = @WorkOrderId
    ORDER BY h.HoldStartTime DESC;
END

GO

-- Stored Procedure: usp_WorkOrder_GetReopenHistory
GO
-- =============================================
-- Stored Procedure: usp_WorkOrder_GetReopenHistory
-- Description: Gets reopen history for a work order
-- =============================================
CREATE   PROCEDURE [dbo].[usp_WorkOrder_GetReopenHistory]
    @WorkOrderId BIGINT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        h.Id,
        h.WorkOrderId,
        h.ReopenedDateTime,
        h.ReopenedByUserId,
        COALESCE(u.FullName, u.Username) AS ReopenedByUserName,
        h.PreviousStatusId,
        ps.STATUSNAME AS PreviousStatusName,
        h.NewStatusId,
        ns.STATUSNAME AS NewStatusName,
        h.Reason
    FROM dbo.WorkOrder_ReopenHistory h
    LEFT JOIN dbo.Users u ON h.ReopenedByUserId = u.UserId
    LEFT JOIN dbo.StatusDefinition ps ON h.PreviousStatusId = ps.STATUSID
    LEFT JOIN dbo.StatusDefinition ns ON h.NewStatusId = ns.STATUSID
    WHERE h.WorkOrderId = @WorkOrderId
    ORDER BY h.ReopenedDateTime DESC;
END

GO

-- Stored Procedure: usp_WorkOrder_GetRequesterEmail
GO
-- =============================================
-- Stored Procedure: usp_WorkOrder_GetRequesterEmail
-- Description: Gets requester email for a work order
-- =============================================
CREATE   PROCEDURE [dbo].[usp_WorkOrder_GetRequesterEmail]
    @WorkOrderId BIGINT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT r.Email_Address
    FROM dbo.WorkOrder w
    INNER JOIN dbo.Requester r ON w.REQUESTERID = r.RequesterId
    WHERE w.WORKORDERID = @WorkOrderId;
END

GO

-- Stored Procedure: usp_WorkOrder_GetUpdateHistory
GO
-- =============================================
-- Stored Procedure: usp_WorkOrder_GetUpdateHistory
-- Description: Gets update history for a work order
-- =============================================
CREATE   PROCEDURE [dbo].[usp_WorkOrder_GetUpdateHistory]
    @WorkOrderId BIGINT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        h.SLNO AS Id,
        h.WOID AS WorkOrderId,
        h.Field_name AS FieldName,
        h.Old_value AS OldValue,
        h.New_nValue AS NewValue,
        h.Updated_by AS ChangedByUserId,
        COALESCE(u.FullName, u.Username, h.Updated_by) AS ChangedByUserName,
        h.Updated_on AS ChangedDateTime
    FROM dbo.WO_update_history h
    LEFT JOIN dbo.Users u ON TRY_CAST(h.Updated_by AS INT) = u.UserId
    WHERE h.WOID = @WorkOrderId
    ORDER BY h.Updated_on DESC;
END

GO

-- Stored Procedure: usp_WorkOrder_List
GO
-- =============================================
-- Stored Procedure: usp_WorkOrder_List
-- Description: Gets paginated list of work orders with filters
-- =============================================
CREATE   PROCEDURE [dbo].[usp_WorkOrder_List]
    @Page INT = 1,
    @PageSize INT = 20,
    @StatusId BIGINT = NULL,
    @StatusIds NVARCHAR(200) = NULL,
    @PriorityId BIGINT = NULL,
    @CategoryId BIGINT = NULL,
    @SubCategoryId BIGINT = NULL,
    @TechnicianId BIGINT = NULL,
    @SiteId BIGINT = NULL,
    @CreatedDateFrom DATETIME = NULL,
    @CreatedDateTo DATETIME = NULL,
    @DueDateFrom DATETIME = NULL,
    @DueDateTo DATETIME = NULL,
    @SearchTerm NVARCHAR(200) = NULL,
    @SortBy NVARCHAR(50) = 'CreatedDate',
    @SortDirection NVARCHAR(4) = 'DESC',
    @TicketScope NVARCHAR(20) = 'all',
    @CurrentUserId BIGINT = NULL,
    @UnassignedOnly BIT = 0,
    @PendingOnly BIT = 0,
    @SLABreached BIT = 0,
    @Overdue BIT = 0,
    @TotalCount INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Offset INT = (@Page - 1) * @PageSize;

    SELECT @TotalCount = COUNT(*)
    FROM dbo.WorkOrder w
    INNER JOIN dbo.StatusDefinition s ON w.STATUSID = s.STATUSID
    WHERE (@StatusId IS NULL OR w.STATUSID = @StatusId)
      AND (@StatusIds IS NULL OR w.STATUSID IN (SELECT CAST(value AS BIGINT) FROM STRING_SPLIT(@StatusIds, ',')))
      AND (@PriorityId IS NULL OR w.PRIORITYID = @PriorityId)
      AND (@CategoryId IS NULL OR w.CATEGORYID = @CategoryId)
      AND (@SubCategoryId IS NULL OR w.SUBCATEGORYID = @SubCategoryId)
      AND (@TechnicianId IS NULL OR w.TECHNICIANID = @TechnicianId)
      AND (@SiteId IS NULL OR w.SITEID = @SiteId)
      AND (@CreatedDateFrom IS NULL OR CAST(w.CREATEDTIME AS DATE) >= @CreatedDateFrom)
      AND (@CreatedDateTo IS NULL OR CAST(w.CREATEDTIME AS DATE) <= @CreatedDateTo)
      AND (@DueDateFrom IS NULL OR CAST(w.DUEBYTIME AS DATE) >= @DueDateFrom)
      AND (@DueDateTo IS NULL OR CAST(w.DUEBYTIME AS DATE) <= @DueDateTo)
      AND (@SearchTerm IS NULL OR w.TITLE LIKE '%' + @SearchTerm + '%' OR TRY_CAST(@SearchTerm AS BIGINT) = w.WORKORDERID)
      AND (@UnassignedOnly = 0 OR (w.TECHNICIANID IS NULL AND s.ISPENDING = 1))
      AND (@PendingOnly = 0 OR s.ISPENDING = 1)
      AND (@SLABreached = 0 OR (w.DUEBYTIME IS NOT NULL AND (
            (w.STATUSID IN (3, 4) AND w.COMPLETEDTIME IS NOT NULL AND w.COMPLETEDTIME > w.DUEBYTIME)
            OR (s.ISPENDING = 1 AND w.DUEBYTIME < GETDATE())
          )))
      AND (@Overdue = 0 OR (w.DUEBYTIME IS NOT NULL AND w.DUEBYTIME < GETDATE() AND s.ISPENDING = 1))
      AND (@TicketScope = 'all' OR (@TicketScope = 'assigned' AND w.TECHNICIANID = @CurrentUserId) OR (@TicketScope = 'own' AND w.CREATEDBYID = @CurrentUserId));

    SELECT
        w.WORKORDERID AS WorkOrderId,
        w.TITLE AS Title,
        ISNULL(r.Full_Name, '') AS RequesterName,
        ISNULL(r.Email_Address, '') AS RequesterEmail,
        s.STATUSNAME AS StatusName,
        w.STATUSID AS StatusId,
        ISNULL(p.PRIORITYNAME, '') AS PriorityName,
        ISNULL(w.PRIORITYID, 0) AS PriorityId,
        ISNULL(c.CATEGORYNAME, '') AS CategoryName,
        sc.CATEGORYNAME AS SubCategoryName,
        t.TECHNICIAN_NAME AS TechnicianName,
        site.SITENAME AS SiteName,
        w.CREATEDTIME AS CreatedDate,
        w.DUEBYTIME AS DueDate,
        CASE WHEN w.DUEBYTIME IS NOT NULL AND w.DUEBYTIME < GETDATE() AND s.ISPENDING = 1 THEN 1 ELSE 0 END AS IsOverdue
    FROM dbo.WorkOrder w
    INNER JOIN dbo.StatusDefinition s ON w.STATUSID = s.STATUSID
    LEFT JOIN dbo.Requester r ON w.REQUESTERID = r.RequesterId
    LEFT JOIN dbo.PriorityDefinition p ON w.PRIORITYID = p.PRIORITYID
    LEFT JOIN dbo.CategoryDefinition c ON w.CATEGORYID = c.CATEGORYID
    LEFT JOIN dbo.CategoryDefinition sc ON w.SUBCATEGORYID = sc.CATEGORYID
    LEFT JOIN dbo.Technicians t ON w.TECHNICIANID = t.TECHNICIANID
    LEFT JOIN dbo.SiteDefinition site ON w.SITEID = site.SITEID
    WHERE (@StatusId IS NULL OR w.STATUSID = @StatusId)
      AND (@StatusIds IS NULL OR w.STATUSID IN (SELECT CAST(value AS BIGINT) FROM STRING_SPLIT(@StatusIds, ',')))
      AND (@PriorityId IS NULL OR w.PRIORITYID = @PriorityId)
      AND (@CategoryId IS NULL OR w.CATEGORYID = @CategoryId)
      AND (@SubCategoryId IS NULL OR w.SUBCATEGORYID = @SubCategoryId)
      AND (@TechnicianId IS NULL OR w.TECHNICIANID = @TechnicianId)
      AND (@SiteId IS NULL OR w.SITEID = @SiteId)
      AND (@CreatedDateFrom IS NULL OR CAST(w.CREATEDTIME AS DATE) >= @CreatedDateFrom)
      AND (@CreatedDateTo IS NULL OR CAST(w.CREATEDTIME AS DATE) <= @CreatedDateTo)
      AND (@DueDateFrom IS NULL OR CAST(w.DUEBYTIME AS DATE) >= @DueDateFrom)
      AND (@DueDateTo IS NULL OR CAST(w.DUEBYTIME AS DATE) <= @DueDateTo)
      AND (@SearchTerm IS NULL OR w.TITLE LIKE '%' + @SearchTerm + '%' OR TRY_CAST(@SearchTerm AS BIGINT) = w.WORKORDERID)
      AND (@UnassignedOnly = 0 OR (w.TECHNICIANID IS NULL AND s.ISPENDING = 1))
      AND (@PendingOnly = 0 OR s.ISPENDING = 1)
      AND (@SLABreached = 0 OR (w.DUEBYTIME IS NOT NULL AND (
            (w.STATUSID IN (3, 4) AND w.COMPLETEDTIME IS NOT NULL AND w.COMPLETEDTIME > w.DUEBYTIME)
            OR (s.ISPENDING = 1 AND w.DUEBYTIME < GETDATE())
          )))
      AND (@Overdue = 0 OR (w.DUEBYTIME IS NOT NULL AND w.DUEBYTIME < GETDATE() AND s.ISPENDING = 1))
      AND (@TicketScope = 'all' OR (@TicketScope = 'assigned' AND w.TECHNICIANID = @CurrentUserId) OR (@TicketScope = 'own' AND w.CREATEDBYID = @CurrentUserId))
    ORDER BY
        CASE WHEN @SortBy = 'CreatedDate' AND @SortDirection = 'ASC' THEN w.CREATEDTIME END ASC,
        CASE WHEN @SortBy = 'CreatedDate' AND @SortDirection = 'DESC' THEN w.CREATEDTIME END DESC,
        CASE WHEN @SortBy = 'DueDate' AND @SortDirection = 'ASC' THEN w.DUEBYTIME END ASC,
        CASE WHEN @SortBy = 'DueDate' AND @SortDirection = 'DESC' THEN w.DUEBYTIME END DESC,
        CASE WHEN @SortBy = 'Priority' AND @SortDirection = 'ASC' THEN w.PRIORITYID END ASC,
        CASE WHEN @SortBy = 'Priority' AND @SortDirection = 'DESC' THEN w.PRIORITYID END DESC,
        w.CREATEDTIME DESC
    OFFSET @Offset ROWS FETCH NEXT @PageSize ROWS ONLY;
END

GO

-- Stored Procedure: usp_WorkOrder_Update
GO
-- =============================================
-- Stored Procedure: usp_WorkOrder_Update
-- Description: Updates work order details with history tracking
-- =============================================
CREATE   PROCEDURE [dbo].[usp_WorkOrder_Update]
    @WorkOrderId BIGINT,
    @Title NVARCHAR(500) = NULL,
    @Description NVARCHAR(MAX) = NULL,
    @PriorityId BIGINT = NULL,
    @CategoryId BIGINT = NULL,
    @SubCategoryId BIGINT = NULL,
    @TechnicianId BIGINT = NULL,
    @SiteId BIGINT = NULL,
    @RequestTypeId BIGINT = NULL,
    @ModeId BIGINT = NULL,
    @ModifiedBy BIGINT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @OldTitle NVARCHAR(500), @OldDescription NVARCHAR(MAX),
            @OldPriorityId BIGINT, @OldCategoryId BIGINT, @OldSubCategoryId BIGINT,
            @OldTechnicianId BIGINT, @OldSiteId BIGINT, @OldRequestTypeId BIGINT, @OldModeId BIGINT,
            @OldSLAId BIGINT, @OldDueDate DATETIME;

    SELECT
        @OldTitle = TITLE, @OldDescription = DESCRIPTION,
        @OldPriorityId = PRIORITYID, @OldCategoryId = CATEGORYID,
        @OldSubCategoryId = SUBCATEGORYID, @OldTechnicianId = TECHNICIANID,
        @OldSiteId = SITEID, @OldRequestTypeId = REQUESTTYPEID, @OldModeId = MODEID,
        @OldSLAId = SLAID, @OldDueDate = DUEBYTIME
    FROM dbo.WorkOrder WHERE WORKORDERID = @WorkOrderId;

    -- Title change
    IF @Title IS NOT NULL AND (@OldTitle IS NULL OR @OldTitle <> @Title)
        INSERT INTO dbo.WO_update_history (WOID, Field_name, Old_value, New_nValue, Updated_by, Updated_on)
        VALUES (@WorkOrderId, 'Title', @OldTitle, @Title, @ModifiedBy, GETDATE());

    -- Description change
    IF @Description IS NOT NULL AND (@OldDescription IS NULL OR @OldDescription <> @Description)
        INSERT INTO dbo.WO_update_history (WOID, Field_name, Old_value, New_nValue, Updated_by, Updated_on)
        VALUES (@WorkOrderId, 'Description', @OldDescription, @Description, @ModifiedBy, GETDATE());

    -- Priority change
    IF @PriorityId IS NOT NULL AND (@OldPriorityId IS NULL OR @OldPriorityId <> @PriorityId)
    BEGIN
        DECLARE @OldPriorityName NVARCHAR(100), @NewPriorityName NVARCHAR(100);
        SELECT @OldPriorityName = PRIORITYNAME FROM dbo.PriorityDefinition WHERE PRIORITYID = @OldPriorityId;
        SELECT @NewPriorityName = PRIORITYNAME FROM dbo.PriorityDefinition WHERE PRIORITYID = @PriorityId;
        INSERT INTO dbo.WO_update_history (WOID, Field_name, Old_value, New_nValue, Updated_by, Updated_on)
        VALUES (@WorkOrderId, 'Priority', @OldPriorityName, @NewPriorityName, @ModifiedBy, GETDATE());
    END

    -- Category change
    IF @CategoryId IS NOT NULL AND (@OldCategoryId IS NULL OR @OldCategoryId <> @CategoryId)
    BEGIN
        DECLARE @OldCategoryName NVARCHAR(100), @NewCategoryName NVARCHAR(100);
        SELECT @OldCategoryName = CATEGORYNAME FROM dbo.CategoryDefinition WHERE CATEGORYID = @OldCategoryId;
        SELECT @NewCategoryName = CATEGORYNAME FROM dbo.CategoryDefinition WHERE CATEGORYID = @CategoryId;
        INSERT INTO dbo.WO_update_history (WOID, Field_name, Old_value, New_nValue, Updated_by, Updated_on)
        VALUES (@WorkOrderId, 'Category', @OldCategoryName, @NewCategoryName, @ModifiedBy, GETDATE());
    END

    -- SubCategory change
    IF @SubCategoryId IS NOT NULL AND (@OldSubCategoryId IS NULL OR @OldSubCategoryId <> @SubCategoryId)
    BEGIN
        DECLARE @OldSubCategoryName NVARCHAR(100), @NewSubCategoryName NVARCHAR(100);
        SELECT @OldSubCategoryName = NAME FROM dbo.SubCategoryDefinition WHERE SUBCATEGORYID = @OldSubCategoryId;
        SELECT @NewSubCategoryName = NAME FROM dbo.SubCategoryDefinition WHERE SUBCATEGORYID = @SubCategoryId;
        INSERT INTO dbo.WO_update_history (WOID, Field_name, Old_value, New_nValue, Updated_by, Updated_on)
        VALUES (@WorkOrderId, 'SubCategory', @OldSubCategoryName, @NewSubCategoryName, @ModifiedBy, GETDATE());
    END

    -- Technician change (dbo.Technicians with TECHNICIAN_NAME)
    IF @TechnicianId IS NOT NULL AND (@OldTechnicianId IS NULL OR @OldTechnicianId <> @TechnicianId)
    BEGIN
        DECLARE @OldTechnicianName NVARCHAR(200), @NewTechnicianName NVARCHAR(200);
        SELECT @OldTechnicianName = TECHNICIAN_NAME FROM dbo.Technicians WHERE TECHNICIANID = @OldTechnicianId;
        SELECT @NewTechnicianName = TECHNICIAN_NAME FROM dbo.Technicians WHERE TECHNICIANID = @TechnicianId;
        INSERT INTO dbo.WO_update_history (WOID, Field_name, Old_value, New_nValue, Updated_by, Updated_on)
        VALUES (@WorkOrderId, 'Technician', @OldTechnicianName, @NewTechnicianName, @ModifiedBy, GETDATE());
    END

    -- Site change
    IF @SiteId IS NOT NULL AND (@OldSiteId IS NULL OR @OldSiteId <> @SiteId)
    BEGIN
        DECLARE @OldSiteName NVARCHAR(200), @NewSiteName NVARCHAR(200);
        SELECT @OldSiteName = SITENAME FROM dbo.SiteDefinition WHERE SITEID = @OldSiteId;
        SELECT @NewSiteName = SITENAME FROM dbo.SiteDefinition WHERE SITEID = @SiteId;
        INSERT INTO dbo.WO_update_history (WOID, Field_name, Old_value, New_nValue, Updated_by, Updated_on)
        VALUES (@WorkOrderId, 'Site', @OldSiteName, @NewSiteName, @ModifiedBy, GETDATE());
    END

    -- RequestType change
    IF @RequestTypeId IS NOT NULL AND (@OldRequestTypeId IS NULL OR @OldRequestTypeId <> @RequestTypeId)
    BEGIN
        DECLARE @OldRequestTypeName NVARCHAR(100), @NewRequestTypeName NVARCHAR(100);
        SELECT @OldRequestTypeName = NAME FROM dbo.RequestTypeDefinition WHERE REQUESTTYPEID = @OldRequestTypeId;
        SELECT @NewRequestTypeName = NAME FROM dbo.RequestTypeDefinition WHERE REQUESTTYPEID = @RequestTypeId;
        INSERT INTO dbo.WO_update_history (WOID, Field_name, Old_value, New_nValue, Updated_by, Updated_on)
        VALUES (@WorkOrderId, 'RequestType', @OldRequestTypeName, @NewRequestTypeName, @ModifiedBy, GETDATE());
    END

    -- Mode change
    IF @ModeId IS NOT NULL AND (@OldModeId IS NULL OR @OldModeId <> @ModeId)
    BEGIN
        DECLARE @OldModeName NVARCHAR(100), @NewModeName NVARCHAR(100);
        SELECT @OldModeName = MODENAME FROM dbo.ModeDefinition WHERE MODEID = @OldModeId;
        SELECT @NewModeName = MODENAME FROM dbo.ModeDefinition WHERE MODEID = @ModeId;
        INSERT INTO dbo.WO_update_history (WOID, Field_name, Old_value, New_nValue, Updated_by, Updated_on)
        VALUES (@WorkOrderId, 'Mode', @OldModeName, @NewModeName, @ModifiedBy, GETDATE());
    END

    -- SLA Recalculation on Category Change
    DECLARE @NewSLAId BIGINT = NULL;
    DECLARE @NewDueDate DATETIME = NULL;
    DECLARE @EffectiveCategoryId BIGINT = COALESCE(@CategoryId, @OldCategoryId);

    IF @CategoryId IS NOT NULL AND (@OldCategoryId IS NULL OR @OldCategoryId <> @CategoryId)
    BEGIN
        SELECT TOP 1 @NewSLAId = SLAID
        FROM dbo.SLADefinition
        WHERE CatalogID = @EffectiveCategoryId
          AND ISNULL(ISACTIVE, 1) = 1
          AND ISNULL(ISDELETED, 0) = 0
        ORDER BY SUBCATEGORYID DESC;

        IF @NewSLAId IS NOT NULL
        BEGIN
            DECLARE @SLADays INT = 0, @SLAHours INT = 0;
            SELECT @SLADays = ISNULL(DUEBYDAYS, 0),
                   @SLAHours = ISNULL(DUEBYHOURS, 0)
            FROM dbo.SLADefinition WHERE SLAID = @NewSLAId;

            IF (@SLADays > 0 OR @SLAHours > 0)
            BEGIN
                DECLARE @WH_Start TIME = '09:00:00', @WH_End TIME = '18:00:00';
                SELECT TOP 1 @WH_Start = ISNULL(StartTime, '09:00:00'), @WH_End = ISNULL(EndTime, '18:00:00') FROM dbo.WorkingHours;
                DECLARE @WorkMinsPerDay INT = DATEDIFF(MINUTE, @WH_Start, @WH_End);
                IF @WorkMinsPerDay <= 0 SET @WorkMinsPerDay = 540;
                DECLARE @TotalSLAMinutes INT = (@SLADays * @WorkMinsPerDay) + (@SLAHours * 60);
                IF @TotalSLAMinutes > 0
                BEGIN
                    DECLARE @Now DATETIME = GETDATE();
                    EXEC dbo.usp_CalculateDueDate @StartDate = @Now, @SLAMinutes = @TotalSLAMinutes, @DueDate = @NewDueDate OUTPUT;
                END
            END
        END

        -- Log SLA change
        DECLARE @OldSLAName NVARCHAR(200), @NewSLAName NVARCHAR(200);
        SELECT @OldSLAName = SLANAME FROM dbo.SLADefinition WHERE SLAID = @OldSLAId;
        SELECT @NewSLAName = SLANAME FROM dbo.SLADefinition WHERE SLAID = @NewSLAId;
        IF @OldSLAId <> @NewSLAId OR @OldSLAId IS NULL OR @NewSLAId IS NULL
            INSERT INTO dbo.WO_update_history (WOID, Field_name, Old_value, New_nValue, Updated_by, Updated_on)
            VALUES (@WorkOrderId, 'SLA', ISNULL(@OldSLAName, '(none)'), ISNULL(@NewSLAName, '(none)'), @ModifiedBy, GETDATE());

        -- Log Due Date change
        IF @NewDueDate IS NOT NULL
            INSERT INTO dbo.WO_update_history (WOID, Field_name, Old_value, New_nValue, Updated_by, Updated_on)
            VALUES (@WorkOrderId, 'Due Date',
                    ISNULL(CONVERT(NVARCHAR, @OldDueDate, 120), '(none)'),
                    CONVERT(NVARCHAR, @NewDueDate, 120),
                    @ModifiedBy, GETDATE());
    END

    -- Update the work order
    UPDATE dbo.WorkOrder
    SET
        TITLE = COALESCE(@Title, TITLE),
        DESCRIPTION = COALESCE(@Description, DESCRIPTION),
        PRIORITYID = COALESCE(@PriorityId, PRIORITYID),
        CATEGORYID = COALESCE(@CategoryId, CATEGORYID),
        SUBCATEGORYID = COALESCE(@SubCategoryId, SUBCATEGORYID),
        TECHNICIANID = COALESCE(@TechnicianId, TECHNICIANID),
        SITEID = COALESCE(@SiteId, SITEID),
        REQUESTTYPEID = COALESCE(@RequestTypeId, REQUESTTYPEID),
        MODEID = COALESCE(@ModeId, MODEID),
        SLAID = COALESCE(@NewSLAId, SLAID),
        DUEBYTIME = COALESCE(@NewDueDate, DUEBYTIME),
        MODIFIEDBY = @ModifiedBy,
        MODIFIEDTIME = GETDATE()
    WHERE WORKORDERID = @WorkOrderId;

    SELECT @@ROWCOUNT AS RowsAffected;
END

GO

-- Stored Procedure: usp_WorkOrder_UpdateStatus
GO
-- =============================================
-- Stored Procedure: usp_WorkOrder_UpdateStatus
-- Description: Updates work order status with validation, history tracking,
--              and due date extension when resuming from On Hold
-- =============================================
CREATE   PROCEDURE [dbo].[usp_WorkOrder_UpdateStatus]
    @WorkOrderId BIGINT,
    @StatusId BIGINT,
    @Resolution NVARCHAR(MAX) = NULL,
    @OnHoldReason NVARCHAR(MAX) = NULL,
    @CancelledReason NVARCHAR(MAX) = NULL,
    @ReopenReason NVARCHAR(MAX) = NULL,
    @ModifiedBy BIGINT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @PreviousStatusId BIGINT;
    DECLARE @NewStatusId BIGINT;
    DECLARE @InProgressStatusId BIGINT;
    DECLARE @OnHoldStatusId BIGINT;
    DECLARE @ClosedStatusId BIGINT;
    DECLARE @ResolvedStatusId BIGINT;
    DECLARE @CancelledStatusId BIGINT;

    -- Look up actual status IDs from StatusDefinition table
    SELECT @NewStatusId = STATUSID FROM dbo.StatusDefinition WHERE STATUSNAME LIKE '%Open%' OR STATUSNAME LIKE '%New%';
    SELECT @InProgressStatusId = STATUSID FROM dbo.StatusDefinition WHERE STATUSNAME LIKE '%Progress%';
    SELECT @OnHoldStatusId = STATUSID FROM dbo.StatusDefinition WHERE STATUSNAME LIKE '%Hold%';
    SELECT @ClosedStatusId = STATUSID FROM dbo.StatusDefinition WHERE STATUSNAME LIKE '%Closed%';
    SELECT @ResolvedStatusId = STATUSID FROM dbo.StatusDefinition WHERE STATUSNAME LIKE '%Resolved%';
    SELECT @CancelledStatusId = STATUSID FROM dbo.StatusDefinition WHERE STATUSNAME LIKE '%Cancel%';

    -- Get current status
    SELECT @PreviousStatusId = STATUSID
    FROM dbo.WorkOrder
    WHERE WORKORDERID = @WorkOrderId;

    -- =============================================
    -- Handle On-Hold History
    -- =============================================

    -- If moving TO On-Hold status, create a new on-hold history record
    IF @StatusId = @OnHoldStatusId AND @PreviousStatusId <> @OnHoldStatusId
    BEGIN
        INSERT INTO dbo.WorkOrder_OnHoldHistory
            (WorkOrderId, HoldStartTime, Reason, HeldByUserId, CreatedDate)
        VALUES
            (@WorkOrderId, GETDATE(), @OnHoldReason, @ModifiedBy, GETDATE());
    END

    -- If moving FROM On-Hold status to another status, close the on-hold record
    -- and extend the due date by business hours lost during hold
    IF @PreviousStatusId = @OnHoldStatusId AND @StatusId <> @OnHoldStatusId
    BEGIN
        -- Get the hold start time before closing the record
        DECLARE @HoldStartTime DATETIME;
        DECLARE @HoldEndNow DATETIME = GETDATE();

        SELECT TOP 1 @HoldStartTime = HoldStartTime
        FROM dbo.WorkOrder_OnHoldHistory
        WHERE WorkOrderId = @WorkOrderId
          AND HoldEndTime IS NULL;

        -- Close the hold record
        UPDATE dbo.WorkOrder_OnHoldHistory
        SET
            HoldEndTime = @HoldEndNow,
            HoldDurationMinutes = DATEDIFF(MINUTE, HoldStartTime, @HoldEndNow),
            ResumedByUserId = @ModifiedBy
        WHERE
            WorkOrderId = @WorkOrderId
            AND HoldEndTime IS NULL;

        -- Extend the due date by business hours lost during hold
        DECLARE @CurrentDueDate DATETIME;
        SELECT @CurrentDueDate = DUEBYTIME
        FROM dbo.WorkOrder
        WHERE WORKORDERID = @WorkOrderId;

        IF @CurrentDueDate IS NOT NULL AND @HoldStartTime IS NOT NULL
        BEGIN
            -- Count business minutes during the hold period
            DECLARE @HoldBusinessMinutes INT = 0;
            EXEC dbo.usp_CalculateBusinessHours
                @FromDate = @HoldStartTime,
                @ToDate = @HoldEndNow,
                @BusinessMinutes = @HoldBusinessMinutes OUTPUT;

            IF @HoldBusinessMinutes > 0
            BEGIN
                -- Calculate new due date by adding hold business minutes
                DECLARE @NewDueDate DATETIME;
                EXEC dbo.usp_CalculateDueDate
                    @StartDate = @CurrentDueDate,
                    @SLAMinutes = @HoldBusinessMinutes,
                    @DueDate = @NewDueDate OUTPUT;

                -- Record DueDate change in update history
                INSERT INTO dbo.WO_update_history
                    (WOID, Field_name, Old_value, New_nValue, Updated_by, Updated_on)
                VALUES
                    (@WorkOrderId, 'DueDate',
                     CONVERT(NVARCHAR(50), @CurrentDueDate, 120),
                     CONVERT(NVARCHAR(50), @NewDueDate, 120),
                     @ModifiedBy, GETDATE());

                -- Update the work order's due date
                UPDATE dbo.WorkOrder
                SET DUEBYTIME = @NewDueDate
                WHERE WORKORDERID = @WorkOrderId;
            END
        END
    END

    -- =============================================
    -- Handle Reopen History
    -- =============================================

    -- If moving FROM Resolved to New/Open or In Progress, record reopen
    IF @PreviousStatusId = @ResolvedStatusId AND @StatusId IN (@NewStatusId, @InProgressStatusId)
    BEGIN
        INSERT INTO dbo.WorkOrder_ReopenHistory
            (WorkOrderId, ReopenedDateTime, ReopenedByUserId, PreviousStatusId, NewStatusId, Reason, CreatedDate)
        VALUES
            (@WorkOrderId, GETDATE(), @ModifiedBy, @PreviousStatusId, @StatusId, @ReopenReason, GETDATE());
    END

    -- =============================================
    -- Record Status Change in Update History
    -- =============================================
    IF @PreviousStatusId <> @StatusId
    BEGIN
        DECLARE @OldStatusName NVARCHAR(100);
        DECLARE @NewStatusName NVARCHAR(100);

        SELECT @OldStatusName = STATUSNAME FROM dbo.StatusDefinition WHERE STATUSID = @PreviousStatusId;
        SELECT @NewStatusName = STATUSNAME FROM dbo.StatusDefinition WHERE STATUSID = @StatusId;

        INSERT INTO dbo.WO_update_history
            (WOID, Field_name, Old_value, New_nValue, Updated_by, Updated_on)
        VALUES
            (@WorkOrderId, 'Status', @OldStatusName, @NewStatusName, @ModifiedBy, GETDATE());
    END

    -- =============================================
    -- Update the work order
    -- =============================================
    UPDATE dbo.WorkOrder
    SET
        STATUSID = @StatusId,
        Resolution = CASE
            WHEN @Resolution IS NOT NULL THEN @Resolution
            ELSE Resolution
        END,
        On_Hold_Reason = CASE
            WHEN @StatusId = @OnHoldStatusId THEN COALESCE(@OnHoldReason, On_Hold_Reason)
            ELSE On_Hold_Reason
        END,
        CancelledReason = CASE
            WHEN @StatusId = @CancelledStatusId THEN COALESCE(@CancelledReason, CancelledReason)
            ELSE CancelledReason
        END,
        RESOLVEDTIME = CASE
            WHEN @StatusId = @ResolvedStatusId AND @PreviousStatusId <> @ResolvedStatusId THEN GETDATE()
            ELSE RESOLVEDTIME
        END,
        COMPLETEDTIME = CASE
            WHEN @StatusId = @ClosedStatusId AND @PreviousStatusId <> @ClosedStatusId THEN GETDATE()
            ELSE COMPLETEDTIME
        END,
        Modify_by = @ModifiedBy,
        MODIFIEDTIME = GETDATE()
    WHERE WORKORDERID = @WorkOrderId;

    SELECT @@ROWCOUNT AS RowsAffected;
END

GO

-- Stored Procedure: usp_WorkOrder_AssignConsultant
GO
-- =============================================
-- Stored Procedure: usp_WorkOrder_AssignConsultant
-- Description: Assigns a consultant (technician) to a work order
-- =============================================
CREATE   PROCEDURE [dbo].[usp_WorkOrder_AssignConsultant]
    @WorkOrderId BIGINT,
    @TechnicianId BIGINT,
    @ModifiedBy BIGINT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @OldTechnicianId BIGINT;
    DECLARE @CategoryId BIGINT;

    SELECT @OldTechnicianId = TECHNICIANID, @CategoryId = CATEGORYID
    FROM dbo.WorkOrder
    WHERE WORKORDERID = @WorkOrderId;

    -- Log the assignment change
    IF @OldTechnicianId IS NULL OR @OldTechnicianId <> @TechnicianId
    BEGIN
        DECLARE @OldName NVARCHAR(200), @NewName NVARCHAR(200);
        SELECT @OldName = TECHNICIAN_NAME FROM dbo.Technicians WHERE TECHNICIANID = @OldTechnicianId;
        SELECT @NewName = TECHNICIAN_NAME FROM dbo.Technicians WHERE TECHNICIANID = @TechnicianId;
        DECLARE @ModifiedByName NVARCHAR(200);
        IF @ModifiedBy IS NOT NULL
            SELECT @ModifiedByName = FullName FROM dbo.Users WHERE UserID = @ModifiedBy;
        INSERT INTO dbo.WO_update_history (WOID, Field_name, Old_value, New_nValue, Updated_by, Updated_on)
        VALUES (@WorkOrderId, 'Technician', ISNULL(@OldName, '(Unassigned)'), @NewName, ISNULL(@ModifiedByName, 'System'), GETDATE());
    END

    -- Update the work order
    UPDATE dbo.WorkOrder
    SET TECHNICIANID = @TechnicianId,
        MODIFIEDTIME = GETDATE()
    WHERE WORKORDERID = @WorkOrderId;

    -- Update category assignment tracker
    IF @CategoryId IS NOT NULL
    BEGIN
        IF EXISTS (SELECT 1 FROM dbo.CategoryAssignmentTracker WHERE CategoryId = @CategoryId)
        BEGIN
            UPDATE dbo.CategoryAssignmentTracker
            SET LastAssignedTechnicianId = @TechnicianId,
                LastAssignedDate = GETDATE()
            WHERE CategoryId = @CategoryId;
        END
        ELSE
        BEGIN
            INSERT INTO dbo.CategoryAssignmentTracker (CategoryId, LastAssignedTechnicianId, LastAssignedDate)
            VALUES (@CategoryId, @TechnicianId, GETDATE());
        END
    END

    SELECT @@ROWCOUNT AS RowsAffected;
END

GO

-- Stored Procedure: usp_ContractTracking_List
GO
-- =============================================
-- Stored Procedure: usp_ContractTracking_List
-- Description: Gets contract tracking list with performance metrics
-- =============================================
CREATE   PROCEDURE [dbo].[usp_ContractTracking_List]
    @TechnicianId BIGINT = NULL,
    @ContractStatus NVARCHAR(50) = NULL,
    @SearchTerm NVARCHAR(200) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        w.WORKORDERID AS WorkOrderId,
        w.TITLE AS Title,
        ISNULL(r.Full_Name, '') AS RequesterName,
        w.CREATEDTIME AS CreatedDate,
        w.DUEBYTIME AS DueDate,
        s.STATUSNAME AS TicketStatus,
        ISNULL(p.PRIORITYNAME, '') AS Priority,
        ISNULL(c.CATEGORYNAME, '') AS Category,
        ISNULL(t.TECHNICIAN_NAME, '') AS TechnicianName,
        w.TECHNICIANID AS TechnicianId,
        (SELECT MIN(Created_On) FROM dbo.WO_Conversation WHERE WOID = w.WORKORDERID) AS FirstActionDate,
        CASE
            WHEN (SELECT MIN(Created_On) FROM dbo.WO_Conversation WHERE WOID = w.WORKORDERID) IS NOT NULL
            THEN CAST(DATEDIFF(HOUR, w.CREATEDTIME, (SELECT MIN(Created_On) FROM dbo.WO_Conversation WHERE WOID = w.WORKORDERID)) AS FLOAT) / 24.0
            ELSE NULL
        END AS ResponseTimeDays,
        (SELECT MAX(Created_On) FROM dbo.WO_Conversation WHERE WOID = w.WORKORDERID) AS LastActionDate,
        w.COMPLETEDTIME AS DateClosed,
        CASE
            WHEN w.COMPLETEDTIME IS NOT NULL
            THEN CAST(DATEDIFF(HOUR, w.CREATEDTIME, w.COMPLETEDTIME) AS FLOAT) / 24.0
            ELSE NULL
        END AS ResolutionTimeDays,
        w.RESOLUTION AS InternalNotes,
        CAST(NULL AS NVARCHAR(MAX)) AS ReviewComments,
        CASE WHEN w.DUEBYTIME IS NOT NULL AND w.DUEBYTIME < GETDATE() AND s.ISPENDING = 1 THEN 1 ELSE 0 END AS IsOverdue
    FROM dbo.WorkOrder w
    INNER JOIN dbo.StatusDefinition s ON w.STATUSID = s.STATUSID
    LEFT JOIN dbo.Requester r ON w.REQUESTERID = r.RequesterId
    LEFT JOIN dbo.PriorityDefinition p ON w.PRIORITYID = p.PRIORITYID
    LEFT JOIN dbo.CategoryDefinition c ON w.CATEGORYID = c.CATEGORYID
    LEFT JOIN dbo.Technicians t ON w.TECHNICIANID = t.TECHNICIANID
    WHERE (@TechnicianId IS NULL OR w.TECHNICIANID = @TechnicianId)
      AND (@ContractStatus IS NULL OR s.STATUSNAME = @ContractStatus)
      AND (@SearchTerm IS NULL OR w.TITLE LIKE '%' + @SearchTerm + '%' OR TRY_CAST(@SearchTerm AS BIGINT) = w.WORKORDERID)
    ORDER BY w.CREATEDTIME DESC;
END

GO

-- Stored Procedure: usp_User_ValidateLogin
GO
-- =============================================
-- Stored Procedure: usp_User_ValidateLogin
-- Description: Validates if username exists and is active (password check done in C#)
-- =============================================
CREATE   PROCEDURE [dbo].[usp_User_ValidateLogin]
    @Username NVARCHAR(200),
    @PasswordHash NVARCHAR(500)
AS
BEGIN
    SET NOCOUNT ON;

    SELECT CASE WHEN COUNT(*) > 0 THEN 1 ELSE 0 END AS IsValid
    FROM dbo.Users
    WHERE Username = @Username
      AND IsActive = 1;
END

GO

-- Stored Procedure: usp_Dashboard_Summary
GO
-- =============================================
-- Stored Procedure: usp_Dashboard_Summary
-- Description: Returns dashboard metrics in 6 result sets
-- =============================================
CREATE   PROCEDURE [dbo].[usp_Dashboard_Summary]
    @TechnicianId BIGINT = NULL,
    @TicketScope NVARCHAR(20) = 'all',
    @CurrentUserId BIGINT = NULL,
    @Year INT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF @Year IS NULL
        SET @Year = YEAR(GETDATE());

    -- Result Set 1: Status summary counts (YTD)
    SELECT
        COUNT(*) AS TotalTickets,
        SUM(CASE WHEN s.ISPENDING = 1 THEN 1 ELSE 0 END) AS OpenTickets,
        SUM(CASE WHEN w.STATUSID = 1 THEN 1 ELSE 0 END) AS InProgressTickets,
        SUM(CASE WHEN w.STATUSID = 2 THEN 1 ELSE 0 END) AS OnHoldTickets,
        SUM(CASE WHEN w.STATUSID = 4 THEN 1 ELSE 0 END) AS ResolvedTickets,
        SUM(CASE WHEN w.STATUSID = 3 THEN 1 ELSE 0 END) AS ClosedTickets,
        SUM(CASE WHEN w.STATUSID = 602 THEN 1 ELSE 0 END) AS CancelledTickets,
        SUM(CASE WHEN w.TECHNICIANID IS NULL AND s.ISPENDING = 1 THEN 1 ELSE 0 END) AS UnassignedTickets,
        SUM(CASE WHEN w.DUEBYTIME IS NOT NULL AND w.DUEBYTIME < GETDATE() AND s.ISPENDING = 1 THEN 1 ELSE 0 END) AS OverdueTickets,
        SUM(CASE WHEN w.DUEBYTIME IS NOT NULL AND w.DUEBYTIME >= GETDATE() AND s.ISPENDING = 1 THEN 1 ELSE 0 END) AS WithinSLATickets,
        SUM(CASE WHEN w.STATUSID IN (3, 4) AND w.DUEBYTIME IS NOT NULL AND w.COMPLETEDTIME IS NOT NULL AND w.COMPLETEDTIME <= w.DUEBYTIME THEN 1 ELSE 0 END) AS CompliantClosedTickets,
        SUM(CASE WHEN w.STATUSID IN (3, 4) AND w.DUEBYTIME IS NOT NULL AND w.COMPLETEDTIME IS NOT NULL AND w.COMPLETEDTIME > w.DUEBYTIME THEN 1 ELSE 0 END) AS BreachedClosedTickets,
        SUM(CASE WHEN CAST(w.CREATEDTIME AS DATE) = CAST(GETDATE() AS DATE) THEN 1 ELSE 0 END) AS CreatedToday,
        SUM(CASE WHEN w.STATUSID = 3 AND CAST(w.COMPLETEDTIME AS DATE) = CAST(GETDATE() AS DATE) THEN 1 ELSE 0 END) AS ClosedToday,
        ISNULL(AVG(CASE WHEN w.STATUSID IN (3, 4) AND w.COMPLETEDTIME IS NOT NULL THEN DATEDIFF(HOUR, w.CREATEDTIME, w.COMPLETEDTIME) ELSE NULL END), 0) AS AvgResolutionHours
    FROM dbo.WorkOrder w
    INNER JOIN dbo.StatusDefinition s ON w.STATUSID = s.STATUSID
    WHERE YEAR(w.CREATEDTIME) = @Year
      AND (@TechnicianId IS NULL OR w.TECHNICIANID = @TechnicianId)
      AND (@TicketScope = 'all' OR (@TicketScope = 'assigned' AND w.TECHNICIANID = @CurrentUserId) OR (@TicketScope = 'own' AND w.CREATEDBYID = @CurrentUserId));

    -- Result Set 2: Tickets by Priority (pending only)
    SELECT
        p.PRIORITYNAME AS PriorityName,
        p.PRIORITYID AS PriorityId,
        COUNT(*) AS TicketCount
    FROM dbo.WorkOrder w
    INNER JOIN dbo.PriorityDefinition p ON w.PRIORITYID = p.PRIORITYID
    INNER JOIN dbo.StatusDefinition s ON w.STATUSID = s.STATUSID
    WHERE s.ISPENDING = 1
      AND YEAR(w.CREATEDTIME) = @Year
      AND (@TechnicianId IS NULL OR w.TECHNICIANID = @TechnicianId)
      AND (@TicketScope = 'all' OR (@TicketScope = 'assigned' AND w.TECHNICIANID = @CurrentUserId) OR (@TicketScope = 'own' AND w.CREATEDBYID = @CurrentUserId))
    GROUP BY p.PRIORITYNAME, p.PRIORITYID
    ORDER BY p.PRIORITYID;

    -- Result Set 3: Tickets by Category (top 10 open)
    SELECT TOP 10
        c.CATEGORYNAME AS CategoryName,
        c.CATEGORYID AS CategoryId,
        COUNT(*) AS TicketCount
    FROM dbo.WorkOrder w
    INNER JOIN dbo.CategoryDefinition c ON w.CATEGORYID = c.CATEGORYID
    INNER JOIN dbo.StatusDefinition s ON w.STATUSID = s.STATUSID
    WHERE s.ISPENDING = 1
      AND YEAR(w.CREATEDTIME) = @Year
      AND (@TechnicianId IS NULL OR w.TECHNICIANID = @TechnicianId)
      AND (@TicketScope = 'all' OR (@TicketScope = 'assigned' AND w.TECHNICIANID = @CurrentUserId) OR (@TicketScope = 'own' AND w.CREATEDBYID = @CurrentUserId))
    GROUP BY c.CATEGORYNAME, c.CATEGORYID
    ORDER BY COUNT(*) DESC;

    -- Result Set 4: Technician workload with efficiency
    IF @TechnicianId IS NULL
    BEGIN
        SELECT
            t.TECHNICIANID AS TechnicianId,
            t.TECHNICIAN_NAME AS TechnicianName,
            COUNT(*) AS TotalAssigned,
            SUM(CASE WHEN s.ISPENDING = 1 THEN 1 ELSE 0 END) AS OpenTickets,
            SUM(CASE WHEN w.DUEBYTIME IS NOT NULL AND w.DUEBYTIME < GETDATE() AND s.ISPENDING = 1 THEN 1 ELSE 0 END) AS OverdueTickets,
            SUM(CASE WHEN w.STATUSID = 3 THEN 1 ELSE 0 END) AS ClosedTickets,
            ISNULL(AVG(CASE WHEN w.STATUSID IN (3, 4) AND w.COMPLETEDTIME IS NOT NULL THEN DATEDIFF(HOUR, w.CREATEDTIME, w.COMPLETEDTIME) ELSE NULL END), 0) AS AvgResolutionHours,
            ISNULL(AVG(CASE WHEN sla.SLAID IS NOT NULL THEN (ISNULL(sla.DUEBYDAYS, 0) * 9) + ISNULL(sla.DUEBYHOURS, 0) ELSE NULL END), 0) AS AvgTargetHours,
            ISNULL(AVG(CASE WHEN w.STATUSID IN (3, 4) AND w.COMPLETEDTIME IS NOT NULL THEN DATEDIFF(HOUR, w.CREATEDTIME, w.COMPLETEDTIME) ELSE NULL END), 0) AS AvgActualHours,
            CASE
                WHEN SUM(CASE WHEN w.STATUSID IN (3, 4) AND w.DUEBYTIME IS NOT NULL THEN 1 ELSE 0 END) = 0 THEN 100
                ELSE CAST(ROUND(100.0 * SUM(CASE WHEN w.STATUSID IN (3, 4) AND w.DUEBYTIME IS NOT NULL AND w.COMPLETEDTIME <= w.DUEBYTIME THEN 1 ELSE 0 END) / SUM(CASE WHEN w.STATUSID IN (3, 4) AND w.DUEBYTIME IS NOT NULL THEN 1 ELSE 0 END), 0) AS INT)
            END AS SlaCompliancePercent
        FROM dbo.WorkOrder w
        INNER JOIN dbo.Technicians t ON w.TECHNICIANID = t.TECHNICIANID
        INNER JOIN dbo.StatusDefinition s ON w.STATUSID = s.STATUSID
        LEFT JOIN dbo.SLADefinition sla ON w.SLAID = sla.SLAID
        WHERE ISNULL(t.ISDELETED, 0) = 0
          AND YEAR(w.CREATEDTIME) = @Year
          AND (@TicketScope = 'all' OR (@TicketScope = 'assigned' AND w.TECHNICIANID = @CurrentUserId) OR (@TicketScope = 'own' AND w.CREATEDBYID = @CurrentUserId))
        GROUP BY t.TECHNICIANID, t.TECHNICIAN_NAME
        ORDER BY OpenTickets DESC;
    END

    -- Result Set 5: Monthly trend
    SELECT
        FORMAT(w.CREATEDTIME, 'yyyy-MM') AS Month,
        COUNT(*) AS Created,
        SUM(CASE WHEN w.STATUSID = 3 THEN 1 ELSE 0 END) AS Closed
    FROM dbo.WorkOrder w
    WHERE YEAR(w.CREATEDTIME) = @Year
      AND (@TechnicianId IS NULL OR w.TECHNICIANID = @TechnicianId)
      AND (@TicketScope = 'all' OR (@TicketScope = 'assigned' AND w.TECHNICIANID = @CurrentUserId) OR (@TicketScope = 'own' AND w.CREATEDBYID = @CurrentUserId))
    GROUP BY FORMAT(w.CREATEDTIME, 'yyyy-MM')
    ORDER BY Month;

    -- Result Set 6: SLA Compliance by Category
    SELECT TOP 10
        c.CATEGORYNAME AS CategoryName,
        c.CATEGORYID AS CategoryId,
        COUNT(*) AS TotalTickets,
        SUM(CASE WHEN w.DUEBYTIME IS NOT NULL AND ((w.STATUSID IN (3, 4) AND w.COMPLETEDTIME IS NOT NULL AND w.COMPLETEDTIME <= w.DUEBYTIME) OR (s.ISPENDING = 1 AND w.DUEBYTIME >= GETDATE())) THEN 1 ELSE 0 END) AS CompliantTickets,
        SUM(CASE WHEN w.DUEBYTIME IS NOT NULL AND ((w.STATUSID IN (3, 4) AND w.COMPLETEDTIME IS NOT NULL AND w.COMPLETEDTIME > w.DUEBYTIME) OR (s.ISPENDING = 1 AND w.DUEBYTIME < GETDATE())) THEN 1 ELSE 0 END) AS BreachedTickets,
        CASE
            WHEN SUM(CASE WHEN w.DUEBYTIME IS NOT NULL THEN 1 ELSE 0 END) = 0 THEN 100
            ELSE CAST(ROUND(100.0 * SUM(CASE WHEN w.DUEBYTIME IS NOT NULL AND ((w.STATUSID IN (3, 4) AND w.COMPLETEDTIME IS NOT NULL AND w.COMPLETEDTIME <= w.DUEBYTIME) OR (s.ISPENDING = 1 AND w.DUEBYTIME >= GETDATE())) THEN 1 ELSE 0 END) / SUM(CASE WHEN w.DUEBYTIME IS NOT NULL THEN 1 ELSE 0 END), 0) AS INT)
        END AS SlaPercent
    FROM dbo.WorkOrder w
    INNER JOIN dbo.CategoryDefinition c ON w.CATEGORYID = c.CATEGORYID
    INNER JOIN dbo.StatusDefinition s ON w.STATUSID = s.STATUSID
    WHERE YEAR(w.CREATEDTIME) = @Year
      AND (@TechnicianId IS NULL OR w.TECHNICIANID = @TechnicianId)
      AND (@TicketScope = 'all' OR (@TicketScope = 'assigned' AND w.TECHNICIANID = @CurrentUserId) OR (@TicketScope = 'own' AND w.CREATEDBYID = @CurrentUserId))
    GROUP BY c.CATEGORYNAME, c.CATEGORYID
    HAVING SUM(CASE WHEN w.DUEBYTIME IS NOT NULL THEN 1 ELSE 0 END) > 0
    ORDER BY TotalTickets DESC;
END

GO

-- ============================================================
-- SECTION 3b: FUNCTIONS
-- ============================================================

-- Function: CalcDueDate
GO


CREATE Function [dbo].[CalcDueDate](@WOID INT) returns datetime
AS
BEGIN

DECLARE 
@DueDate datetime,@WOCreateDtd as datetime
,@SLA_Hr float,@SLA_Day int,@ReqType as Int,@SLAID as int
,@TGroup as bigint,@Priority as bigint
,@SCatalog as bigint,@TemplateID as bigint
,@FlgDays Int,@AddDays Int,@cnt as int
,@FlgDate date,@FlgHrs as int,@AddHrs as float,@Ftime as time,@THrs as int
,@WStime1 as time,@WFtime1 as time,@WStime2 as time,@WFtime2 as time,@Difftime as int
,@holdmin as int,@sdtd as datetime,@fdtd as datetime,@hdaydiff as int,@hmin as int,@HStime as time,@HFtime as time,@hfri as int
,@tstdtd as datetime,@tsthrs as int,@hflg as int,@hdtd as datetime,@hflg2 as int

set @WStime1='16:00:59'
set @WFtime1='23:59:59'
set @WStime2='00:00:01'
set @WFtime2='06:59:59'

set @holdmin=0
set @hmin=0
Set @hfri=0
set @hdaydiff=0
set @hflg=0
set @hflg2=1

set @HStime='16:00:59'
set @HFtime='07:00:59'

---Work Order Detail reading ---------

Select @WOCreateDtd=w.CREATEDTIME
		,@Priority=w.PRIORITYID
		,@TGroup=w.TECHNICIANGROUPID
		,@ReqType=w.REQUESTTYPEID
		,@SCatalog=w.ServiceCategoryID
		,@TemplateID=w.TemplateID				
		,@SLAID=SLAID
from WorkOrder w 
where w.WORKORDERID=@WOID


--- Checking Request Type -----------
IF @ReqType in (1,2,601)
Begin
		if @Priority is not null and @TGroup is not null 
		Select @SLA_Day=[DUEBYDAYS]
				,@SLA_Hr=[DUEBYHOURS]
				,@SLAID=SLAID
			from SLADefinition s where s.PRIORITYID=@Priority and s.GroupID=@TGroup
		Else
		Select @SLA_Day=[DUEBYDAYS]
				,@SLA_Hr=[DUEBYHOURS]
				,@SLAID=SLAID
			from SLADefinition s where s.SLAID=@SLAID
			
		
End

Else IF @ReqType =301
Begin
	
	if @TemplateID is not null and @SCatalog is not null 
		Select @SLA_Day=s.DUEBYDAYS
				,@SLA_Hr=s.DUEBYHOURS
				,@SLAID=s.SLAID
			from [Service_TemplateList] t 
			    inner join SLADefinition s on t.SLAID=s.SLAID
			     where t.[TEMPLATEID]=@TemplateID and t.PARENT_SERVICE=@SCatalog	
	Else
	Select @SLA_Day=s.DUEBYDAYS
				,@SLA_Hr=s.DUEBYHOURS
				,@SLAID=s.SLAID
			from SLADefinition s  where s.SLAID=@SLAID
			     
end

					
------ Calculating the Hold time -----------------



		DECLARE WOCUSR_CALCDUE CURSOR FOR  
		 Select o.Hold_start_time,o.Hold_end_time from [dbo].[WO_onhold_history] o where o.WOID=@WOID and On_Hold_Reason='Approval_pending' and o.Hold_start_time is not null and o.Hold_end_time is not null
		 
		OPEN WOCUSR_CALCDUE
		FETCH NEXT FROM WOCUSR_CALCDUE INTO @sdtd,@fdtd

		WHILE @@FETCH_STATUS =0 
		BEGIN
		 										
	-----------------------
				
					--IF CONVERT(time,@sdtd) > @HStime and CONVERT(time,@sdtd) < @HFtime
					--	BEGIN
						
					--	SELECT @sdtd,1
						
					--		set @hmin=@hmin + DATEDIFF(MINUTE,@HStime,CONVERT(time,@sdtd))
					--		set @sdtd=DATEDIFF(MINUTE,(900-@hmin),@sdtd)
					--		set @hmin=0
					--	END

					--IF CONVERT(time,@fdtd)> @HStime and CONVERT(time,@sdtd) < @HFtime
					--	BEGIN
					--		set @hmin=@hmin + DATEDIFF(MINUTE,@HStime,CONVERT(time,@fdtd))
							
					--		set @fdtd=DATEDIFF(MINUTE,-@hmin,@fdtd)
					--		set @hmin=0
						
					--	END
					
									
					
---------------------------

				
-------- Hold Start Date Update--------------


			IF CONVERT(time,@sdtd) between @WStime1 and @WFtime1
				Begin
	
					Set @hmin=@hmin +DATEDIFF(MINUTE,@WStime1,CONVERT(time,@sdtd))			
					set @sdtd=DateAdd(MINUTE,(900-@hmin),@sdtd)
					set @hmin=0												
				End
				
			Else If CONVERT(time,@sdtd) between @WStime2 and @WFtime2
				Begin 
					Set @hmin=@hmin +DATEDIFF(MINUTE,@WStime2,CONVERT(time,@sdtd))
					set @sdtd=DateAdd(MINUTE,(420-@hmin),@sdtd)				
					set @hmin=0	
				End

			Else If CONVERT(time,@sdtd) between @WFtime2 and @WStime1 and CONVERT(date,@sdtd)<>CONVERT(date,@fdtd)
				Begin
					set @holdmin=@holdmin+DATEDIFF(MINUTE,Convert(time,@sdtd),@WStime1)
					Set @hmin=@hmin +DATEDIFF(MINUTE,Convert(time,@sdtd),@WStime1)
					set @sdtd=DateAdd(MINUTE,(@hmin+900),@sdtd)		
					
				End

--select @sdtd as sdtd ,@hmin,@WFtime2 as wftime2,@WStime1 as WStime1
									
-------- Hold End Date Update--------------

			IF CONVERT(time,@fdtd) between @WStime1 and @WFtime1
				Begin				
					Set @hmin=@hmin +DATEDIFF(MINUTE,@WStime1,CONVERT(time,@fdtd))
					set @fdtd=DateAdd(MINUTE,(-(@hmin+1)),@fdtd)
					
					set @hmin=0												
				End
				
			Else If CONVERT(time,@fdtd) between @WStime2 and @WFtime2
				Begin 
					Set @hmin=@hmin +DATEDIFF(MINUTE,@WStime2,CONVERT(time,@fdtd))
					set @fdtd=DateAdd(MINUTE,(-(480+@hmin+1)),@fdtd)
					set @hmin=0	
				End
				

----------------

--select @sdtd as sdtd,@fdtd as fdtd
					set @hfri=0
					
					set @hflg=(CASE WHEN CONVERT(date,@sdtd)=CONVERT(date,@fdtd) Then 1 Else DATEDIFF(D,@sdtd,@fdtd)+1 End)
					
					IF @hflg=1 
							Begin
							
--select DateName(DW,@sdtd) ,@hflg as hflg

								IF (DateName(DW,@sdtd) not in ('Friday','Saturday') and (Select count(1) from TimeAttendance.dbo.Holiday_Master where convert(date,Hol_Date)=convert(date,@sdtd))=0)
									Begin
				
										set @holdmin=@holdmin+DATEDIFF(MINUTE,@sdtd,@fdtd)		
										
									End							
								Else 
									set @hfri=@hfri+1
									
							End
				
					
					IF @hflg>1
						Begin
						
--select DateName(DW,@sdtd) ,@hflg as hflg,@hflg2 as hflg2

								While @hflg2<=@hflg
									Begin
											
											IF @hflg2=@hflg
												Begin
												
--select 'same',@hflg2 as hflg2,@hflg as hflg,@holdmin as holdmin	,@sdtd,@fdtd	
	
													IF (DateName(DW,@sdtd) not in ('Friday','Saturday') and (Select count(1) from TimeAttendance.dbo.Holiday_Master where convert(date,Hol_Date)=convert(date,@sdtd))=0)
														Begin
															set @holdmin=@holdmin+DATEDIFF(MINUTE,@sdtd,@fdtd)
															Set @hflg2=@hflg2+1	
--select 'same2',@hflg2,@holdmin,@sdtd,@fdtd															
														End
											
													Else
														Begin
															
																set @holdmin=@holdmin+DATEDIFF(MINUTE,@sdtd,@fdtd)
																set @hfri=@hfri+1
															
															Set @sdtd=DATEADD(D,1,@sdtd)
															Set @hflg2=@hflg2+1
															
--select 'same3',@hflg2,@holdmin as holdmin,DateName(DW,@sdtd)

														End
													
												
												End
												
											Else
												Begin	
--select 'in loop1',@hflg2,@holdmin,DateName(DW,@sdtd)												
													IF (DateName(DW,@sdtd) not in ('Friday','Saturday') and (Select count(1) from TimeAttendance.dbo.Holiday_Master where convert(date,Hol_Date)=convert(date,@sdtd))=0)
														Begin
																																							
															Set @holdmin=@holdmin+(9*60)															
															Set @sdtd=DATEADD(D,1,@sdtd)
															Set @hflg2=@hflg2+1
--select 'in loop2',@hflg2,@holdmin,@sdtd															
														End	
													
													Else
														Begin
																Set @holdmin=@holdmin+(9*60)
																set @hfri=@hfri+1
																	
															Set @sdtd=DATEADD(D,1,@sdtd)
															Set @hflg2=@hflg2+1
															

--select 'holiday',@hflg2,DateName(DW,@sdtd),@holdmin																
											
														End
														

												End
												
									end
							End
							
			
			set @hmin=0
			set @hdaydiff=0

			
		 FETCH NEXT FROM WOCUSR_CALCDUE INTO @sdtd,@fdtd

		END                     

		CLOSE WOCUSR_CALCDUE
		DEALLOCATE  WOCUSR_CALCDUE   					
-------------------
		
	
		
		
IF @SLA_Day>0
	Begin
		Set @SLA_Hr=@SLA_Day * 9 
		
	End 
			

--select @sdtd as std,@fdtd as ftd ,@SLA_Hr as sla_hr,@holdmin as holdmin


---- Add on-hold hours ----------
Set @SLA_Hr=@SLA_Hr + (@holdmin/60.0)

--Select @SLA_Hr,(@holdmin/60)


IF @SLA_Hr>0
	Begin
			Set @FlgHrs=0
			Set @Difftime=0
			Set @AddHrs=0
			set @FlgDays=0
			Set @AddDays=0
			Set @cnt=1
			--SET @FlgDate=CONVERT(date,@WOCreateDtd)
			SET @Ftime=CONVERT(time,@WOCreateDtd)
			SET @AddHrs=@SLA_Hr

------------- Set the Start date and time -----------------------------------
set @DueDate=@WOCreateDtd

					IF @Ftime between @WStime1 and @WFtime1
						Begin
							Set @Difftime=@Difftime+DATEDIFF(MINUTE,@WStime1,@Ftime)						
							Set @Difftime=900-@Difftime
							--Set @FlgHrs=@Difftime+(@AddHrs*60)+(@FlgHrs*60)
									
						End
					Else If @Ftime between @WStime2 and @WFtime2
						Begin 
							Set @Difftime=@Difftime+DATEDIFF(MINUTE,@WStime2,@Ftime)
							Set @Difftime=420-@Difftime
							--Set @FlgHrs=@Difftime+(@AddHrs*60) +(@FlgHrs*60)
						End

			Set @DueDate=DATEADD(MINUTE,@Difftime,@DueDate)
			set @Ftime=CONVERT(time,@DueDate)
			
				
-------------------------------------------------------------------------------
--Select @DueDate as duedate

			
			IF @SLA_Hr>9
				Begin
					Set @FlgDays=@FlgDays+@SLA_Hr/9
					
					--Set @FlgHrs=(@FlgDays *9) + (@FlgDays * 15)
					Set @AddHrs=@SLA_Hr-(@FlgDays*9)

--select @FlgDays as flgdays, @AddHrs as addrhs									

				End
				
				set @hflg2=0
				Set @tstdtd=@DueDate
				

			While @cnt<=@FlgDays
				Begin

--select @cnt as cnt				
						IF (DateName(DW,@tstdtd) in ('Friday','Saturday') or (Select count(1) from TimeAttendance.dbo.Holiday_Master where convert(date,Hol_Date)=convert(date,@tstdtd))>0)
									Begin
										
										Set @hflg2=@hflg2+1
										
														
									End		
--select @tstdtd as 'tstdtd',@FlgDays
						
						Set @tstdtd=DATEADD(D,1,@tstdtd)
						set @cnt=@cnt+1
						
											
				End

--select @hflg2 as hflg2
				
				IF DateName(DW,@tstdtd)  in ('Friday')
					Begin
						Set @hflg2=@hflg2+2
					End
				Else IF DateName(DW,@tstdtd)  in ('Saturday')
					Begin
						Set @hflg2=@hflg2+1
					End
				Else IF (Select count(1) from TimeAttendance.dbo.Holiday_Master where convert(date,Hol_Date)=convert(date,@tstdtd))>0
					Begin
						Set @hflg2=@hflg2+1
					End
	
--select @tstdtd,@hflg2 as hflg2,DateName(DW,@tstdtd) ,@cnt as cnt
	
				
--				Set @DueDate=DATEADD(D,@FlgDays+@hflg2,@WOCreateDtd)

				Set @DueDate=DATEADD(D,@FlgDays+@hflg2-@hfri,@DueDate)

--select @WOCreateDtd as createdate,@DueDate as duedate,@FlgDays as flgdays, @AddHrs as addhrs
				

			
					--IF @Ftime between @WStime1 and @WFtime1
					--	Begin
					--		Set @Difftime=@Difftime+DATEDIFF(MINUTE,@WStime1,@Ftime)
						

					--		Set @Difftime=900-@Difftime
					--		Set @FlgHrs=@Difftime+(@AddHrs*60)+(@FlgHrs*60)
									
					--	End
					--Else If @Ftime between @WStime2 and @WFtime2
					--	Begin 
					--		Set @Difftime=@Difftime+DATEDIFF(MINUTE,@WStime2,@Ftime)
					--		Set @Difftime=420-@Difftime
					--		Set @FlgHrs=@Difftime+(@AddHrs*60) +(@FlgHrs*60)
					--	End
					
--select @DueDate as duedate,@FlgHrs as flghrs,@Ftime as ftime,@WFtime2 as wfime2, @WStime1 as wstime1,@FlgHrs as flghrs
			
			IF @AddHrs>0
			
					begin						
							IF @Ftime between @WFtime2 and @WStime1
								Begin
									Set @Difftime=@Difftime+DATEDIFF(MINUTE,@Ftime,@WStime1)			

									Set @FlgHrs=@AddHrs*60 +(@FlgHrs*60)

--select @FlgHrs as flghrs,@Difftime as difftime	,@WStime1 as wstime1,@Ftime as ftime								

									IF @FlgHrs<=@Difftime
										Begin 
											Set @FlgHrs=@FlgHrs
										End
									Else
										Begin
								
											If @AddHrs=0
												Begin
													Set @FlgHrs=@FlgHrs--(@FlgHrs-@Difftime) +(900 + @Difftime)
												End
											Else
												Begin
													Set @FlgHrs=(@FlgHrs-@Difftime) +(900 + @Difftime)
												End
										End
								End
					End
			
			Else if @AddHrs=0 and @Ftime between @WStime2 and @HFtime
				Begin
				
					Set @DueDate=DATEADD(MINUTE,-900,@DueDate)	
					
				End


--		Set @DueDate=DATEADD(MINUTE,@FlgHrs,@WOCreateDtd)	

		Set @DueDate=DATEADD(MINUTE,@FlgHrs,@DueDate)	

--Select @DueDate as duedate

		--- to check ---------
	--	set @tstdtd=@DueDate
		------------------------
		


		
	End
	
	IF DateName(DW,@DueDate) in ('Friday')
		Begin
			Set @DueDate=DATEADD(D,2,@DueDate)			
			--Set @DueDate=DATEADD(HOUR,@FlgDays*9,@DueDate)	
		End

	Else If DateName(DW,@DueDate) in ('Saturday')
		Begin
			Set @DueDate=DATEADD(D,1,@DueDate)		
			--Set @DueDate=DATEADD(HOUR,@FlgDays*9,@DueDate)			
			
		End
		
	While (Select COUNT(1) from TimeAttendance.dbo.Holiday_Master where convert(date,Hol_Date)=convert(date,@DueDate))>0
		Begin
			Set @DueDate=DATEADD(D,1,@DueDate)	
			--Set @DueDate=DATEADD(HOUR,@FlgDays*9,@DueDate)	
		End


	-- Updating Due Date on Work Order Table ----------
    -- Select @WOID as woid,@WOCreateDtd as CreationDtd,@SLA_Day as SLADay,@SLA_Hr as SLAHr,@DueDate as duedate,@FlgHrs as flghrs
			--, @AddHrs as addhrs,@WFtime2 as wftime2, @WStime1 as wstime1,@Ftime as ftime,@Difftime as difftime,(@SLA_Day*900) as daysmin,@holdmin as holdmin
			--,@SLA_Day as sladay,@FlgDays as FlgDays
			--,@tstdtd as tstdate,@tsthrs as tstHrs,@hflg as hflg
	
	--update WorkOrder Set DUEBYTIME=@DueDate ,SLAID=@SLAID where WORKORDERID=@WOID and ISNULL(is_duedate_updated,0)=0

return @DueDate 
	
END


GO

-- Function: CalculateWorkingHoldMinutes
GO
Create FUNCTION [dbo].[CalculateWorkingHoldMinutes] (@Start DATETIME, @End DATETIME, @N_WorkingHoursStart TIME, @N_WorkingHoursEnd TIME, @R_WorkingHoursStart TIME, @R_WorkingHoursEnd TIME)
RETURNS bigint
AS
BEGIN
  DECLARE @WorkingMinutes bigint = 0;
  DECLARE @CurrentDate DATE = CAST(@Start AS DATE);
  DECLARE @WeekdayName VARCHAR(10);
  DECLARE @IsHoliday BIT;

  WHILE @CurrentDate <= CAST(@End AS DATE)
  BEGIN
    SET @WeekdayName = DATENAME(WEEKDAY, @CurrentDate);
    SET @IsHoliday = (
      SELECT COUNT(*) FROM TimeAttendance..Holiday_Master
      WHERE CAST(@CurrentDate AS DATE) >= Hol_Date AND CAST(@CurrentDate AS DATE) <= Hol_Date_TO
    );

    IF @WeekdayName NOT IN ('Saturday', 'Sunday') AND @IsHoliday = 0
    BEGIN
      DECLARE @WorkingHoursStart TIME = @N_WorkingHoursStart;
      DECLARE @WorkingHoursEnd TIME = @N_WorkingHoursEnd;

      IF EXISTS (
        SELECT 1 FROM TimeAttendance..tbl_ramadan_period WHERE CAST(@CurrentDate AS DATE) >= datefrom AND CAST(@CurrentDate AS DATE) <= dateto
      )
      BEGIN
        SET @WorkingHoursStart = @R_WorkingHoursStart;
        SET @WorkingHoursEnd = @R_WorkingHoursEnd;
      END;

      DECLARE @DailyStart DATETIME = DATEADD(HOUR, DATEPART(HOUR, @WorkingHoursStart), CAST(@CurrentDate AS DATETIME));
      SET @DailyStart = DATEADD(MINUTE, DATEPART(MINUTE, @WorkingHoursStart), @DailyStart);
      
      DECLARE @DailyEnd DATETIME = DATEADD(HOUR, DATEPART(HOUR, @WorkingHoursEnd), CAST(@CurrentDate AS DATETIME));
      SET @DailyEnd = DATEADD(MINUTE, DATEPART(MINUTE, @WorkingHoursEnd), @DailyEnd);
      
       IF @CurrentDate = CAST(@Start AS DATE)
      BEGIN
        IF @Start > @DailyStart
          SET @DailyStart = @Start;
      END;

      IF @CurrentDate = CAST(@End AS DATE)
      BEGIN
        IF @End > @DailyStart AND @End < @DailyEnd
          SET @DailyEnd = @End;
        ELSE IF @End < @DailyStart
          SET @DailyEnd = @DailyStart;
      END;
      
      SET @WorkingMinutes = @WorkingMinutes + DATEDIFF(MINUTE, @DailyStart, @DailyEnd);
    END;

    SET @CurrentDate = DATEADD(DAY, 1, @CurrentDate);
  END;

  RETURN @WorkingMinutes;
END;

GO

-- Function: Find_requestid_from_subject
GO
CREATE Function [dbo].[Find_requestid_from_subject](@subject varchar(max)) returns varchar(100)
As 
Begin

Declare @Retval varchar(100)

SELECT @Retval=SUBSTRING(
    @subject, 
    CHARINDEX('##', @subject) + 2, 
    LEN(@subject) - CHARINDEX('##', @subject) - CHARINDEX('##', REVERSE(@subject))-2 )
    
Return @Retval 
    
End 

GO

-- Function: fn_IsWorkingDay
GO
-- =============================================
-- Function: fn_IsWorkingDay
-- Description: Checks if a given date is a working day
--              (not a holiday, and the day-of-week is enabled)
-- =============================================
CREATE   FUNCTION [dbo].[fn_IsWorkingDay]
(
    @CheckDate DATETIME,
    @MonWorking BIT,
    @TueWorking BIT,
    @WedWorking BIT,
    @ThuWorking BIT,
    @FriWorking BIT,
    @SatWorking BIT,
    @SunWorking BIT
)
RETURNS BIT
AS
BEGIN
    -- Check if it's a holiday
    IF EXISTS (SELECT 1 FROM dbo.Holidays WHERE HolidayDate = CAST(@CheckDate AS DATE))
        RETURN 0;

    -- Map day-of-week (DATEFIRST-independent)
    -- This formula always gives: 1=Mon, 2=Tue, 3=Wed, 4=Thu, 5=Fri, 6=Sat, 7=Sun
    DECLARE @DowIndex INT = ((DATEPART(dw, @CheckDate) + @@DATEFIRST - 2) % 7) + 1;

    RETURN CASE @DowIndex
        WHEN 1 THEN @MonWorking
        WHEN 2 THEN @TueWorking
        WHEN 3 THEN @WedWorking
        WHEN 4 THEN @ThuWorking
        WHEN 5 THEN @FriWorking
        WHEN 6 THEN @SatWorking
        WHEN 7 THEN @SunWorking
        ELSE 0
    END;
END

GO

-- Function: Fun_CalcDueDate
GO
  
  
CREATE function [dbo].[Fun_CalcDueDate](@WOID INT)  
returns datetime  
AS  
BEGIN  
--SET NOCOUNT ON;  
  
DECLARE   
@DueDate datetime,@WOCreateDtd as datetime  
,@SLA_Hr float,@SLA_Day int,@ReqType as Int,@SLAID as int  
,@TGroup as bigint,@Priority as bigint  
,@SCatalog as bigint,@TemplateID as bigint  
,@FlgDays Int,@AddDays Int,@cnt as int  
,@FlgDate date,@FlgHrs as int,@AddHrs as float,@Ftime as time,@THrs as int  
,@WStime1 as time,@WFtime1 as time,@WStime2 as time,@WFtime2 as time,@Difftime as int  
,@holdmin as int,@sdtd as datetime,@fdtd as datetime,@hdaydiff as int,@hmin as int,@HStime as time,@HFtime as time,@hfri as int  
,@tstdtd as datetime,@tsthrs as int,@hflg as int,@hdtd as datetime,@hflg2 as int  
  
set @WStime1='15:00:59'  
set @WFtime1='23:59:59'  
set @WStime2='00:00:01'  
set @WFtime2='08:59:59'  
  
set @holdmin=0  
set @hmin=0  
Set @hfri=0  
set @hdaydiff=0  
set @hflg=0  
set @hflg2=1  
  
set @HStime='15:00:59'  
set @HFtime='08:59:59'  
  
---Work Order Detail reading ---------  
  
  
Select @WOCreateDtd=w.CREATEDTIME  
  ,@Priority=w.PRIORITYID  
  ,@TGroup=w.TECHNICIANGROUPID  
  ,@ReqType=w.REQUESTTYPEID  
  ,@SCatalog=w.ServiceCategoryID  
  ,@TemplateID=w.TemplateID      
  ,@SLAID=SLAID  
from dbo.WorkOrder w   
where w.WORKORDERID=@WOID  
  
  
--- Checking Request Type -----------  
IF @ReqType in (1,2,601)  
Begin  
  if @Priority is not null and @TGroup is not null   
  Select @SLA_Day=[DUEBYDAYS]  
    ,@SLA_Hr=[DUEBYHOURS]  
    ,@SLAID=SLAID  
   from dbo.SLADefinition s   
   where s.PRIORITYID=@Priority and s.GroupID=@TGroup  
  Else  
  Select @SLA_Day=[DUEBYDAYS]  
    ,@SLA_Hr=[DUEBYHOURS]  
    ,@SLAID=SLAID  
   from dbo.SLADefinition s   
   where s.SLAID=@SLAID  
     
    
End  
  
Else IF @ReqType =301  
Begin  
   
 if @TemplateID is not null and @SCatalog is not null   
  Select @SLA_Day=s.DUEBYDAYS  
    ,@SLA_Hr=s.DUEBYHOURS  
    ,@SLAID=s.SLAID  
   from dbo.[Service_TemplateList] t   
       inner join dbo.SLADefinition s on t.SLAID=s.SLAID  
   where t.[TEMPLATEID]=@TemplateID and t.PARENT_SERVICE=@SCatalog   
 Else  
 Select @SLA_Day=s.DUEBYDAYS  
    ,@SLA_Hr=s.DUEBYHOURS  
    ,@SLAID=s.SLAID  
   from dbo.SLADefinition s    
   where s.SLAID=@SLAID  
          
End  
  
--Select @SLA_Hr as SLA_Hr,@SLA_Day as SLA_Day;  
       
------ Calculating the Hold time -----------------  
  
  DECLARE WOCUSR_CALCDUE CURSOR FOR    
    Select o.Hold_start_time,o.Hold_end_time from [dbo].[WO_onhold_history] o where o.WOID=@WOID and On_Hold_Reason='Approval_pending' and o.Hold_start_time is not null and o.Hold_end_time is not null  
  OPEN WOCUSR_CALCDUE  
  FETCH NEXT FROM WOCUSR_CALCDUE INTO @sdtd,@fdtd  
  
  WHILE @@FETCH_STATUS =0   
  BEGIN  
               
 -----------------------  
      
     --IF CONVERT(time,@sdtd) > @HStime and CONVERT(time,@sdtd) < @HFtime  
     -- BEGIN  
        
     -- SELECT @sdtd,1  
        
     --  set @hmin=@hmin + DATEDIFF(MINUTE,@HStime,CONVERT(time,@sdtd))  
     --  set @sdtd=DATEDIFF(MINUTE,(1080-@hmin),@sdtd)  
     --  set @hmin=0  
     -- END  
  
     --IF CONVERT(time,@fdtd)> @HStime and CONVERT(time,@sdtd) < @HFtime  
     -- BEGIN  
     --  set @hmin=@hmin + DATEDIFF(MINUTE,@HStime,CONVERT(time,@fdtd))  
         
     --  set @fdtd=DATEDIFF(MINUTE,-@hmin,@fdtd)  
     --  set @hmin=0  
        
     -- END  
       
---------------------------  
  
      
-------- Hold Start Date Update--------------  
  
  
   IF CONVERT(time,@sdtd) between @WStime1 and @WFtime1  
    Begin  
   
     Set @hmin=@hmin +DATEDIFF(MINUTE,@WStime1,CONVERT(time,@sdtd))     
     set @sdtd=DateAdd(MINUTE,(1080-@hmin),@sdtd)  
     set @hmin=0              
    End  
      
   Else If CONVERT(time,@sdtd) between @WStime2 and @WFtime2  
    Begin   
     Set @hmin=@hmin +DATEDIFF(MINUTE,@WStime2,CONVERT(time,@sdtd))  
     set @sdtd=DateAdd(MINUTE,(360-@hmin),@sdtd)      
     set @hmin=0   
    End  
  
   Else If CONVERT(time,@sdtd) between @WFtime2 and @WStime1 and CONVERT(date,@sdtd)<>CONVERT(date,@fdtd)  
    Begin  
     set @holdmin=@holdmin+DATEDIFF(MINUTE,Convert(time,@sdtd),@WStime1)  
     Set @hmin=@hmin +DATEDIFF(MINUTE,Convert(time,@sdtd),@WStime1)  
     set @sdtd=DateAdd(MINUTE,(@hmin+1080),@sdtd)    
       
    End  
  
--select @sdtd as sdtd ,@hmin,@WFtime2 as wftime2,@WStime1 as WStime1  
           
-------- Hold End Date Update--------------  
  
   IF CONVERT(time,@fdtd) between @WStime1 and @WFtime1  
    Begin      
     Set @hmin=@hmin +DATEDIFF(MINUTE,@WStime1,CONVERT(time,@fdtd))  
     set @fdtd=DateAdd(MINUTE,(-(@hmin+1)),@fdtd)  
       
     set @hmin=0              
    End  
      
   Else If CONVERT(time,@fdtd) between @WStime2 and @WFtime2  
    Begin   
     Set @hmin=@hmin +DATEDIFF(MINUTE,@WStime2,CONVERT(time,@fdtd))  
     set @fdtd=DateAdd(MINUTE,(-(390+@hmin+1)),@fdtd)  
     set @hmin=0   
    End  
      
  
----------------  
  
--select @sdtd as sdtd,@fdtd as fdtd  
     set @hfri=0  
       
     set @hflg=(CASE WHEN CONVERT(date,@sdtd)=CONVERT(date,@fdtd) Then 1 Else DATEDIFF(D,@sdtd,@fdtd)+1 End)  
       
     IF @hflg=1   
       Begin  
         
--select DateName(DW,@sdtd) ,@hflg as hflg  
  
        IF (DateName(DW,@sdtd) not in ('Sunday','Saturday') and (Select count(1) from TimeAttendance.dbo.Holiday_Master where convert(date,Hol_Date)=convert(date,@sdtd))=0)  
         Begin  
      
          set @holdmin=@holdmin+DATEDIFF(MINUTE,@sdtd,@fdtd)    
            
         End         
        Else   
         set @hfri=@hfri+1  
           
       End  
      
       
     IF @hflg>1  
      Begin  
        
--select DateName(DW,@sdtd) ,@hflg as hflg,@hflg2 as hflg2  
  
        While @hflg2<=@hflg  
         Begin  
             
           IF @hflg2=@hflg  
            Begin  
              
--select 'same',@hflg2 as hflg2,@hflg as hflg,@holdmin as holdmin ,@sdtd,@fdtd   
   
             IF (DateName(DW,@sdtd) not in ('Sunday','Saturday') and (Select count(1) from TimeAttendance.dbo.Holiday_Master where convert(date,Hol_Date)=convert(date,@sdtd))=0)  
              Begin  
               set @holdmin=@holdmin+DATEDIFF(MINUTE,@sdtd,@fdtd)  
               Set @hflg2=@hflg2+1   
--select 'same2',@hflg2,@holdmin,@sdtd,@fdtd                 
              End  
             
             Else  
              Begin  
                 
                set @holdmin=@holdmin+DATEDIFF(MINUTE,@sdtd,@fdtd)  
                set @hfri=@hfri+1  
                 
               Set @sdtd=DATEADD(D,1,@sdtd)  
               Set @hflg2=@hflg2+1  
                 
--select 'same3',@hflg2,@holdmin as holdmin,DateName(DW,@sdtd)  
  
              End  
               
              
            End  
              
           Else  
            Begin   
--select 'in loop1',@hflg2,@holdmin,DateName(DW,@sdtd)              
             IF (DateName(DW,@sdtd) not in ('Sunday','Saturday') and (Select count(1) from TimeAttendance.dbo.Holiday_Master where convert(date,Hol_Date)=convert(date,@sdtd))=0)  
              Begin  
                                         
               Set @holdmin=@holdmin+(6*60)                 
               Set @sdtd=DATEADD(D,1,@sdtd)  
               Set @hflg2=@hflg2+1  
--select 'in loop2',@hflg2,@holdmin,@sdtd                 
              End   
               
             Else  
              Begin  
                Set @holdmin=@holdmin+(6*60)  
                set @hfri=@hfri+1  
                   
               Set @sdtd=DATEADD(D,1,@sdtd)  
               Set @hflg2=@hflg2+1  
                 
  
--select 'holiday',@hflg2,DateName(DW,@sdtd),@holdmin                  
             
              End  
                
  
            End  
              
         end  
       End  
         
     
   set @hmin=0  
   set @hdaydiff=0  
  
     
   FETCH NEXT FROM WOCUSR_CALCDUE INTO @sdtd,@fdtd  
  
  END                       
  
  CLOSE WOCUSR_CALCDUE  
  DEALLOCATE  WOCUSR_CALCDUE          
-------------------  
    
   
    
    
IF @SLA_Day>0  
 Begin  
  Set @SLA_Hr=@SLA_Day * 6  
 End   
     
  
--select @sdtd as std,@fdtd as ftd ,@SLA_Hr as sla_hr,@holdmin as holdmin  
  
  
---- Add on-hold hours ----------  
Set @SLA_Hr=@SLA_Hr + (@holdmin/60.0)  
  
--Select @SLA_Hr,(@holdmin/60)  
  
  
IF @SLA_Hr>0  
 Begin  
   Set @FlgHrs=0  
   Set @Difftime=0  
   Set @AddHrs=0  
   set @FlgDays=0  
   Set @AddDays=0  
   Set @cnt=1  
   --SET @FlgDate=CONVERT(date,@WOCreateDtd)  
   SET @Ftime=CONVERT(time,@WOCreateDtd)  
   SET @AddHrs=@SLA_Hr  
  
------------- Set the Start date and time -----------------------------------  
set @DueDate=@WOCreateDtd  
  
     IF @Ftime between @WStime1 and @WFtime1  
      Begin  
       Set @Difftime=@Difftime+DATEDIFF(MINUTE,@WStime1,@Ftime)        
       Set @Difftime=1080-@Difftime  
       --Set @FlgHrs=@Difftime+(@AddHrs*60)+(@FlgHrs*60)  
           
      End  
     Else If @Ftime between @WStime2 and @WFtime2  
      Begin   
       Set @Difftime=@Difftime+DATEDIFF(MINUTE,@WStime2,@Ftime)  
       Set @Difftime=540-@Difftime  
       --Set @FlgHrs=@Difftime+(@AddHrs*60) +(@FlgHrs*60)  
      End  
   --select '2.1',@Difftime,@Ftime  
  
   Set @DueDate=DATEADD(MINUTE,@Difftime,@DueDate)  
   set @Ftime=CONVERT(time,@DueDate)  
     
      
-------------------------------------------------------------------------------  
   --Select @DueDate as duedate  
  
     
   IF @SLA_Hr>6  
    Begin  
     Set @FlgDays=@FlgDays+@SLA_Hr/6  
       
     --Set @FlgHrs=(@FlgDays *6) + (@FlgDays * 15)  
     Set @AddHrs=@SLA_Hr-(@FlgDays*6)  
  
--select @FlgDays as flgdays, @AddHrs as addrhs           
  
    End  
      
    set @hflg2=0  
    Set @tstdtd=@DueDate  
      
  
   While @cnt<=@FlgDays  
    Begin  
  
--select @cnt as cnt      
      IF (DateName(DW,@tstdtd) in ('Sunday','Saturday') or (Select count(1) from TimeAttendance.dbo.Holiday_Master where convert(date,Hol_Date)=convert(date,@tstdtd))>0)  
         Begin  
            
          Set @hflg2=@hflg2+1  
            
                
         End    
--select @tstdtd as 'tstdtd',@FlgDays  
        
      Set @tstdtd=DATEADD(D,1,@tstdtd)  
      set @cnt=@cnt+1  
        
             
    End  
  
--select @hflg2 as hflg2  
      
    IF DateName(DW,@tstdtd)  in ('Saturday')  
     Begin  
      Set @hflg2=@hflg2+2  
     End  
    Else IF DateName(DW,@tstdtd)  in ('Sunday')  
     Begin  
      Set @hflg2=@hflg2+1  
     End  
    Else IF (Select count(1) from TimeAttendance.dbo.Holiday_Master where convert(date,Hol_Date)=convert(date,@tstdtd))>0  
     Begin  
      Set @hflg2=@hflg2+1  
     End  
   
    --select @tstdtd,@hflg2 as hflg2,DateName(DW,@tstdtd) ,@cnt as cnt  
   
      
--    Set @DueDate=DATEADD(D,@FlgDays+@hflg2,@WOCreateDtd)  
      
    --Select '1',@DueDate  
  
    Set @DueDate=DATEADD(D,@FlgDays+@hflg2-@hfri,@DueDate)  
  
--select @WOCreateDtd as createdate,@DueDate as duedate,@FlgDays as flgdays, @AddHrs as addhrs  
      
  
     
     --IF @Ftime between @WStime1 and @WFtime1  
     -- Begin  
     --  Set @Difftime=@Difftime+DATEDIFF(MINUTE,@WStime1,@Ftime)  
        
  
     --  Set @Difftime=1080-@Difftime  
     --  Set @FlgHrs=@Difftime+(@AddHrs*60)+(@FlgHrs*60)  
           
     -- End  
     --Else If @Ftime between @WStime2 and @WFtime2  
     -- Begin   
     --  Set @Difftime=@Difftime+DATEDIFF(MINUTE,@WStime2,@Ftime)  
     --  Set @Difftime=360-@Difftime  
     --  Set @FlgHrs=@Difftime+(@AddHrs*60) +(@FlgHrs*60)  
     -- End  
       
--select @DueDate as duedate,@FlgHrs as flghrs,@Ftime as ftime,@WFtime2 as wfime2, @WStime1 as wstime1,@FlgHrs as flghrs  
     
   IF @AddHrs>0  
     
     begin        
       IF @Ftime between @WFtime2 and @WStime1  
        Begin  
         Set @Difftime=@Difftime+DATEDIFF(MINUTE,@Ftime,@WStime1)     
  
         Set @FlgHrs=@AddHrs*60 +(@FlgHrs*60)  
  
--select @FlgHrs as flghrs,@Difftime as difftime ,@WStime1 as wstime1,@Ftime as ftime          
  
         IF @FlgHrs<=@Difftime  
          Begin   
           Set @FlgHrs=@FlgHrs  
          End  
         Else  
          Begin  
          
           If @AddHrs=0  
            Begin  
             Set @FlgHrs=@FlgHrs--(@FlgHrs-@Difftime) +(1080 + @Difftime)  
            End  
           Else  
            Begin  
             Set @FlgHrs=(@FlgHrs-@Difftime) +(1080 + @Difftime)  
            End  
          End  
        End  
     End  
     
   Else if @AddHrs=0 and @Ftime between @WStime2 and @HFtime  
    Begin  
      
     Set @DueDate=DATEADD(MINUTE,-1080,@DueDate)   
       
    End  
  
  
--  Set @DueDate=DATEADD(MINUTE,@FlgHrs,@WOCreateDtd)   
  
  Set @DueDate=DATEADD(MINUTE,@FlgHrs,@DueDate)   
    
  --select @DueDate,@FlgHrs;  
  
  --Select @DueDate as duedate  
  
  --- to check ---------  
  -- set @tstdtd=@DueDate  
  ------------------------  
    
    
 End  
   
 --IF DateName(DW,@DueDate) in ('Sunday')  
 -- Begin  
 --  Set @DueDate=DATEADD(D,2,@DueDate)     
 --  --Set @DueDate=DATEADD(HOUR,@FlgDays*9,@DueDate)   
 -- End  
  
 -- Else If DateName(DW,@DueDate) in ('Saturday')  
 -- Begin  
 --  Set @DueDate=DATEADD(D,1,@DueDate)    
 --  --Set @DueDate=DATEADD(HOUR,@FlgDays*9,@DueDate)     
     
 -- End  
    
 -- While (Select COUNT(1) from TimeAttendance.dbo.Holiday_Master where convert(date,Hol_Date)=convert(date,@DueDate))>0  
 -- Begin  
 --  Set @DueDate=DATEADD(D,1,@DueDate)   
 --  --Set @DueDate=DATEADD(HOUR,@FlgDays*9,@DueDate)   
 -- End  
   
  While (Select COUNT(1) from TimeAttendance.dbo.Holiday_Master where convert(date,Hol_Date)=convert(date,@DueDate))>0 or DateName(DW,@DueDate) in ('Sunday','Saturday')  
  Begin  
   Set @DueDate=DATEADD(D,1,@DueDate)   
  End  
  
  
   -- Updating Due Date on Work Order Table ----------  
   -- Select @WOID as woid,@WOCreateDtd as CreationDtd,@SLA_Day as SLADay,@SLA_Hr as SLAHr,@DueDate as duedate,@FlgHrs as flghrs  
   --, @AddHrs as addhrs,@WFtime2 as wftime2, @WStime1 as wstime1,@Ftime as ftime,@Difftime as difftime,(@SLA_Day*1080) as daysmin,@holdmin as holdmin  
   --,@SLA_Day as sladay,@FlgDays as FlgDays  
   --,@tstdtd as tstdate,@tsthrs as tstHrs,@hflg as hflg  
   
 return @DueDate  
 --,@SLAID  
  
    --update dbo.WorkOrder Set DUEBYTIME=@DueDate ,SLAID=@SLAID where WORKORDERID=@WOID and ISNULL(is_duedate_updated,0)=0  
   
END  
  
  
GO

-- Function: Fun_get_email_liststring
GO
CREATE Function [dbo].[Fun_get_email_liststring](@WOID bigint,@TOCC varchar(10)) returns varchar(max)
As
Begin

Declare @EmailtoNames VARCHAR(max) =''

Select  @EmailtoNames =COALESCE(@EmailtoNames + ';', '') + Email_add from EWS_received_toaddress ERT 
where HSLNO=@WOID and ERT.TO_CC=@TOCC 

if len(@EmailtoNames)>0 
set @EmailtoNames= Substring(@EmailtoNames,2,len(@EmailtoNames)+1)

Return @EmailtoNames 

End

GO

-- Function: Fun_getWO_approval_status
GO

CREATE Function [dbo].[Fun_getWO_approval_status](@WOID bigint) returns varchar(50)
As
Begin
Declare @AppStatus varchar(50);

Select @AppStatus =(Case when TotCount=Pending_count then 'Pending Approval' 
			when App_Count>0 then 'Approved' 
			when App_Count=0 and Rej_Count>0 then 'Rejected' else ''  End) 
from (
Select 
Sum(Case when A.Approval_status='A' then 1 Else 0 end) App_Count,
Sum(Case when A.Approval_status='R' then 1 Else 0 end) Rej_Count,
Sum(Case when A.Approval_status is null then 1 Else 0 end) Pending_count,
Count(SLNO) TotCount
from WO_approvals A where A.WOID=@WOID and Approval_stage in (
Select MAX(Approval_stage) from WO_approvals WA where WA.WOID=@WOID)) WOAPP

Return @AppStatus

End

GO

-- Function: fun_StripHTML
GO

CREATE FUNCTION [dbo].[fun_StripHTML] (@HTMLText VARCHAR(MAX))
RETURNS VARCHAR(MAX) AS
BEGIN
    DECLARE @Start INT
    DECLARE @End INT
    DECLARE @Length INT
    SET @Start = CHARINDEX('<',@HTMLText)
    SET @End = CHARINDEX('>',@HTMLText,CHARINDEX('<',@HTMLText))
    SET @Length = (@End - @Start) + 1
    WHILE @Start > 0 AND @End > 0 AND @Length > 0
    BEGIN
        SET @HTMLText = STUFF(@HTMLText,@Start,@Length,'')
        SET @Start = CHARINDEX('<',@HTMLText)
        SET @End = CHARINDEX('>',@HTMLText,CHARINDEX('<',@HTMLText))
        SET @Length = (@End - @Start) + 1
    END
    RETURN LTRIM(RTRIM(@HTMLText))
END

GO

-- Function: FunCalculateDueDate
GO


Create FUNCTION [dbo].[FunCalculateDueDate](
  @CreationDate DATETIME,
  @SLAHours float,
  @HoldMinutes bigint,
  @N_WorkingHoursStart time,@N_WorkingHoursEnd time,@R_WorkingHoursStart time,@R_WorkingHoursEnd time
)
RETURNS DATETIME
AS
BEGIN
  DECLARE @DueDate DATETIME = @CreationDate;
  DECLARE @RemainingMinutes FLOAT = (@SLAHours * 60.0) + @HoldMinutes;
  DECLARE @WeekdayName VARCHAR(10);
  DECLARE @IsHoliday BIT;

  WHILE @RemainingMinutes > 0
  BEGIN
   SET @DueDate = DATEADD(MINUTE, 1, @DueDate);

    -- Default Working Hours Start and End
    DECLARE @WorkingHoursStart TIME = @N_WorkingHoursStart;
    DECLARE @WorkingHoursEnd TIME = @N_WorkingHoursEnd;

    -- Check if the current date is within the Ramadan period
    IF EXISTS (
      SELECT 1 FROM TimeAttendance..tbl_ramadan_period
      WHERE CAST(@DueDate AS DATE) >= datefrom AND CAST(@DueDate AS DATE) <= dateto
    )
    BEGIN
      -- Update Working Hours Start and End for Ramadan
      SET @WorkingHoursStart = @R_WorkingHoursStart;
      SET @WorkingHoursEnd = @R_WorkingHoursEnd;
    END

    IF CAST(@DueDate AS TIME) < @WorkingHoursStart
    BEGIN
      SET @DueDate = CAST(CAST(@DueDate AS DATE) AS DATETIME);
      SET @DueDate = DATEADD(HOUR, DATEPART(HOUR, @WorkingHoursStart), @DueDate);
      SET @DueDate = DATEADD(MINUTE, DATEPART(MINUTE, @WorkingHoursStart), @DueDate);
    END;

    IF CAST(@DueDate AS TIME) >= @WorkingHoursEnd
    BEGIN
      SET @DueDate = CAST(CAST(DATEADD(DAY, 1, @DueDate) AS DATE) AS DATETIME);
      SET @DueDate = DATEADD(HOUR, DATEPART(HOUR, @WorkingHoursStart), @DueDate);
      SET @DueDate = DATEADD(MINUTE, DATEPART(MINUTE, @WorkingHoursStart), @DueDate);
      CONTINUE;
    END;

    SET @WeekdayName = DATENAME(WEEKDAY, @DueDate);

    IF @WeekdayName = 'Saturday'
    BEGIN
      SET @DueDate = DATEADD(DAY, 2, @DueDate);
      CONTINUE;
    END;

    IF @WeekdayName = 'Sunday'
    BEGIN
      SET @DueDate = DATEADD(DAY, 1, @DueDate);
      CONTINUE;
    END;

    -- Check for holidays
    SET @IsHoliday = 1;
    WHILE @IsHoliday > 0
    BEGIN
      SET @IsHoliday = (
        SELECT COUNT(*) FROM TimeAttendance..Holiday_Master
        WHERE CAST(@DueDate AS DATE) >= Hol_Date AND CAST(@DueDate AS DATE) <= Hol_Date_TO
      );

      IF @IsHoliday > 0
      BEGIN
        SET @DueDate = DATEADD(DAY, 1, @DueDate);
        CONTINUE;
      END;
    END;

    SET @RemainingMinutes = @RemainingMinutes - 1;
  END;

  RETURN @DueDate;
END;


GO

-- Function: remove_head_and_imgs
GO

Create FUNCTION [dbo].[remove_head_and_imgs](@html_text NVARCHAR(MAX))
RETURNS NVARCHAR(MAX)
AS
BEGIN
    DECLARE @last_pos INT = 1, @head_start INT, @head_end INT, @img_start INT, @img_end INT, @html_head NVARCHAR(MAX), @html_body NVARCHAR(MAX);
    SET @head_start = CHARINDEX('<head>', @html_text, @last_pos);
    SET @img_start = CHARINDEX('<img', @html_text, @last_pos);
    WHILE @head_start > 0 OR @img_start > 0
    BEGIN
        IF @head_start > 0 AND (@head_start < @img_start OR @img_start = 0)
        BEGIN
            SET @html_head = SUBSTRING(@html_text, @head_start, CHARINDEX('</head>', @html_text, @head_start) - @head_start + LEN('</head>'));
            SET @head_end = CHARINDEX('</head>', @html_text, @head_start);
            SET @html_body = SUBSTRING(@html_text, 1, @head_start - 1) + SUBSTRING(@html_text, @head_end + LEN('</head>'), LEN(@html_text));
            SET @html_text = @html_body;
            SET @last_pos = @head_start;
        END
        ELSE IF @img_start > 0 AND (@img_start < @head_start OR @head_start = 0)
        BEGIN
            SET @img_end = CHARINDEX('>', @html_text, @img_start) + 1;
            SET @html_body = SUBSTRING(@html_text, 1, @img_start - 1) + SUBSTRING(@html_text, @img_end, LEN(@html_text));
            SET @html_text = @html_body;
            SET @last_pos = @img_start;
        END
        SET @head_start = CHARINDEX('<head>', @html_text, @last_pos);
        SET @img_start = CHARINDEX('<img', @html_text, @last_pos);
    END
    RETURN @html_text;
END;

GO

-- Function: udf_StripHTML
GO
Create FUNCTION [dbo].[udf_StripHTML]
--by Patrick Honorez --- www.idevlop.com
--inspired by http://stackoverflow.com/questions/457701/best-way-to-strip-html-tags-from-a-string-in-sql-server/39253602#39253602
(
@HTMLText varchar(MAX)
)
RETURNS varchar(MAX)
AS
BEGIN
DECLARE @Start  int
DECLARE @End    int
DECLARE @Length int

set @HTMLText = replace(@htmlText, '<br>',CHAR(13) + CHAR(10))
set @HTMLText = replace(@htmlText, '<br/>',CHAR(13) + CHAR(10))
set @HTMLText = replace(@htmlText, '<br />',CHAR(13) + CHAR(10))
set @HTMLText = replace(@htmlText, '<li>','- ')
set @HTMLText = replace(@htmlText, '</li>',CHAR(13) + CHAR(10))

set @HTMLText = replace(@htmlText, '&rsquo;' collate Latin1_General_CS_AS, ''''  collate Latin1_General_CS_AS)
set @HTMLText = replace(@htmlText, '&quot;' collate Latin1_General_CS_AS, '"'  collate Latin1_General_CS_AS)
set @HTMLText = replace(@htmlText, '&amp;' collate Latin1_General_CS_AS, '&'  collate Latin1_General_CS_AS)
set @HTMLText = replace(@htmlText, '&euro;' collate Latin1_General_CS_AS, '€'  collate Latin1_General_CS_AS)
set @HTMLText = replace(@htmlText, '&lt;' collate Latin1_General_CS_AS, '<'  collate Latin1_General_CS_AS)
set @HTMLText = replace(@htmlText, '&gt;' collate Latin1_General_CS_AS, '>'  collate Latin1_General_CS_AS)
set @HTMLText = replace(@htmlText, '&oelig;' collate Latin1_General_CS_AS, 'oe'  collate Latin1_General_CS_AS)
set @HTMLText = replace(@htmlText, '&nbsp;' collate Latin1_General_CS_AS, ' '  collate Latin1_General_CS_AS)
set @HTMLText = replace(@htmlText, '&copy;' collate Latin1_General_CS_AS, '©'  collate Latin1_General_CS_AS)
set @HTMLText = replace(@htmlText, '&laquo;' collate Latin1_General_CS_AS, '«'  collate Latin1_General_CS_AS)
set @HTMLText = replace(@htmlText, '&reg;' collate Latin1_General_CS_AS, '®'  collate Latin1_General_CS_AS)
set @HTMLText = replace(@htmlText, '&plusmn;' collate Latin1_General_CS_AS, '±'  collate Latin1_General_CS_AS)
set @HTMLText = replace(@htmlText, '&sup2;' collate Latin1_General_CS_AS, '²'  collate Latin1_General_CS_AS)
set @HTMLText = replace(@htmlText, '&sup3;' collate Latin1_General_CS_AS, '³'  collate Latin1_General_CS_AS)
set @HTMLText = replace(@htmlText, '&micro;' collate Latin1_General_CS_AS, 'µ'  collate Latin1_General_CS_AS)
set @HTMLText = replace(@htmlText, '&middot;' collate Latin1_General_CS_AS, '·'  collate Latin1_General_CS_AS)
set @HTMLText = replace(@htmlText, '&ordm;' collate Latin1_General_CS_AS, 'º'  collate Latin1_General_CS_AS)
set @HTMLText = replace(@htmlText, '&raquo;' collate Latin1_General_CS_AS, '»'  collate Latin1_General_CS_AS)
set @HTMLText = replace(@htmlText, '&frac14;' collate Latin1_General_CS_AS, '¼'  collate Latin1_General_CS_AS)
set @HTMLText = replace(@htmlText, '&frac12;' collate Latin1_General_CS_AS, '½'  collate Latin1_General_CS_AS)
set @HTMLText = replace(@htmlText, '&frac34;' collate Latin1_General_CS_AS, '¾'  collate Latin1_General_CS_AS)
set @HTMLText = replace(@htmlText, '&Aelig' collate Latin1_General_CS_AS, 'Æ'  collate Latin1_General_CS_AS)
set @HTMLText = replace(@htmlText, '&Ccedil;' collate Latin1_General_CS_AS, 'Ç'  collate Latin1_General_CS_AS)
set @HTMLText = replace(@htmlText, '&Egrave;' collate Latin1_General_CS_AS, 'È'  collate Latin1_General_CS_AS)
set @HTMLText = replace(@htmlText, '&Eacute;' collate Latin1_General_CS_AS, 'É'  collate Latin1_General_CS_AS)
set @HTMLText = replace(@htmlText, '&Ecirc;' collate Latin1_General_CS_AS, 'Ê'  collate Latin1_General_CS_AS)
set @HTMLText = replace(@htmlText, '&Ouml;' collate Latin1_General_CS_AS, 'Ö'  collate Latin1_General_CS_AS)
set @HTMLText = replace(@htmlText, '&agrave;' collate Latin1_General_CS_AS, 'à'  collate Latin1_General_CS_AS)
set @HTMLText = replace(@htmlText, '&acirc;' collate Latin1_General_CS_AS, 'â'  collate Latin1_General_CS_AS)
set @HTMLText = replace(@htmlText, '&auml;' collate Latin1_General_CS_AS, 'ä'  collate Latin1_General_CS_AS)
set @HTMLText = replace(@htmlText, '&aelig;' collate Latin1_General_CS_AS, 'æ'  collate Latin1_General_CS_AS)
set @HTMLText = replace(@htmlText, '&ccedil;' collate Latin1_General_CS_AS, 'ç'  collate Latin1_General_CS_AS)
set @HTMLText = replace(@htmlText, '&egrave;' collate Latin1_General_CS_AS, 'è'  collate Latin1_General_CS_AS)
set @HTMLText = replace(@htmlText, '&eacute;' collate Latin1_General_CS_AS, 'é'  collate Latin1_General_CS_AS)
set @HTMLText = replace(@htmlText, '&ecirc;' collate Latin1_General_CS_AS, 'ê'  collate Latin1_General_CS_AS)
set @HTMLText = replace(@htmlText, '&euml;' collate Latin1_General_CS_AS, 'ë'  collate Latin1_General_CS_AS)
set @HTMLText = replace(@htmlText, '&icirc;' collate Latin1_General_CS_AS, 'î'  collate Latin1_General_CS_AS)
set @HTMLText = replace(@htmlText, '&ocirc;' collate Latin1_General_CS_AS, 'ô'  collate Latin1_General_CS_AS)
set @HTMLText = replace(@htmlText, '&ouml;' collate Latin1_General_CS_AS, 'ö'  collate Latin1_General_CS_AS)
set @HTMLText = replace(@htmlText, '&divide;' collate Latin1_General_CS_AS, '÷'  collate Latin1_General_CS_AS)
set @HTMLText = replace(@htmlText, '&oslash;' collate Latin1_General_CS_AS, 'ø'  collate Latin1_General_CS_AS)
set @HTMLText = replace(@htmlText, '&ugrave;' collate Latin1_General_CS_AS, 'ù'  collate Latin1_General_CS_AS)
set @HTMLText = replace(@htmlText, '&uacute;' collate Latin1_General_CS_AS, 'ú'  collate Latin1_General_CS_AS)
set @HTMLText = replace(@htmlText, '&ucirc;' collate Latin1_General_CS_AS, 'û'  collate Latin1_General_CS_AS)
set @HTMLText = replace(@htmlText, '&uuml;' collate Latin1_General_CS_AS, 'ü'  collate Latin1_General_CS_AS)
set @HTMLText = replace(@htmlText, '&quot;' collate Latin1_General_CS_AS, '"'  collate Latin1_General_CS_AS)
set @HTMLText = replace(@htmlText, '&amp;' collate Latin1_General_CS_AS, '&'  collate Latin1_General_CS_AS)
set @HTMLText = replace(@htmlText, '&lsaquo;' collate Latin1_General_CS_AS, '<'  collate Latin1_General_CS_AS)
set @HTMLText = replace(@htmlText, '&rsaquo;' collate Latin1_General_CS_AS, '>'  collate Latin1_General_CS_AS)


-- Remove anything between <STYLE> tags
SET @Start = CHARINDEX('<STYLE', @HTMLText)
SET @End = CHARINDEX('</STYLE>', @HTMLText, CHARINDEX('<', @HTMLText)) + 7
SET @Length = (@End - @Start) + 1

WHILE (@Start > 0 AND @End > 0 AND @Length > 0) BEGIN
SET @HTMLText = STUFF(@HTMLText, @Start, @Length, '')
SET @Start = CHARINDEX('<STYLE', @HTMLText)
SET @End = CHARINDEX('</STYLE>', @HTMLText, CHARINDEX('</STYLE>', @HTMLText)) + 7
SET @Length = (@End - @Start) + 1
END

-- Remove anything between <whatever> tags
SET @Start = CHARINDEX('<', @HTMLText)
SET @End = CHARINDEX('>', @HTMLText, CHARINDEX('<', @HTMLText))
SET @Length = (@End - @Start) + 1

WHILE (@Start > 0 AND @End > 0 AND @Length > 0) BEGIN
SET @HTMLText = STUFF(@HTMLText, @Start, @Length, '')
SET @Start = CHARINDEX('<', @HTMLText)
SET @End = CHARINDEX('>', @HTMLText, CHARINDEX('<', @HTMLText))
SET @Length = (@End - @Start) + 1
END

RETURN LTRIM(RTRIM(@HTMLText))

END
GO

-- Function: usr_html_tag_removal
GO


CREATE FUNCTION [dbo].[usr_html_tag_removal] (@HTMLText VARCHAR(MAX))
RETURNS VARCHAR(MAX) AS
BEGIN
    DECLARE @Start INT
    DECLARE @End INT
    DECLARE @Length INT
    SET @Start = CHARINDEX('<',@HTMLText)
    SET @End = CHARINDEX('>',@HTMLText,CHARINDEX('<',@HTMLText))
    SET @Length = (@End - @Start) + 1
    WHILE @Start > 0 AND @End > 0 AND @Length > 0
    BEGIN
        SET @HTMLText = STUFF(@HTMLText,@Start,@Length,'')
        SET @Start = CHARINDEX('<',@HTMLText)
        SET @End = CHARINDEX('>',@HTMLText,CHARINDEX('<',@HTMLText))
        SET @Length = (@End - @Start) + 1
    END
    RETURN LTRIM(RTRIM(@HTMLText))
END


GO

-- ============================================================
-- SECTION 3c: VIEWS
-- ============================================================

-- View: V_EMPLOYEE_list (alias for local EMPLOYEE_LIST table)
GO

CREATE VIEW [dbo].[V_EMPLOYEE_list]
AS
    SELECT * FROM [dbo].[EMPLOYEE_LIST]
GO

-- View: Requester (local version - uses Users + Ext_Requester instead of Domain_users)
GO

CREATE VIEW [dbo].[Requester]
AS
    -- Users as requesters
    SELECT
        u.UserId AS RequesterId,
        ISNULL(PARSENAME(REPLACE(u.FullName, ' ', '.'), 2), u.FullName) AS First_Name,
        ISNULL(PARSENAME(REPLACE(u.FullName, ' ', '.'), 1), '') AS Last_Name,
        u.FullName AS Full_Name,
        u.Username AS Ad_user,
        u.Username AS Logon_Name,
        u.Email AS Email_Address,
        CASE WHEN u.IsActive = 1 THEN 'Enabled' ELSE 'Disabled' END AS Account_Status,
        NULL AS OU_Name,
        CAST(u.UserId AS bigint) AS Emp_ID,
        u.Role AS Department
    FROM [dbo].[Users] u

    UNION ALL

    -- External requesters
    SELECT
        RequesterId,
        First_Name,
        Last_Name,
        CONCAT(First_Name, ' ', Last_Name) AS Full_Name,
        Ad_user,
        Logon_Name,
        Email_Address,
        Account_Status,
        NULL AS OU_Name,
        NULL AS Emp_ID,
        NULL AS Department
    FROM [dbo].[Ext_Requester]

GO

-- View: v_changeRequests
GO

CREATE View [dbo].[v_changeRequests] 
As
Select	w.CR_NO, w.SUBJECT,
					w.REQUESTERID,(r.First_Name + ' ' + r.Last_Name) as REQUESTERNAME,Cont.telephone_number as Requester_Contact_number,
					Cont.Mobile_number as Requester_mobile_number,r.Email_Address as REQUESTER_EMAIL,
					r.Department as REQUESTER_Department,'' REQUESTER_BU,r.Emp_ID as REQUESTER_Emp_ID,					
					(case when w.CR_STATUS IS null then  'Unassigned' else s.STATUSNAME end) as STATUSNAME,
					W.CREATEDBYID,
					(case when isnull(crby.First_Name,'')<>'' then (crby.First_Name + ' ' + crby.Last_Name) when convert(varchar,W.CREATEDBYID)='0' then 'System' else convert(varchar,W.CREATEDBYID) end) as CREATEDBY_NAME,
					w.CREATEDTIME,p.PRIORITYNAME,GROUP_ID, TECHNICIANGROUPNAME,CR_Purpose,
					w.CURRENT_PROCESS, w.REQUIREMENT, w.CHANGE_APPROVER, Temp.Emp_Name as CHANGE_APPROVERNAME,
					w.PROPOSED_PROCESS,  w.IMPACT,ImpactDef.NAME Impact_DESCRIPTION, isnull(w.CR_STATUS,'') STATUSID,w.URGENCY,Urdef.NAME URGENCY_DESCRIPTION , 
					w.PRIORITY, w.CATEGORY,cat.CATEGORYNAME,					 
					w.SUBCATEGORY,subcat.NAME As SUBCATEGORYNAME,
					w.ITEM,Item.NAME as ITEMNAME,w.TIMELINE,W.IMPLEMENTATION_STEPS,SD_TICKET_NO,
					isnull(w.cr_stage,'new') CR_STAGE,
                    (case when w.CR_stage IS null or w.CR_stage='new' then 'Waiting for Approval' 
                     when w.CR_stage = 'reviewer' then 'Waiting for Review'
                     when w.CR_stage = 'Rejected' then 'Rejected'
                     when w.CR_stage = 'cab' then 'CAB Review'
                     when w.CR_stage = 'planning' then 'Planning Stage'
                     when w.CR_stage = 'bizapproval' then 'Business Approval'
                     when w.CR_stage = 'biz_rejected' then 'Business - Rejected'
                     when w.CR_stage = 'UAT' then 'UAT'
                     when w.CR_stage = 'production' then 'Move to Production'
                     when w.CR_stage = 'Def_UAT_User' then 'Define UAT Users'
                     when w.CR_stage = 'Def_Biz_User' then 'Define Business Users'
                     when w.CR_stage = 'implement' then 'Implementation Stage'
                     when w.CR_stage = 'completion' then 'Completion Stage'
                     else 'Completed' end) as cr_stage_name, 
                     
                    (case when w.CR_stage IS null or w.CR_stage='new' then change_approver 
                     when w.CR_stage = 'reviewer' then  cr_reviewer
                     when w.CR_stage = 'Rejected' then '9999'
                     when w.CR_stage = 'cab' then cr_reviewer
                     when w.CR_stage = 'planning' and ORA_Tech_Required='No' then change_approver
                     when w.CR_stage = 'planning' and ORA_Tech_Required='Yes' then Ora_Tech_Approver
                     when w.CR_stage = 'bizapproval' then change_approver
                      when w.CR_stage = 'UAT' then change_approver
                      when w.CR_stage = 'Def_UAT_User' then change_approver
                      when w.CR_stage = 'Def_Biz_User' then change_approver
                     when w.CR_stage = 'implement' then Implementer_ID
                     when w.CR_stage = 'production' then live_implementer
                     when w.CR_stage = 'completion' then created_tech_id
                     else change_approver end) as cr_technician_id, 
                                          
                     cr_id as cr_type_id, cr_type.cr_type_name as CR_Type_Name
			from Change_Request w
			inner join Requester r on w.REQUESTERID = r.requesterid
			left join StatusDefinition s on w.CR_STATUS = s.STATUSID
			left join PriorityDefinition p on w.PRIORITY = p.PRIORITYID
			left join TechnicianGroupDefinition tgd on w.GROUP_ID = tgd.TECHNICIANGROUPID			
			left join [CategoryDefinition] cat on (cat.[CATEGORYID]=w.CATEGORY)
			left join SubCategoryDefinition subcat on (subcat.SUBCATEGORYID =w.SUBCATEGORY)						
			left join ItemDefinition Item on (Item.ITEMID=w.ITEM)
			left join Requester crby on (convert(varchar,crby.RequesterId)=convert(varchar,w.CREATEDBYID))			
			left join UrgencyDefinition Urdef on (Urdef.URGENCYID=W.URGENCY)
			left join Change_Request_Types cr_type on (cr_type.cr_id=w.cr_category)
			left join ImpactDefinition ImpactDef on (ImpactDef.IMPACTID=w.IMPACT)
			left join Requester appr on w.CHANGE_APPROVER = appr.requesterid	
			left join Technicians Tec on (Tec.TECHNICIANID = w.CHANGE_APPROVER)
			left join dbo.EMPLOYEE_LIST Temp on (Tec.TECHNICIAN_EMPID =Temp.Emp_ID)							
			left join dbo.EMPLOYEE_LIST Cont on (R.Emp_id=Cont.Emp_ID)

GO

-- View: v_Holiday_Master
GO



CREATE View [dbo].[v_Holiday_Master]                  
As                  
   Select * from TimeAttendance..Holiday_Master

GO

-- View: v_Qlk_WorkOrderDetail
GO

CREATE View [dbo].[v_Qlk_WorkOrderDetail]
As
SELECT Convert(date,[CREATEDTIME]) as Created_Date,Count(WORKORDERID) Total_tickets
       FROM [dbo].WorkOrder
group by Convert(date,[CREATEDTIME])

GO

-- View: v_Ramadan_Period
GO



CREATE View [dbo].[v_Ramadan_Period]                  
As                  
   Select * from TimeAttendance..tbl_ramadan_period

GO

-- View: v_WO_Portal
GO



CREATE VIEW [dbo].[v_WO_Portal]
AS
SELECT [WORKORDERID]
      ,[TITLE]
      ,[REQUESTERID]
      ,[REQUESTERNAME]
      ,[REQUESTER_EMAIL]
      ,[REQUESTER_Department]
      ,[REQUESTER_Emp_ID]
      ,[AssignedTo]
      ,[DueDate]
      ,[STATUSNAME]
      ,[CREATEDBYID]
      ,[CREATEDBY_NAME]
      ,[CREATEDTIME]
      ,[PRIORITYNAME]
  FROM [dbo].[v_WorkDetail]

GO

-- View: v_WorkDetail
GO

CREATE VIEW [dbo].[v_WorkDetail]      
AS      
SELECT     w.WORKORDERID, w.TITLE, w.REQUESTERID, r.First_Name + ' ' + r.Last_Name AS REQUESTERNAME,cont.mobile_number AS Requester_Contact_number,       
                      Cont.mobile_number AS Requester_mobile_number, r.Email_Address AS REQUESTER_EMAIL, r.Department AS REQUESTER_Department, '' AS REQUESTER_BU,       
                      r.Emp_ID AS REQUESTER_Emp_ID, Temp.Emp_Name AS AssignedTo, w.DUEBYTIME AS DueDate, (CASE WHEN w.STATUSID IS NULL       
                      THEN 'Unassigned' ELSE s.STATUSNAME END) AS STATUSNAME, w.CREATEDBYID, crby.First_Name + ' ' + crby.Last_Name AS CREATEDBY_NAME,       
                      w.CREATEDTIME, p.PRIORITYNAME, w.Contact_number, w.DESCRIPTION, w.Resolution, w.Attachment, w.REQUESTTYPEID, rtd.NAME AS REQUESTTYPE_NAME,       
                      w.IMPACTID, ISNULL(w.STATUSID, '') AS STATUSID, w.URGENCYID, w.MODEID, Md.MODENAME, w.PRIORITYID, w.ISSUECATEGORYID,       
                      IC.NAME AS ISSUECATEGORYNAME, '' AS Assets, w.SITEID, 
					  (case when isnull(sd.SITENAME,'')='' then Cont.company_name else sd.SITENAME end) as SITENAME, w.CATEGORYID, cat.CATEGORYNAME, w.TECHNICIANGROUPID,       
                      tgd.TECHNICIANGROUPNAME, w.SUBCATEGORYID, subcat.NAME AS SUBCATEGORYNAME, w.TECHNICIANID, w.ITEMID, Item.NAME AS ITEMNAME,       
                      w.ServiceCategoryID, scat.ServiceCategory_name, w.UsersupportlocationID, usl.SITENAME as Usersupport_location_name, w.ProjectID, w.Worklog_hourstaken,       
                      w.Worklog_Minutestaken, w.SLAID, SLA.SLANAME, w.TemplateID, Stemp.TEMPLATENAME, w.Modify_on      
                      ,case WHEN w.IsScalated=0 Then 'N' Else 'Y' End as SLA_Violations      
                      ,dbo.fun_StripHTML(w.On_Hold_Reason) as On_Hold_Reason      
                      ,rs.ResolvedDate      
                      ,Substring(r.Logon_Name,1,CHARINDEX ( '@' , r.Logon_Name,1)-1)  as AD_User      
                      ,TEc.TECHNICIAN_EMPID      
                      ,w.User_survey_rating      
                      ,w.User_survey_comments      
					  ,w.AUTOCLOSETIME      
					  ,isnull(is_waiting_clrfc,0) as is_waiting_clrfc    
FROM         dbo.WorkOrder AS w (nolock)      
					  INNER JOIN dbo.Requester AS r (nolock) ON w.REQUESTERID = r.RequesterId 
					  LEFT OUTER JOIN   dbo.StatusDefinition AS s (nolock) ON w.STATUSID = s.STATUSID 
					  LEFT OUTER JOIN   dbo.PriorityDefinition AS p (nolock) ON w.PRIORITYID = p.PRIORITYID 
					  LEFT OUTER JOIN   dbo.SiteDefinition AS sd (nolock) ON w.SITEID = sd.SITEID 
					  LEFT OUTER JOIN   dbo.TechnicianGroupDefinition AS tgd (nolock) ON w.TECHNICIANGROUPID = tgd.TECHNICIANGROUPID 
					  LEFT OUTER JOIN   dbo.SiteDefinition AS usl (nolock) ON usl.SITEID = w.UsersupportlocationID 
					  LEFT OUTER JOIN   dbo.RequestTypeDefinition AS rtd (nolock) ON rtd.REQUESTTYPEID = w.REQUESTTYPEID 
					  LEFT OUTER JOIN   dbo.ModeDefinition AS Md (nolock) ON Md.MODEID = w.MODEID 
					  LEFT OUTER JOIN   dbo.CategoryDefinition AS cat (nolock) ON cat.CATEGORYID = w.CATEGORYID 
					  LEFT OUTER JOIN   dbo.SubCategoryDefinition AS subcat (nolock) ON subcat.SUBCATEGORYID = w.SUBCATEGORYID 
					  LEFT OUTER JOIN   dbo.Technicians AS Tec (nolock) ON Tec.TECHNICIANID = w.TECHNICIANID 
					  LEFT OUTER JOIN   dbo.EMPLOYEE_LIST AS Temp (nolock) ON Tec.TECHNICIAN_EMPID = Temp.emp_id 
					  LEFT OUTER JOIN   dbo.ItemDefinition AS Item (nolock) ON Item.ITEMID = w.ITEMID 
					  LEFT OUTER JOIN   dbo.Issue_category AS IC (nolock) ON IC.ISSUECATEGORYID = w.ISSUECATEGORYID 
					  LEFT OUTER JOIN   dbo.SLADefinition AS SLA (nolock) ON w.SLAID = SLA.SLAID 
					  LEFT OUTER JOIN   dbo.ServiceCategoryDefinition AS scat (nolock) ON scat.ServiceCategoryID = w.ServiceCategoryID 
					  LEFT OUTER JOIN   dbo.Requester AS crby (nolock) ON crby.RequesterId = w.REQUESTERID 
					  LEFT OUTER JOIN   dbo.Service_TemplateList AS Stemp (nolock) ON Stemp.TEMPLATEID = w.TemplateID 
					  LEFT OUTER JOIN   dbo.EMPLOYEE_LIST AS Cont (nolock) ON r.Emp_ID = Cont.emp_id      
                      left outer join      
      (      
        SELECT [WOID]      
          ,Max([Updated_on]) ResolvedDate      
         FROM [dbo].[WO_update_history] (nolock)      
         where New_nValue='Resolved'      
         group by [WOID]      
      ) as rs on rs.WOID=w.WORKORDERID      
      

--Select top 20 * from dbo.EMPLOYEE_LIST 

--Select top 20 * from Intranet_live.dbo.V_EMPLOYEE_MASTER_SAP


GO

-- View: VW_technicians
GO
CREATE View [dbo].[VW_technicians]  
as  
Select T.TECHNICIAN_EMPID,T.TECHNICIANID,E.Emp_Name,tg.TECHNICIANGROUPID, gd.TECHNICIANGROUPNAME,t.ISDELETED,E.email as Technician_email 
 from technicians T   
  inner join dbo.EMPLOYEE_LIST E on E.emp_id=t.TECHNICIAN_EMPID  
  left join Technician_group_mapping TG on tg.TECHNICIANID=t.TECHNICIANID  
  left join TechnicianGroupDefinition GD on GD.TECHNICIANGROUPID=tg.TECHNICIANGROUPID  

GO

-- ============================================================
-- SECTION 4: intranet_live.dbo.sp_token_redirect
-- ============================================================

-- From database: intranet_live
GO
  
CREATE proc [dbo].[sp_token_redirect] (    
@action varchar(50),    
@tokenid varchar(500),    
@userid varchar(100)=null,    
@userempid varchar(20)=null,    
@username varchar(200)=null,    
@redirecturl varchar(500)=null)    
As    
Begin    
set nocount on    
  
set @tokenid = REPLACE(@tokenid,'token=','')  
    
 if @action='create '    
 begin    
      
  insert into tbl_token_redirect (tokenid,userid,userempid,username,redirecturl,isexpired,create_time)    
  Select @tokenid,@userid,@userempid,@username,@redirecturl,0,GETDATE()    
    
  Select 'created' u_status    
 End    
 if @action='read'    
 begin    
      
  select slno,tokenid,userid,userempid,username,redirecturl,0 isexpired,create_time from tbl_token_redirect     
  where tokenid=@tokenid and isnull(isexpired,0)=0    
      
  Update tbl_token_redirect set isexpired=1 from tbl_token_redirect  where tokenid=@tokenid    
      
 End    
    
End    

GO

