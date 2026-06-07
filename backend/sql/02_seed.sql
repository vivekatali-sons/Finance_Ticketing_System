-- ============================================================
-- TicketingSystem Seed Data
-- Contains: INSERT statements for reference/test data
-- Depends on: schema.sql must be executed first
-- Split from schema_and_seed.sql
-- ============================================================

USE TicketingSystem;
GO


-- Table: AssetTypeMaster (16 rows)
SET IDENTITY_INSERT [dbo].[AssetTypeMaster] ON;
GO
INSERT INTO [dbo].[AssetTypeMaster] ([ID], [AssetType]) VALUES (1, N'All in One');
INSERT INTO [dbo].[AssetTypeMaster] ([ID], [AssetType]) VALUES (2, N'Desktop   ');
INSERT INTO [dbo].[AssetTypeMaster] ([ID], [AssetType]) VALUES (3, N'Monitor   ');
INSERT INTO [dbo].[AssetTypeMaster] ([ID], [AssetType]) VALUES (4, N'Laptop    ');
INSERT INTO [dbo].[AssetTypeMaster] ([ID], [AssetType]) VALUES (5, N'Tablet    ');
INSERT INTO [dbo].[AssetTypeMaster] ([ID], [AssetType]) VALUES (6, N'PC        ');
INSERT INTO [dbo].[AssetTypeMaster] ([ID], [AssetType]) VALUES (7, N'Kiosk     ');
INSERT INTO [dbo].[AssetTypeMaster] ([ID], [AssetType]) VALUES (8, N'PimsTab');
INSERT INTO [dbo].[AssetTypeMaster] ([ID], [AssetType]) VALUES (9, N'WorkStation');
INSERT INTO [dbo].[AssetTypeMaster] ([ID], [AssetType]) VALUES (10, N'Server');
INSERT INTO [dbo].[AssetTypeMaster] ([ID], [AssetType]) VALUES (11, N'TBA');
INSERT INTO [dbo].[AssetTypeMaster] ([ID], [AssetType]) VALUES (12, N'iPad');
INSERT INTO [dbo].[AssetTypeMaster] ([ID], [AssetType]) VALUES (13, N'iPhone');
INSERT INTO [dbo].[AssetTypeMaster] ([ID], [AssetType]) VALUES (14, N'Printer');
INSERT INTO [dbo].[AssetTypeMaster] ([ID], [AssetType]) VALUES (15, N'UPS');
INSERT INTO [dbo].[AssetTypeMaster] ([ID], [AssetType]) VALUES (16, N'TV');
SET IDENTITY_INSERT [dbo].[AssetTypeMaster] OFF;
GO


-- Table: CategoryDefinition (38 rows)
INSERT INTO [dbo].[CategoryDefinition] ([CATEGORYID], [CATEGORYNAME], [CATEGORYDESCRIPTION], [ISDELETED]) VALUES (1, N'Addendum to a Contract
', N'', 0);
INSERT INTO [dbo].[CategoryDefinition] ([CATEGORYID], [CATEGORYNAME], [CATEGORYDESCRIPTION], [ISDELETED]) VALUES (2, N'Assignment of Obligations and Rights
', N'', 0);
INSERT INTO [dbo].[CategoryDefinition] ([CATEGORYID], [CATEGORYNAME], [CATEGORYDESCRIPTION], [ISDELETED]) VALUES (3, N'Collaboration Agreement / Cooperation Agreement
', N'', 0);
INSERT INTO [dbo].[CategoryDefinition] ([CATEGORYID], [CATEGORYNAME], [CATEGORYDESCRIPTION], [ISDELETED]) VALUES (4, N'Commercial Agency/Distributtor/Agency/Contract To Appoint a National Agent Agreement
', N'', 0);
INSERT INTO [dbo].[CategoryDefinition] ([CATEGORYID], [CATEGORYNAME], [CATEGORYDESCRIPTION], [ISDELETED]) VALUES (5, N'Confidentiality and Non-Disclosure Agreement (NDA)', NULL, 0);
INSERT INTO [dbo].[CategoryDefinition] ([CATEGORYID], [CATEGORYNAME], [CATEGORYDESCRIPTION], [ISDELETED]) VALUES (6, N'Consignment Agreement', NULL, 0);
INSERT INTO [dbo].[CategoryDefinition] ([CATEGORYID], [CATEGORYNAME], [CATEGORYDESCRIPTION], [ISDELETED]) VALUES (7, N'Consultancy Agreement', NULL, 0);
INSERT INTO [dbo].[CategoryDefinition] ([CATEGORYID], [CATEGORYNAME], [CATEGORYDESCRIPTION], [ISDELETED]) VALUES (8, N'Design and Build Contract', NULL, 0);
INSERT INTO [dbo].[CategoryDefinition] ([CATEGORYID], [CATEGORYNAME], [CATEGORYDESCRIPTION], [ISDELETED]) VALUES (9, N'Event Sponsorship Agreement', NULL, 0);
INSERT INTO [dbo].[CategoryDefinition] ([CATEGORYID], [CATEGORYNAME], [CATEGORYDESCRIPTION], [ISDELETED]) VALUES (10, N'Final Settlement Agreement', NULL, 0);
INSERT INTO [dbo].[CategoryDefinition] ([CATEGORYID], [CATEGORYNAME], [CATEGORYDESCRIPTION], [ISDELETED]) VALUES (11, N'Finder''s Agreement', NULL, 0);
INSERT INTO [dbo].[CategoryDefinition] ([CATEGORYID], [CATEGORYNAME], [CATEGORYDESCRIPTION], [ISDELETED]) VALUES (12, N'Fit-Out Works Contract', NULL, 0);
INSERT INTO [dbo].[CategoryDefinition] ([CATEGORYID], [CATEGORYNAME], [CATEGORYDESCRIPTION], [ISDELETED]) VALUES (13, N'General', NULL, 0);
INSERT INTO [dbo].[CategoryDefinition] ([CATEGORYID], [CATEGORYNAME], [CATEGORYDESCRIPTION], [ISDELETED]) VALUES (14, N'Joint Venture Agreement (JV)', NULL, 0);
INSERT INTO [dbo].[CategoryDefinition] ([CATEGORYID], [CATEGORYNAME], [CATEGORYDESCRIPTION], [ISDELETED]) VALUES (15, N'License to Operate Agreement', NULL, 0);
INSERT INTO [dbo].[CategoryDefinition] ([CATEGORYID], [CATEGORYNAME], [CATEGORYDESCRIPTION], [ISDELETED]) VALUES (16, N'Manpower Supply Agreement', NULL, 0);
INSERT INTO [dbo].[CategoryDefinition] ([CATEGORYID], [CATEGORYNAME], [CATEGORYDESCRIPTION], [ISDELETED]) VALUES (17, N'Memorandam of Agreement (MOA)', NULL, 0);
INSERT INTO [dbo].[CategoryDefinition] ([CATEGORYID], [CATEGORYNAME], [CATEGORYDESCRIPTION], [ISDELETED]) VALUES (18, N'Memorandum of Undertanding (MOU)', NULL, 0);
INSERT INTO [dbo].[CategoryDefinition] ([CATEGORYID], [CATEGORYNAME], [CATEGORYDESCRIPTION], [ISDELETED]) VALUES (19, N'Partnership Agreement', NULL, 0);
INSERT INTO [dbo].[CategoryDefinition] ([CATEGORYID], [CATEGORYNAME], [CATEGORYDESCRIPTION], [ISDELETED]) VALUES (20, N'Pre-Bid Collaboration Agreement', NULL, 0);
INSERT INTO [dbo].[CategoryDefinition] ([CATEGORYID], [CATEGORYNAME], [CATEGORYDESCRIPTION], [ISDELETED]) VALUES (21, N'Purchase Order', NULL, 0);
INSERT INTO [dbo].[CategoryDefinition] ([CATEGORYID], [CATEGORYNAME], [CATEGORYDESCRIPTION], [ISDELETED]) VALUES (22, N'Referral Agreement', NULL, 0);
INSERT INTO [dbo].[CategoryDefinition] ([CATEGORYID], [CATEGORYNAME], [CATEGORYDESCRIPTION], [ISDELETED]) VALUES (23, N'Repair Service Agreement', NULL, 0);
INSERT INTO [dbo].[CategoryDefinition] ([CATEGORYID], [CATEGORYNAME], [CATEGORYDESCRIPTION], [ISDELETED]) VALUES (24, N'Representation Agreement', NULL, 0);
INSERT INTO [dbo].[CategoryDefinition] ([CATEGORYID], [CATEGORYNAME], [CATEGORYDESCRIPTION], [ISDELETED]) VALUES (25, N'Sale and Purchase Agreement', NULL, 0);
INSERT INTO [dbo].[CategoryDefinition] ([CATEGORYID], [CATEGORYNAME], [CATEGORYDESCRIPTION], [ISDELETED]) VALUES (26, N'Sales Contract / Purchase of Goods Contract', NULL, 0);
INSERT INTO [dbo].[CategoryDefinition] ([CATEGORYID], [CATEGORYNAME], [CATEGORYDESCRIPTION], [ISDELETED]) VALUES (27, N'Service Agreement', NULL, 0);
INSERT INTO [dbo].[CategoryDefinition] ([CATEGORYID], [CATEGORYNAME], [CATEGORYDESCRIPTION], [ISDELETED]) VALUES (28, N'Shipbuilding Contract', NULL, 0);
INSERT INTO [dbo].[CategoryDefinition] ([CATEGORYID], [CATEGORYNAME], [CATEGORYDESCRIPTION], [ISDELETED]) VALUES (29, N'Subcontract Agreement - Extensive Form', NULL, 0);
INSERT INTO [dbo].[CategoryDefinition] ([CATEGORYID], [CATEGORYNAME], [CATEGORYDESCRIPTION], [ISDELETED]) VALUES (30, N'Subcontract Agreement - Short Form', NULL, 0);
INSERT INTO [dbo].[CategoryDefinition] ([CATEGORYID], [CATEGORYNAME], [CATEGORYDESCRIPTION], [ISDELETED]) VALUES (31, N'Supply and Installation Works Contract', NULL, 0);
INSERT INTO [dbo].[CategoryDefinition] ([CATEGORYID], [CATEGORYNAME], [CATEGORYDESCRIPTION], [ISDELETED]) VALUES (32, N'Supply Contract', NULL, 0);
INSERT INTO [dbo].[CategoryDefinition] ([CATEGORYID], [CATEGORYNAME], [CATEGORYDESCRIPTION], [ISDELETED]) VALUES (33, N'Tenancy Contract / Rental Agreement / Lease Contract', NULL, 0);
INSERT INTO [dbo].[CategoryDefinition] ([CATEGORYID], [CATEGORYNAME], [CATEGORYDESCRIPTION], [ISDELETED]) VALUES (34, N'Terms of Engagement / Terms of Business', NULL, 0);
INSERT INTO [dbo].[CategoryDefinition] ([CATEGORYID], [CATEGORYNAME], [CATEGORYDESCRIPTION], [ISDELETED]) VALUES (35, N'Fund Investment', NULL, 0);
INSERT INTO [dbo].[CategoryDefinition] ([CATEGORYID], [CATEGORYNAME], [CATEGORYDESCRIPTION], [ISDELETED]) VALUES (36, N'Novation Agreement', NULL, 0);
INSERT INTO [dbo].[CategoryDefinition] ([CATEGORYID], [CATEGORYNAME], [CATEGORYDESCRIPTION], [ISDELETED]) VALUES (37, N'Credit Facility', NULL, 0);
INSERT INTO [dbo].[CategoryDefinition] ([CATEGORYID], [CATEGORYNAME], [CATEGORYDESCRIPTION], [ISDELETED]) VALUES (38, N'Tender Agreement', NULL, 0);

-- Table: Change_Request_Types (7 rows)
SET IDENTITY_INSERT [dbo].[Change_Request_Types] ON;
GO
INSERT INTO [dbo].[Change_Request_Types] ([cr_id], [cr_type_name], [is_active]) VALUES (1, N'Report Modification', 1);
INSERT INTO [dbo].[Change_Request_Types] ([cr_id], [cr_type_name], [is_active]) VALUES (2, N'Process Change', 1);
INSERT INTO [dbo].[Change_Request_Types] ([cr_id], [cr_type_name], [is_active]) VALUES (3, N'Workflow Modification', 1);
INSERT INTO [dbo].[Change_Request_Types] ([cr_id], [cr_type_name], [is_active]) VALUES (4, N'New Requirement', 1);
INSERT INTO [dbo].[Change_Request_Types] ([cr_id], [cr_type_name], [is_active]) VALUES (5, N'New Report', 1);
INSERT INTO [dbo].[Change_Request_Types] ([cr_id], [cr_type_name], [is_active]) VALUES (6, N'New Form', 1);
INSERT INTO [dbo].[Change_Request_Types] ([cr_id], [cr_type_name], [is_active]) VALUES (7, N'Form Changes', 1);
SET IDENTITY_INSERT [dbo].[Change_Request_Types] OFF;
GO

-- Table: ContractStatus (4 rows)
SET IDENTITY_INSERT [dbo].[ContractStatus] ON;
GO
INSERT INTO [dbo].[ContractStatus] ([ID], [Status]) VALUES (1, N'Active');
INSERT INTO [dbo].[ContractStatus] ([ID], [Status]) VALUES (2, N'Expired');
INSERT INTO [dbo].[ContractStatus] ([ID], [Status]) VALUES (3, N'Renewal Initiated');
INSERT INTO [dbo].[ContractStatus] ([ID], [Status]) VALUES (4, N'Under Progress');
SET IDENTITY_INSERT [dbo].[ContractStatus] OFF;
GO

-- Table: Issue_category (4 rows)
SET IDENTITY_INSERT [dbo].[Issue_category] ON;
GO
INSERT INTO [dbo].[Issue_category] ([ISSUECATEGORYID], [NAME], [order_by], [ISDELETED]) VALUES (1, N'New Contract', 1, 0);
INSERT INTO [dbo].[Issue_category] ([ISSUECATEGORYID], [NAME], [order_by], [ISDELETED]) VALUES (2, N'Contract Review', 2, 0);
INSERT INTO [dbo].[Issue_category] ([ISSUECATEGORYID], [NAME], [order_by], [ISDELETED]) VALUES (3, N'Document Review', 3, 0);
INSERT INTO [dbo].[Issue_category] ([ISSUECATEGORYID], [NAME], [order_by], [ISDELETED]) VALUES (4, N'Litigation', 4, 0);
SET IDENTITY_INSERT [dbo].[Issue_category] OFF;
GO

-- Table: Permission (14 rows)
SET IDENTITY_INSERT [dbo].[Permission] ON;
GO
INSERT INTO [dbo].[Permission] ([PermissionId], [PermissionKey], [Module], [DisplayName], [DisplayOrder]) VALUES (1, N'tickets.create', N'Tickets', N'Create new tickets', 1);
INSERT INTO [dbo].[Permission] ([PermissionId], [PermissionKey], [Module], [DisplayName], [DisplayOrder]) VALUES (2, N'tickets.edit', N'Tickets', N'Edit ticket details', 2);
INSERT INTO [dbo].[Permission] ([PermissionId], [PermissionKey], [Module], [DisplayName], [DisplayOrder]) VALUES (3, N'tickets.change_status', N'Tickets', N'Change ticket status', 3);
INSERT INTO [dbo].[Permission] ([PermissionId], [PermissionKey], [Module], [DisplayName], [DisplayOrder]) VALUES (4, N'tickets.add_resolution', N'Tickets', N'Add resolution', 4);
INSERT INTO [dbo].[Permission] ([PermissionId], [PermissionKey], [Module], [DisplayName], [DisplayOrder]) VALUES (5, N'tickets.send_approval', N'Tickets', N'Send for approval', 5);
INSERT INTO [dbo].[Permission] ([PermissionId], [PermissionKey], [Module], [DisplayName], [DisplayOrder]) VALUES (6, N'sla.view', N'SLA Management', N'View SLA page', 10);
INSERT INTO [dbo].[Permission] ([PermissionId], [PermissionKey], [Module], [DisplayName], [DisplayOrder]) VALUES (7, N'sla.manage', N'SLA Management', N'Create/Edit/Delete SLA', 11);
INSERT INTO [dbo].[Permission] ([PermissionId], [PermissionKey], [Module], [DisplayName], [DisplayOrder]) VALUES (8, N'holidays.view', N'Holidays', N'View holidays page', 20);
INSERT INTO [dbo].[Permission] ([PermissionId], [PermissionKey], [Module], [DisplayName], [DisplayOrder]) VALUES (9, N'holidays.manage', N'Holidays', N'Create/Edit/Delete holidays', 21);
INSERT INTO [dbo].[Permission] ([PermissionId], [PermissionKey], [Module], [DisplayName], [DisplayOrder]) VALUES (10, N'users.view', N'User Management', N'View users list', 30);
INSERT INTO [dbo].[Permission] ([PermissionId], [PermissionKey], [Module], [DisplayName], [DisplayOrder]) VALUES (11, N'users.manage', N'User Management', N'Create/Edit/Activate users', 31);
INSERT INTO [dbo].[Permission] ([PermissionId], [PermissionKey], [Module], [DisplayName], [DisplayOrder]) VALUES (12, N'users.reset_password', N'User Management', N'Reset user passwords', 32);
INSERT INTO [dbo].[Permission] ([PermissionId], [PermissionKey], [Module], [DisplayName], [DisplayOrder]) VALUES (13, N'roles.view', N'User Management', N'View roles', 33);
INSERT INTO [dbo].[Permission] ([PermissionId], [PermissionKey], [Module], [DisplayName], [DisplayOrder]) VALUES (14, N'roles.manage', N'User Management', N'Create/Edit/Delete roles', 34);
SET IDENTITY_INSERT [dbo].[Permission] OFF;
GO

-- Table: PriorityDefinition (4 rows)
INSERT INTO [dbo].[PriorityDefinition] ([PRIORITYID], [PRIORITYNAME], [PRIORITYCOLOR], [PRIORITYORDER], [PRIORITYDESCRIPTION], [ISDELETED]) VALUES (1, N'1. High', N'#ff0000', 4, N'Affects Business', 0);
INSERT INTO [dbo].[PriorityDefinition] ([PRIORITYID], [PRIORITYNAME], [PRIORITYCOLOR], [PRIORITYORDER], [PRIORITYDESCRIPTION], [ISDELETED]) VALUES (2, N'2. Medium', N'#ff6600', 3, N'Affects Service', 0);
INSERT INTO [dbo].[PriorityDefinition] ([PRIORITYID], [PRIORITYNAME], [PRIORITYCOLOR], [PRIORITYORDER], [PRIORITYDESCRIPTION], [ISDELETED]) VALUES (3, N'3. Normal', N'#006600', 2, N'Degradation in service', 0);
INSERT INTO [dbo].[PriorityDefinition] ([PRIORITYID], [PRIORITYNAME], [PRIORITYCOLOR], [PRIORITYORDER], [PRIORITYDESCRIPTION], [ISDELETED]) VALUES (4, N'4. Low', N'#666666', 1, N'Affects Individual', 0);

-- Table: RequestTypeDefinition (1 rows)
INSERT INTO [dbo].[RequestTypeDefinition] ([REQUESTTYPEID], [NAME], [DESCRIPTION], [ISDELETED]) VALUES (301, N'Service Request', N'Request for New Service', 0);

-- Table: RoleDefinition (5 rows)
SET IDENTITY_INSERT [dbo].[RoleDefinition] ON;
GO
INSERT INTO [dbo].[RoleDefinition] ([RoleId], [RoleName], [Description], [IsActive], [CreatedDate], [TicketScope]) VALUES (1, N'Admin', N'System Administrator with full access', 1, '2026-02-07 11:39:07.853', N'all');
INSERT INTO [dbo].[RoleDefinition] ([RoleId], [RoleName], [Description], [IsActive], [CreatedDate], [TicketScope]) VALUES (2, N'User', N'Standard user with basic access', 1, '2026-02-07 11:39:07.853', N'own');
INSERT INTO [dbo].[RoleDefinition] ([RoleId], [RoleName], [Description], [IsActive], [CreatedDate], [TicketScope]) VALUES (3, N'Manager', N'Manager with elevated permissions', 1, '2026-02-07 11:39:07.853', N'all');
INSERT INTO [dbo].[RoleDefinition] ([RoleId], [RoleName], [Description], [IsActive], [CreatedDate], [TicketScope]) VALUES (4, N'Consultant', N'Support technician', 1, '2026-02-07 11:39:07.853', N'all');
INSERT INTO [dbo].[RoleDefinition] ([RoleId], [RoleName], [Description], [IsActive], [CreatedDate], [TicketScope]) VALUES (5, N'BPO', N'Role Created For Sigma Team', 1, '2026-02-13 07:24:11.600', N'all');
SET IDENTITY_INSERT [dbo].[RoleDefinition] OFF;
GO

-- Table: RolePermission (32 rows)
INSERT INTO [dbo].[RolePermission] ([RoleId], [PermissionId]) VALUES (1, 1);
INSERT INTO [dbo].[RolePermission] ([RoleId], [PermissionId]) VALUES (1, 2);
INSERT INTO [dbo].[RolePermission] ([RoleId], [PermissionId]) VALUES (1, 3);
INSERT INTO [dbo].[RolePermission] ([RoleId], [PermissionId]) VALUES (1, 4);
INSERT INTO [dbo].[RolePermission] ([RoleId], [PermissionId]) VALUES (1, 5);
INSERT INTO [dbo].[RolePermission] ([RoleId], [PermissionId]) VALUES (1, 6);
INSERT INTO [dbo].[RolePermission] ([RoleId], [PermissionId]) VALUES (1, 7);
INSERT INTO [dbo].[RolePermission] ([RoleId], [PermissionId]) VALUES (1, 8);
INSERT INTO [dbo].[RolePermission] ([RoleId], [PermissionId]) VALUES (1, 9);
INSERT INTO [dbo].[RolePermission] ([RoleId], [PermissionId]) VALUES (1, 10);
INSERT INTO [dbo].[RolePermission] ([RoleId], [PermissionId]) VALUES (1, 11);
INSERT INTO [dbo].[RolePermission] ([RoleId], [PermissionId]) VALUES (1, 12);
INSERT INTO [dbo].[RolePermission] ([RoleId], [PermissionId]) VALUES (1, 13);
INSERT INTO [dbo].[RolePermission] ([RoleId], [PermissionId]) VALUES (1, 14);
INSERT INTO [dbo].[RolePermission] ([RoleId], [PermissionId]) VALUES (2, 1);
INSERT INTO [dbo].[RolePermission] ([RoleId], [PermissionId]) VALUES (3, 1);
INSERT INTO [dbo].[RolePermission] ([RoleId], [PermissionId]) VALUES (3, 2);
INSERT INTO [dbo].[RolePermission] ([RoleId], [PermissionId]) VALUES (3, 3);
INSERT INTO [dbo].[RolePermission] ([RoleId], [PermissionId]) VALUES (3, 4);
INSERT INTO [dbo].[RolePermission] ([RoleId], [PermissionId]) VALUES (3, 5);
INSERT INTO [dbo].[RolePermission] ([RoleId], [PermissionId]) VALUES (3, 6);
INSERT INTO [dbo].[RolePermission] ([RoleId], [PermissionId]) VALUES (3, 7);
INSERT INTO [dbo].[RolePermission] ([RoleId], [PermissionId]) VALUES (4, 1);
INSERT INTO [dbo].[RolePermission] ([RoleId], [PermissionId]) VALUES (4, 2);
INSERT INTO [dbo].[RolePermission] ([RoleId], [PermissionId]) VALUES (4, 3);
INSERT INTO [dbo].[RolePermission] ([RoleId], [PermissionId]) VALUES (4, 4);
INSERT INTO [dbo].[RolePermission] ([RoleId], [PermissionId]) VALUES (4, 5);
INSERT INTO [dbo].[RolePermission] ([RoleId], [PermissionId]) VALUES (5, 1);
INSERT INTO [dbo].[RolePermission] ([RoleId], [PermissionId]) VALUES (5, 2);
INSERT INTO [dbo].[RolePermission] ([RoleId], [PermissionId]) VALUES (5, 3);
INSERT INTO [dbo].[RolePermission] ([RoleId], [PermissionId]) VALUES (5, 4);
INSERT INTO [dbo].[RolePermission] ([RoleId], [PermissionId]) VALUES (5, 5);

-- Table: SD_users_menu_access (148 rows)
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'azaman', 1);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'azaman', 2);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'azaman', 3);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'azaman', 4);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'azaman', 8);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'azaman', 9);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'azaman', 12);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'azaman', 13);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'azaman', 14);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'azaman', 15);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'basel.hammami', 1);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'basel.hammami', 2);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'basel.hammami', 3);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'basel.hammami', 4);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'basel.hammami', 8);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'basel.hammami', 9);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'basel.hammami', 13);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'basel.hammami', 15);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'Basel.hammami@ali-sons.com', 16);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'ladydayane.barake', 1);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'ladydayane.barake', 2);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'ladydayane.barake', 3);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'ladydayane.barake', 4);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'ladydayane.barake', 8);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'ladydayane.barake', 9);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'ladydayane.barake', 13);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'ladydayane.barake', 15);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'maissa.dasilva', 1);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'maissa.dasilva', 2);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'maissa.dasilva', 3);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'maissa.dasilva', 4);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'maissa.dasilva', 8);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'maissa.dasilva', 9);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'maissa.dasilva', 13);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'maissa.dasilva', 15);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'maissa.dasilva', 16);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'masa.mardini', 1);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'masa.mardini', 2);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'masa.mardini', 3);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'masa.mardini', 4);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'masa.mardini', 8);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'masa.mardini', 9);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'masa.mardini', 13);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'masa.mardini', 15);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'masa.mardini@ali-sons.com', 16);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'meera.alkhatib', 1);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'muhammad.usman', 1);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'muhammad.usman', 2);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'muhammad.usman', 3);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'muhammad.usman', 4);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'muhammad.usman', 8);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'muhammad.usman', 9);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'muhammad.usman', 12);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'muhammad.usman', 13);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'muhammad.usman', 14);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'muhammad.usman', 15);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'muhammad.usman', 16);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'myrna.sandid', 1);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'myrna.sandid', 2);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'myrna.sandid', 3);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'myrna.sandid', 4);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'myrna.sandid', 8);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'myrna.sandid', 9);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'myrna.sandid', 13);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'myrna.sandid', 15);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'myrna.sandid', 16);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'nitya.tiwari', 1);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'nitya.tiwari', 2);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'nitya.tiwari', 3);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'nitya.tiwari', 4);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'nitya.tiwari', 8);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'nitya.tiwari', 9);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'nitya.tiwari', 13);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'nitya.tiwari', 15);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'nitya.tiwari@ali-sons.com', 16);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'noha.nassar', 1);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'noha.nassar', 2);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'noha.nassar', 3);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'noha.nassar', 4);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'noha.nassar', 8);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'noha.nassar', 9);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'noha.nassar', 13);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'noha.nassar', 15);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'noha.nassar', 16);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'sathish.kumar', 1);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'sathish.kumar', 2);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'sathish.kumar', 3);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'sathish.kumar', 4);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'sathish.kumar', 8);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'sathish.kumar', 9);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'sathish.kumar', 12);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'sathish.kumar', 13);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'sathish.kumar', 14);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'sathish.kumar', 15);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'sathish.kumar', 16);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'selvarengan.s', 1);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'selvarengan.s', 2);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'selvarengan.s', 3);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'selvarengan.s', 4);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'selvarengan.s', 8);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'selvarengan.s', 9);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'selvarengan.s', 12);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'selvarengan.s', 13);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'selvarengan.s', 14);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'selvarengan.s', 15);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'selvarengan.s', 16);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'shames', 1);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'shames', 2);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'shames', 3);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'shames', 4);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'shames', 8);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'shames', 9);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'shames', 12);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'shames', 13);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'shames', 14);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'shames', 15);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'shames', 16);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'sohail.iqbal', 1);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'sohail.iqbal', 2);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'sohail.iqbal', 3);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'sohail.iqbal', 4);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'sohail.iqbal', 8);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'sohail.iqbal', 9);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'sohail.iqbal', 12);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'sohail.iqbal', 13);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'sohail.iqbal', 14);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'sohail.iqbal', 15);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'sohail.iqbal', 16);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'talal.sharief', 1);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'talal.sharief', 2);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'talal.sharief', 3);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'talal.sharief', 4);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'talal.sharief', 8);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'talal.sharief', 9);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'talal.sharief', 12);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'talal.sharief', 13);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'talal.sharief', 14);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'talal.sharief', 15);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'talal.sharief', 16);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'taufeekTLC', 1);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'taufeekTLC', 2);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'taufeekTLC', 3);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'taufeekTLC', 4);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'taufeekTLC', 8);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'taufeekTLC', 9);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'taufeekTLC', 13);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'taufeekTLC', 15);
INSERT INTO [dbo].[SD_users_menu_access] ([u_id], [menu_id]) VALUES (N'taufeekTLC', 16);

-- Table: ServiceCategoryDefinition (34 rows)
SET IDENTITY_INSERT [dbo].[ServiceCategoryDefinition] ON;
GO
INSERT INTO [dbo].[ServiceCategoryDefinition] ([ServiceCategoryID], [ServiceCategory_name], [ORDER_BY], [ISDELETED]) VALUES (1, N'Addendum to a Contract
', 1, 0);
INSERT INTO [dbo].[ServiceCategoryDefinition] ([ServiceCategoryID], [ServiceCategory_name], [ORDER_BY], [ISDELETED]) VALUES (2, N'Assignment of Obligations and Rights', 2, 0);
INSERT INTO [dbo].[ServiceCategoryDefinition] ([ServiceCategoryID], [ServiceCategory_name], [ORDER_BY], [ISDELETED]) VALUES (3, N'Collaboration Agreement / Cooperation Agreement', 3, 0);
INSERT INTO [dbo].[ServiceCategoryDefinition] ([ServiceCategoryID], [ServiceCategory_name], [ORDER_BY], [ISDELETED]) VALUES (4, N'Commercial Agency/Distributtor/Agency/Contract To Appoint a National Agent Agreement', 4, 0);
INSERT INTO [dbo].[ServiceCategoryDefinition] ([ServiceCategoryID], [ServiceCategory_name], [ORDER_BY], [ISDELETED]) VALUES (5, N'Confidentiality and Non-Disclosure Agreement (NDA)', 5, 0);
INSERT INTO [dbo].[ServiceCategoryDefinition] ([ServiceCategoryID], [ServiceCategory_name], [ORDER_BY], [ISDELETED]) VALUES (6, N'Consignment Agreement', 6, 0);
INSERT INTO [dbo].[ServiceCategoryDefinition] ([ServiceCategoryID], [ServiceCategory_name], [ORDER_BY], [ISDELETED]) VALUES (7, N'Consultancy Agreement', 7, 0);
INSERT INTO [dbo].[ServiceCategoryDefinition] ([ServiceCategoryID], [ServiceCategory_name], [ORDER_BY], [ISDELETED]) VALUES (8, N'Design and Build Contract', 8, 0);
INSERT INTO [dbo].[ServiceCategoryDefinition] ([ServiceCategoryID], [ServiceCategory_name], [ORDER_BY], [ISDELETED]) VALUES (9, N'Event Sponsorship Agreement
', 9, 0);
INSERT INTO [dbo].[ServiceCategoryDefinition] ([ServiceCategoryID], [ServiceCategory_name], [ORDER_BY], [ISDELETED]) VALUES (10, N'Final Settlement Agreement
', 10, 0);
INSERT INTO [dbo].[ServiceCategoryDefinition] ([ServiceCategoryID], [ServiceCategory_name], [ORDER_BY], [ISDELETED]) VALUES (11, N'Finders Agreement
', 11, 0);
INSERT INTO [dbo].[ServiceCategoryDefinition] ([ServiceCategoryID], [ServiceCategory_name], [ORDER_BY], [ISDELETED]) VALUES (12, N'Fit-Out Works Contract
', 12, 0);
INSERT INTO [dbo].[ServiceCategoryDefinition] ([ServiceCategoryID], [ServiceCategory_name], [ORDER_BY], [ISDELETED]) VALUES (13, N'General
', 13, 0);
INSERT INTO [dbo].[ServiceCategoryDefinition] ([ServiceCategoryID], [ServiceCategory_name], [ORDER_BY], [ISDELETED]) VALUES (14, N'Joint Venture Agreement (JV)
', 14, 0);
INSERT INTO [dbo].[ServiceCategoryDefinition] ([ServiceCategoryID], [ServiceCategory_name], [ORDER_BY], [ISDELETED]) VALUES (15, N'License to Operate Agreement
', 15, 0);
INSERT INTO [dbo].[ServiceCategoryDefinition] ([ServiceCategoryID], [ServiceCategory_name], [ORDER_BY], [ISDELETED]) VALUES (16, N'Manpower Supply Agreement
', 16, 0);
INSERT INTO [dbo].[ServiceCategoryDefinition] ([ServiceCategoryID], [ServiceCategory_name], [ORDER_BY], [ISDELETED]) VALUES (17, N'Memorandam of Agreement (MOA)
', 17, 0);
INSERT INTO [dbo].[ServiceCategoryDefinition] ([ServiceCategoryID], [ServiceCategory_name], [ORDER_BY], [ISDELETED]) VALUES (18, N'Memorandum of Undertanding (MOU)
', 18, 0);
INSERT INTO [dbo].[ServiceCategoryDefinition] ([ServiceCategoryID], [ServiceCategory_name], [ORDER_BY], [ISDELETED]) VALUES (19, N'Partnership Agreement
', 19, 0);
INSERT INTO [dbo].[ServiceCategoryDefinition] ([ServiceCategoryID], [ServiceCategory_name], [ORDER_BY], [ISDELETED]) VALUES (20, N'Pre-Bid Collaboration Agreement
', 20, 0);
INSERT INTO [dbo].[ServiceCategoryDefinition] ([ServiceCategoryID], [ServiceCategory_name], [ORDER_BY], [ISDELETED]) VALUES (21, N'Purchase Order
', 21, 0);
INSERT INTO [dbo].[ServiceCategoryDefinition] ([ServiceCategoryID], [ServiceCategory_name], [ORDER_BY], [ISDELETED]) VALUES (22, N'Referral Agreement
', 22, 0);
INSERT INTO [dbo].[ServiceCategoryDefinition] ([ServiceCategoryID], [ServiceCategory_name], [ORDER_BY], [ISDELETED]) VALUES (23, N'Repair Service Agreement
', 23, 0);
INSERT INTO [dbo].[ServiceCategoryDefinition] ([ServiceCategoryID], [ServiceCategory_name], [ORDER_BY], [ISDELETED]) VALUES (24, N'Representation Agreement
', 24, 0);
INSERT INTO [dbo].[ServiceCategoryDefinition] ([ServiceCategoryID], [ServiceCategory_name], [ORDER_BY], [ISDELETED]) VALUES (25, N'Sale and Purchase Agreement
', 25, 0);
INSERT INTO [dbo].[ServiceCategoryDefinition] ([ServiceCategoryID], [ServiceCategory_name], [ORDER_BY], [ISDELETED]) VALUES (26, N'Sales Contract / Purchase of Goods Contract
', 26, 0);
INSERT INTO [dbo].[ServiceCategoryDefinition] ([ServiceCategoryID], [ServiceCategory_name], [ORDER_BY], [ISDELETED]) VALUES (27, N'Service Agreement
', 27, 0);
INSERT INTO [dbo].[ServiceCategoryDefinition] ([ServiceCategoryID], [ServiceCategory_name], [ORDER_BY], [ISDELETED]) VALUES (28, N'Shipbuilding Contract
', 28, 0);
INSERT INTO [dbo].[ServiceCategoryDefinition] ([ServiceCategoryID], [ServiceCategory_name], [ORDER_BY], [ISDELETED]) VALUES (29, N'Subcontract Agreement - Extensive Form
', 29, 0);
INSERT INTO [dbo].[ServiceCategoryDefinition] ([ServiceCategoryID], [ServiceCategory_name], [ORDER_BY], [ISDELETED]) VALUES (30, N'Subcontract Agreement - Short Form
', 30, 0);
INSERT INTO [dbo].[ServiceCategoryDefinition] ([ServiceCategoryID], [ServiceCategory_name], [ORDER_BY], [ISDELETED]) VALUES (31, N'Supply and Installation Works Contract
', 31, 0);
INSERT INTO [dbo].[ServiceCategoryDefinition] ([ServiceCategoryID], [ServiceCategory_name], [ORDER_BY], [ISDELETED]) VALUES (32, N'Supply Contract
', 32, 0);
INSERT INTO [dbo].[ServiceCategoryDefinition] ([ServiceCategoryID], [ServiceCategory_name], [ORDER_BY], [ISDELETED]) VALUES (33, N'Tenancy Contract / Rental Agreement / Lease Contract
', 33, 0);
INSERT INTO [dbo].[ServiceCategoryDefinition] ([ServiceCategoryID], [ServiceCategory_name], [ORDER_BY], [ISDELETED]) VALUES (34, N'Terms of Engagement / Terms of Business
', 34, 0);
SET IDENTITY_INSERT [dbo].[ServiceCategoryDefinition] OFF;
GO

-- Table: StatusDefinition (6 rows)
INSERT INTO [dbo].[StatusDefinition] ([STATUSID], [STATUSNAME], [ISPENDING], [STATUSSTOPCLOCK], [STATUSDESCRIPTION], [ISDELETED], [STATUSCOLOR]) VALUES (1, N'In Progress', 1, 0, N'Request Pending', 0, N'#0066ff');
INSERT INTO [dbo].[StatusDefinition] ([STATUSID], [STATUSNAME], [ISPENDING], [STATUSSTOPCLOCK], [STATUSDESCRIPTION], [ISDELETED], [STATUSCOLOR]) VALUES (2, N'Onhold', 1, 1, N'Request Onhold', 0, N'#ff0000');
INSERT INTO [dbo].[StatusDefinition] ([STATUSID], [STATUSNAME], [ISPENDING], [STATUSSTOPCLOCK], [STATUSDESCRIPTION], [ISDELETED], [STATUSCOLOR]) VALUES (3, N'Completed', 0, 0, N'Request Completed', 0, N'#006600');
INSERT INTO [dbo].[StatusDefinition] ([STATUSID], [STATUSNAME], [ISPENDING], [STATUSSTOPCLOCK], [STATUSDESCRIPTION], [ISDELETED], [STATUSCOLOR]) VALUES (4, N'Resolved', 0, 1, N'Request Resolved, waiting for approval by Requester', 0, N'#00ff66');
INSERT INTO [dbo].[StatusDefinition] ([STATUSID], [STATUSNAME], [ISPENDING], [STATUSSTOPCLOCK], [STATUSDESCRIPTION], [ISDELETED], [STATUSCOLOR]) VALUES (301, N'Assigned', 1, 0, N'', 1, N'');
INSERT INTO [dbo].[StatusDefinition] ([STATUSID], [STATUSNAME], [ISPENDING], [STATUSSTOPCLOCK], [STATUSDESCRIPTION], [ISDELETED], [STATUSCOLOR]) VALUES (602, N'Cancelled', 0, 0, N'Request which are cancelled.', 0, N'#990000');

-- Table: StatusMaster (6 rows)
SET IDENTITY_INSERT [dbo].[StatusMaster] ON;
GO
INSERT INTO [dbo].[StatusMaster] ([ID], [AssetStatus]) VALUES (2, N'Stock');
INSERT INTO [dbo].[StatusMaster] ([ID], [AssetStatus]) VALUES (3, N'In Use');
INSERT INTO [dbo].[StatusMaster] ([ID], [AssetStatus]) VALUES (4, N'Scrap');
INSERT INTO [dbo].[StatusMaster] ([ID], [AssetStatus]) VALUES (5, N'Temp');
INSERT INTO [dbo].[StatusMaster] ([ID], [AssetStatus]) VALUES (6, N'Disposed');
INSERT INTO [dbo].[StatusMaster] ([ID], [AssetStatus]) VALUES (7, N'Under Repair');
SET IDENTITY_INSERT [dbo].[StatusMaster] OFF;
GO

-- Table: StatusReasonDefinition (12 rows)
SET IDENTITY_INSERT [dbo].[StatusReasonDefinition] ON;
GO
INSERT INTO [dbo].[StatusReasonDefinition] ([Id], [StatusId], [ReasonText], [DisplayOrder], [IsActive], [CreatedDate]) VALUES (13, 2, N'Waiting for Customer Response', 1, 1, '2026-02-07 01:41:12.770');
INSERT INTO [dbo].[StatusReasonDefinition] ([Id], [StatusId], [ReasonText], [DisplayOrder], [IsActive], [CreatedDate]) VALUES (14, 2, N'Pending Vendor Action', 2, 1, '2026-02-07 01:41:12.770');
INSERT INTO [dbo].[StatusReasonDefinition] ([Id], [StatusId], [ReasonText], [DisplayOrder], [IsActive], [CreatedDate]) VALUES (15, 2, N'Resource Unavailable', 3, 1, '2026-02-07 01:41:12.770');
INSERT INTO [dbo].[StatusReasonDefinition] ([Id], [StatusId], [ReasonText], [DisplayOrder], [IsActive], [CreatedDate]) VALUES (16, 2, N'Budget Approval Pending', 4, 1, '2026-02-07 01:41:12.770');
INSERT INTO [dbo].[StatusReasonDefinition] ([Id], [StatusId], [ReasonText], [DisplayOrder], [IsActive], [CreatedDate]) VALUES (17, 2, N'Awaiting Parts/Materials', 5, 1, '2026-02-07 01:41:12.770');
INSERT INTO [dbo].[StatusReasonDefinition] ([Id], [StatusId], [ReasonText], [DisplayOrder], [IsActive], [CreatedDate]) VALUES (18, 2, N'Scheduled for Later', 6, 1, '2026-02-07 01:41:12.770');
INSERT INTO [dbo].[StatusReasonDefinition] ([Id], [StatusId], [ReasonText], [DisplayOrder], [IsActive], [CreatedDate]) VALUES (19, 602, N'Duplicate Request', 1, 1, '2026-02-07 01:41:12.793');
INSERT INTO [dbo].[StatusReasonDefinition] ([Id], [StatusId], [ReasonText], [DisplayOrder], [IsActive], [CreatedDate]) VALUES (20, 602, N'No Longer Required', 2, 1, '2026-02-07 01:41:12.793');
INSERT INTO [dbo].[StatusReasonDefinition] ([Id], [StatusId], [ReasonText], [DisplayOrder], [IsActive], [CreatedDate]) VALUES (21, 602, N'Out of Scope', 3, 1, '2026-02-07 01:41:12.793');
INSERT INTO [dbo].[StatusReasonDefinition] ([Id], [StatusId], [ReasonText], [DisplayOrder], [IsActive], [CreatedDate]) VALUES (22, 602, N'Submitted in Error', 4, 1, '2026-02-07 01:41:12.793');
INSERT INTO [dbo].[StatusReasonDefinition] ([Id], [StatusId], [ReasonText], [DisplayOrder], [IsActive], [CreatedDate]) VALUES (23, 602, N'Requester Withdrawn', 5, 1, '2026-02-07 01:41:12.793');
INSERT INTO [dbo].[StatusReasonDefinition] ([Id], [StatusId], [ReasonText], [DisplayOrder], [IsActive], [CreatedDate]) VALUES (24, 602, N'Unable to Reproduce', 6, 1, '2026-02-07 01:41:12.793');
SET IDENTITY_INSERT [dbo].[StatusReasonDefinition] OFF;
GO

-- Table: SubCategoryDefinition (38 rows)
INSERT INTO [dbo].[SubCategoryDefinition] ([SUBCATEGORYID], [CATEGORYID], [NAME], [DESCRIPTION], [ISDELETED]) VALUES (1, 1, N'Miscellaneous', N'Miscellaneous', 0);
INSERT INTO [dbo].[SubCategoryDefinition] ([SUBCATEGORYID], [CATEGORYID], [NAME], [DESCRIPTION], [ISDELETED]) VALUES (2, 2, N'Miscellaneous', N'Miscellaneous', 0);
INSERT INTO [dbo].[SubCategoryDefinition] ([SUBCATEGORYID], [CATEGORYID], [NAME], [DESCRIPTION], [ISDELETED]) VALUES (3, 3, N'Miscellaneous', N'Miscellaneous', 0);
INSERT INTO [dbo].[SubCategoryDefinition] ([SUBCATEGORYID], [CATEGORYID], [NAME], [DESCRIPTION], [ISDELETED]) VALUES (4, 4, N'Miscellaneous', N'Miscellaneous', 0);
INSERT INTO [dbo].[SubCategoryDefinition] ([SUBCATEGORYID], [CATEGORYID], [NAME], [DESCRIPTION], [ISDELETED]) VALUES (5, 5, N'Miscellaneous', N'Miscellaneous', 0);
INSERT INTO [dbo].[SubCategoryDefinition] ([SUBCATEGORYID], [CATEGORYID], [NAME], [DESCRIPTION], [ISDELETED]) VALUES (6, 6, N'Miscellaneous', N'Miscellaneous', 0);
INSERT INTO [dbo].[SubCategoryDefinition] ([SUBCATEGORYID], [CATEGORYID], [NAME], [DESCRIPTION], [ISDELETED]) VALUES (7, 7, N'Miscellaneous', N'Miscellaneous', 0);
INSERT INTO [dbo].[SubCategoryDefinition] ([SUBCATEGORYID], [CATEGORYID], [NAME], [DESCRIPTION], [ISDELETED]) VALUES (8, 8, N'Miscellaneous', N'Miscellaneous', 0);
INSERT INTO [dbo].[SubCategoryDefinition] ([SUBCATEGORYID], [CATEGORYID], [NAME], [DESCRIPTION], [ISDELETED]) VALUES (9, 9, N'Miscellaneous', N'Miscellaneous', 0);
INSERT INTO [dbo].[SubCategoryDefinition] ([SUBCATEGORYID], [CATEGORYID], [NAME], [DESCRIPTION], [ISDELETED]) VALUES (10, 10, N'Miscellaneous', N'Miscellaneous', 0);
INSERT INTO [dbo].[SubCategoryDefinition] ([SUBCATEGORYID], [CATEGORYID], [NAME], [DESCRIPTION], [ISDELETED]) VALUES (11, 11, N'Miscellaneous', N'Miscellaneous', 0);
INSERT INTO [dbo].[SubCategoryDefinition] ([SUBCATEGORYID], [CATEGORYID], [NAME], [DESCRIPTION], [ISDELETED]) VALUES (12, 12, N'Miscellaneous', N'Miscellaneous', 0);
INSERT INTO [dbo].[SubCategoryDefinition] ([SUBCATEGORYID], [CATEGORYID], [NAME], [DESCRIPTION], [ISDELETED]) VALUES (13, 13, N'Miscellaneous', N'Miscellaneous', 0);
INSERT INTO [dbo].[SubCategoryDefinition] ([SUBCATEGORYID], [CATEGORYID], [NAME], [DESCRIPTION], [ISDELETED]) VALUES (14, 14, N'Miscellaneous', N'Miscellaneous', 0);
INSERT INTO [dbo].[SubCategoryDefinition] ([SUBCATEGORYID], [CATEGORYID], [NAME], [DESCRIPTION], [ISDELETED]) VALUES (15, 15, N'Miscellaneous', N'Miscellaneous', 0);
INSERT INTO [dbo].[SubCategoryDefinition] ([SUBCATEGORYID], [CATEGORYID], [NAME], [DESCRIPTION], [ISDELETED]) VALUES (16, 16, N'Miscellaneous', N'Miscellaneous', 0);
INSERT INTO [dbo].[SubCategoryDefinition] ([SUBCATEGORYID], [CATEGORYID], [NAME], [DESCRIPTION], [ISDELETED]) VALUES (17, 17, N'Miscellaneous', N'Miscellaneous', 0);
INSERT INTO [dbo].[SubCategoryDefinition] ([SUBCATEGORYID], [CATEGORYID], [NAME], [DESCRIPTION], [ISDELETED]) VALUES (18, 18, N'Miscellaneous', N'Miscellaneous', 0);
INSERT INTO [dbo].[SubCategoryDefinition] ([SUBCATEGORYID], [CATEGORYID], [NAME], [DESCRIPTION], [ISDELETED]) VALUES (19, 19, N'Miscellaneous', N'Miscellaneous', 0);
INSERT INTO [dbo].[SubCategoryDefinition] ([SUBCATEGORYID], [CATEGORYID], [NAME], [DESCRIPTION], [ISDELETED]) VALUES (20, 20, N'Miscellaneous', N'Miscellaneous', 0);
INSERT INTO [dbo].[SubCategoryDefinition] ([SUBCATEGORYID], [CATEGORYID], [NAME], [DESCRIPTION], [ISDELETED]) VALUES (21, 21, N'Miscellaneous', N'Miscellaneous', 0);
INSERT INTO [dbo].[SubCategoryDefinition] ([SUBCATEGORYID], [CATEGORYID], [NAME], [DESCRIPTION], [ISDELETED]) VALUES (22, 22, N'Miscellaneous', N'Miscellaneous', 0);
INSERT INTO [dbo].[SubCategoryDefinition] ([SUBCATEGORYID], [CATEGORYID], [NAME], [DESCRIPTION], [ISDELETED]) VALUES (23, 23, N'Miscellaneous', N'Miscellaneous', 0);
INSERT INTO [dbo].[SubCategoryDefinition] ([SUBCATEGORYID], [CATEGORYID], [NAME], [DESCRIPTION], [ISDELETED]) VALUES (24, 24, N'Miscellaneous', N'Miscellaneous', 0);
INSERT INTO [dbo].[SubCategoryDefinition] ([SUBCATEGORYID], [CATEGORYID], [NAME], [DESCRIPTION], [ISDELETED]) VALUES (25, 25, N'Miscellaneous', N'Miscellaneous', 0);
INSERT INTO [dbo].[SubCategoryDefinition] ([SUBCATEGORYID], [CATEGORYID], [NAME], [DESCRIPTION], [ISDELETED]) VALUES (26, 26, N'Miscellaneous', N'Miscellaneous', 0);
INSERT INTO [dbo].[SubCategoryDefinition] ([SUBCATEGORYID], [CATEGORYID], [NAME], [DESCRIPTION], [ISDELETED]) VALUES (27, 27, N'Miscellaneous', N'Miscellaneous', 0);
INSERT INTO [dbo].[SubCategoryDefinition] ([SUBCATEGORYID], [CATEGORYID], [NAME], [DESCRIPTION], [ISDELETED]) VALUES (28, 28, N'Miscellaneous', N'Miscellaneous', 0);
INSERT INTO [dbo].[SubCategoryDefinition] ([SUBCATEGORYID], [CATEGORYID], [NAME], [DESCRIPTION], [ISDELETED]) VALUES (29, 29, N'Miscellaneous', N'Miscellaneous', 0);
INSERT INTO [dbo].[SubCategoryDefinition] ([SUBCATEGORYID], [CATEGORYID], [NAME], [DESCRIPTION], [ISDELETED]) VALUES (30, 30, N'Miscellaneous', N'Miscellaneous', 0);
INSERT INTO [dbo].[SubCategoryDefinition] ([SUBCATEGORYID], [CATEGORYID], [NAME], [DESCRIPTION], [ISDELETED]) VALUES (31, 31, N'Miscellaneous', N'Miscellaneous', 0);
INSERT INTO [dbo].[SubCategoryDefinition] ([SUBCATEGORYID], [CATEGORYID], [NAME], [DESCRIPTION], [ISDELETED]) VALUES (32, 32, N'Miscellaneous', N'Miscellaneous', 0);
INSERT INTO [dbo].[SubCategoryDefinition] ([SUBCATEGORYID], [CATEGORYID], [NAME], [DESCRIPTION], [ISDELETED]) VALUES (33, 33, N'Miscellaneous', N'Miscellaneous', 0);
INSERT INTO [dbo].[SubCategoryDefinition] ([SUBCATEGORYID], [CATEGORYID], [NAME], [DESCRIPTION], [ISDELETED]) VALUES (34, 34, N'Miscellaneous', N'Miscellaneous', 0);
INSERT INTO [dbo].[SubCategoryDefinition] ([SUBCATEGORYID], [CATEGORYID], [NAME], [DESCRIPTION], [ISDELETED]) VALUES (35, 35, N'Miscellaneous', N'Miscellaneous', 0);
INSERT INTO [dbo].[SubCategoryDefinition] ([SUBCATEGORYID], [CATEGORYID], [NAME], [DESCRIPTION], [ISDELETED]) VALUES (36, 36, N'Miscellaneous', N'Miscellaneous', 0);
INSERT INTO [dbo].[SubCategoryDefinition] ([SUBCATEGORYID], [CATEGORYID], [NAME], [DESCRIPTION], [ISDELETED]) VALUES (37, 37, N'Miscellaneous', N'Miscellaneous', 0);
INSERT INTO [dbo].[SubCategoryDefinition] ([SUBCATEGORYID], [CATEGORYID], [NAME], [DESCRIPTION], [ISDELETED]) VALUES (38, 38, N'Miscellaneous', N'Miscellaneous', 0);

-- SLA seed data: Insert default SLA for all categories (5 days resolution)
INSERT INTO SLADefinition (SLAID, SLANAME, DUEBYDAYS, DUEBYHOURS, CatalogID, SUBCATEGORYID, IsActive, CREATEDTIME)
SELECT
  ROW_NUMBER() OVER (ORDER BY c.CATEGORYID, sc.SUBCATEGORYID),
  c.CATEGORYNAME,
  5,
  0,
  c.CATEGORYID,
  sc.SUBCATEGORYID,
  1,
  GETDATE()
FROM CategoryDefinition c
INNER JOIN SubCategoryDefinition sc ON sc.CATEGORYID = c.CATEGORYID AND ISNULL(sc.ISDELETED, 0) = 0
WHERE ISNULL(c.ISDELETED, 0) = 0;
GO

-- Table: TaskTypeDefinition (4 rows)
SET IDENTITY_INSERT [dbo].[TaskTypeDefinition] ON;
GO
INSERT INTO [dbo].[TaskTypeDefinition] ([TASKTYPEID], [TASKTYPENAME], [TASKTYPECOLOR], [DESCRIPTION], [ISDELETED]) VALUES (2, N'Contract Drafting', N'#ff66cc', N'Prepare the contract.', 0);
INSERT INTO [dbo].[TaskTypeDefinition] ([TASKTYPEID], [TASKTYPENAME], [TASKTYPECOLOR], [DESCRIPTION], [ISDELETED]) VALUES (3, N'Contract Review', N'#999900', N'Review the contract and confirm.', 0);
INSERT INTO [dbo].[TaskTypeDefinition] ([TASKTYPEID], [TASKTYPENAME], [TASKTYPECOLOR], [DESCRIPTION], [ISDELETED]) VALUES (4, N'Document Review', N'#990000', N'Review the document and confirm.', 0);
INSERT INTO [dbo].[TaskTypeDefinition] ([TASKTYPEID], [TASKTYPENAME], [TASKTYPECOLOR], [DESCRIPTION], [ISDELETED]) VALUES (5, N'Litigation', N'#00ff00', N'Litigation', 0);
SET IDENTITY_INSERT [dbo].[TaskTypeDefinition] OFF;
GO

-- Table: TenderType (2 rows)
SET IDENTITY_INSERT [dbo].[TenderType] ON;
GO
INSERT INTO [dbo].[TenderType] ([TenderTypeID], [TenderType]) VALUES (1, N'Multiple Vendors');
INSERT INTO [dbo].[TenderType] ([TenderTypeID], [TenderType]) VALUES (2, N'Sole Source');
SET IDENTITY_INSERT [dbo].[TenderType] OFF;
GO

-- Table: tmp_users (1 rows)
SET IDENTITY_INSERT [dbo].[tmp_users] ON;
GO
INSERT INTO [dbo].[tmp_users] ([UserId], [Username], [PasswordHash], [Email], [FullName], [Role], [IsActive], [CreatedDate], [RoleId]) VALUES (1, N'admin', N'$2a$11$iBPtDvKoYi0D/anEhguSqeoM8o3kKaVD4SKwONCMfNSRgFqXx77i2', N'admin@legaldesk.com', N'System Administrator', N'Admin', 1, '2026-01-29 14:04:18.640', NULL);
SET IDENTITY_INSERT [dbo].[tmp_users] OFF;
GO

-- Table: Users (18 rows)
SET IDENTITY_INSERT [dbo].[Users] ON;
GO
INSERT INTO [dbo].[Users] ([UserId], [Username], [PasswordHash], [Email], [FullName], [Role], [IsActive], [CreatedDate], [RoleId]) VALUES (0, N'admin', N'$2a$11$iBPtDvKoYi0D/anEhguSqeoM8o3kKaVD4SKwONCMfNSRgFqXx77i2', N'admin@legaldesk.com', N'System Administrator', N'Admin', 1, '2026-01-29 14:04:18.640', NULL);
INSERT INTO [dbo].[Users] ([UserId], [Username], [PasswordHash], [Email], [FullName], [Role], [IsActive], [CreatedDate], [RoleId]) VALUES (1, N'noha.nassar@ali-sons.com', N'$2a$11$iBPtDvKoYi0D/anEhguSqeoM8o3kKaVD4SKwONCMfNSRgFqXx77i2', N'noha.nassar@ali-sons.com', N'Noha Nassar', N'Consultant', 1, '2026-02-07 20:20:07.300', 4);
INSERT INTO [dbo].[Users] ([UserId], [Username], [PasswordHash], [Email], [FullName], [Role], [IsActive], [CreatedDate], [RoleId]) VALUES (5, N'sohail.iqbal@ali-sons.com', N'$2a$11$iBPtDvKoYi0D/anEhguSqeoM8o3kKaVD4SKwONCMfNSRgFqXx77i2', N'sohail.iqbal@ali-sons.com', N'Sohail Iqbal', N'Admin', 1, '2026-02-07 20:20:07.300', 1);
INSERT INTO [dbo].[Users] ([UserId], [Username], [PasswordHash], [Email], [FullName], [Role], [IsActive], [CreatedDate], [RoleId]) VALUES (53, N'meera.alkhatib@ali-sons.com', N'$2a$11$iBPtDvKoYi0D/anEhguSqeoM8o3kKaVD4SKwONCMfNSRgFqXx77i2', N'meera.alkhatib@ali-sons.com', N'Meera Hasan Mohammed Alkhatib', N'Consultant', 0, '2026-02-07 20:20:07.300', 4);
INSERT INTO [dbo].[Users] ([UserId], [Username], [PasswordHash], [Email], [FullName], [Role], [IsActive], [CreatedDate], [RoleId]) VALUES (54, N'saagarika.chakraborty@ali-sons.com', N'$2a$11$iBPtDvKoYi0D/anEhguSqeoM8o3kKaVD4SKwONCMfNSRgFqXx77i2', N'saagarika.chakraborty@ali-sons.com', N'Saagarika Charkraborty', N'Consultant', 0, '2026-02-07 20:20:07.300', 4);
INSERT INTO [dbo].[Users] ([UserId], [Username], [PasswordHash], [Email], [FullName], [Role], [IsActive], [CreatedDate], [RoleId]) VALUES (55, N'taufeektlc@ali-sons.com', N'$2a$11$iBPtDvKoYi0D/anEhguSqeoM8o3kKaVD4SKwONCMfNSRgFqXx77i2', N'taufeektlc@ali-sons.com', N'Taufeek Bustani', N'Manager', 1, '2026-02-07 20:20:07.300', 3);
INSERT INTO [dbo].[Users] ([UserId], [Username], [PasswordHash], [Email], [FullName], [Role], [IsActive], [CreatedDate], [RoleId]) VALUES (56, N'sathish.kumar@ali-sons.com', N'$2a$11$iBPtDvKoYi0D/anEhguSqeoM8o3kKaVD4SKwONCMfNSRgFqXx77i2', N'sathish.kumar@ali-sons.com', N'Sathish Kumar Manicka Vasagam', N'User', 0, '2026-02-07 20:20:07.300', 2);
INSERT INTO [dbo].[Users] ([UserId], [Username], [PasswordHash], [Email], [FullName], [Role], [IsActive], [CreatedDate], [RoleId]) VALUES (57, N'ladydayane.barake@ali-sons.com', N'$2a$11$iBPtDvKoYi0D/anEhguSqeoM8o3kKaVD4SKwONCMfNSRgFqXx77i2', N'ladydayane.barake@ali-sons.com', N'Lady Dayane Barake', N'Consultant', 1, '2026-02-07 20:20:07.300', 4);
INSERT INTO [dbo].[Users] ([UserId], [Username], [PasswordHash], [Email], [FullName], [Role], [IsActive], [CreatedDate], [RoleId]) VALUES (58, N'maissa.dasilva@ali-sons.com', N'$2a$11$iBPtDvKoYi0D/anEhguSqeoM8o3kKaVD4SKwONCMfNSRgFqXx77i2', N'maissa.dasilva@ali-sons.com', N'Maissa Ferreira Da Silva', N'Consultant', 1, '2026-02-07 20:20:07.300', 4);
INSERT INTO [dbo].[Users] ([UserId], [Username], [PasswordHash], [Email], [FullName], [Role], [IsActive], [CreatedDate], [RoleId]) VALUES (59, N'masa.mardini@ali-sons.com', N'$2a$11$iBPtDvKoYi0D/anEhguSqeoM8o3kKaVD4SKwONCMfNSRgFqXx77i2', N'masa.mardini@ali-sons.com', N'Masa Mohamad Jamal Mardini', N'Consultant', 1, '2026-02-07 20:20:07.300', 4);
INSERT INTO [dbo].[Users] ([UserId], [Username], [PasswordHash], [Email], [FullName], [Role], [IsActive], [CreatedDate], [RoleId]) VALUES (60, N'basel.hammami@ali-sons.com', N'$2a$11$iBPtDvKoYi0D/anEhguSqeoM8o3kKaVD4SKwONCMfNSRgFqXx77i2', N'basel.hammami@ali-sons.com', N'MHD Basel Hammami', N'Consultant', 1, '2026-02-07 20:20:07.300', 4);
INSERT INTO [dbo].[Users] ([UserId], [Username], [PasswordHash], [Email], [FullName], [Role], [IsActive], [CreatedDate], [RoleId]) VALUES (61, N'nitya.tiwari@ali-sons.com', N'$2a$11$iBPtDvKoYi0D/anEhguSqeoM8o3kKaVD4SKwONCMfNSRgFqXx77i2', N'nitya.tiwari@ali-sons.com', N'Nitya Tiwari', N'Consultant', 1, '2026-02-07 20:20:07.300', 4);
INSERT INTO [dbo].[Users] ([UserId], [Username], [PasswordHash], [Email], [FullName], [Role], [IsActive], [CreatedDate], [RoleId]) VALUES (62, N'myrna.sandid@ali-sons.com', N'$2a$11$iBPtDvKoYi0D/anEhguSqeoM8o3kKaVD4SKwONCMfNSRgFqXx77i2', N'myrna.sandid@ali-sons.com', N'Myrna Sandid', N'Consultant', 1, '2026-02-07 20:20:07.300', 4);
INSERT INTO [dbo].[Users] ([UserId], [Username], [PasswordHash], [Email], [FullName], [Role], [IsActive], [CreatedDate], [RoleId]) VALUES (63, N'ozgur.ozdemir@ali-sons.com', N'$2a$11$xy9KjSKAnb3qkQnW8Jk.fe5rWQgf.nFdPG3dvTkxODEe8SAzvWMvS', N'ozgur.ozdemir@ali-sons.com', N'Ozgur Ozdemir', N'BPO', 1, '2026-02-13 07:26:00.997', 5);
INSERT INTO [dbo].[Users] ([UserId], [Username], [PasswordHash], [Email], [FullName], [Role], [IsActive], [CreatedDate], [RoleId]) VALUES (64, N'romeo.latag@ali-sons.com', N'$2a$11$IiwPCF67w5.v4i5A0DHm2O5tCDIlIHEfDpK/7TqLFskUgghppY3z.', N'romeo.latag@ali-sons.com', N'Romeo Asuncion Latag Jr.', N'BPO', 1, '2026-02-13 07:26:44.983', 5);
INSERT INTO [dbo].[Users] ([UserId], [Username], [PasswordHash], [Email], [FullName], [Role], [IsActive], [CreatedDate], [RoleId]) VALUES (65, N'rouba.farhoud@ali-sons.com', N'$2a$11$HZM8.baBahyaHdhcmtJNpuRnOJiQWW2vTFN3uhHidwhZnvbs2Ml3.', N'rouba.farhoud@ali-sons.com', N'Rouba Moufak Farhoud', N'BPO', 1, '2026-02-13 07:27:34.973', 5);
INSERT INTO [dbo].[Users] ([UserId], [Username], [PasswordHash], [Email], [FullName], [Role], [IsActive], [CreatedDate], [RoleId]) VALUES (66, N'stasaduq@ali-sons.com', N'$2a$11$bb4.Fk38V5YB.1fQJHt5WuZ04pJnVxQBEbV1arslMZRnI1oApmwpa', N'stasaduq@ali-sons.com', N'Tasaduq Syed', N'Manager', 1, '2026-02-13 07:29:14.760', 3);
INSERT INTO [dbo].[Users] ([UserId], [Username], [PasswordHash], [Email], [FullName], [Role], [IsActive], [CreatedDate], [RoleId]) VALUES (67, N'muhammad.usman@ali-sons.com', N'$2a$11$ZHh/IdfyJduV.mWdnRhSL.e7i5YPoyv5s7ILtgRl2J1Eydtwl3G6m', N'muhammad.usman@ali-sons.com', N'Muhammad Usman', N'Manager', 1, '2026-02-13 08:34:07.527', 3);
INSERT INTO [dbo].[Users] ([UserId], [Username], [PasswordHash], [Email], [FullName], [Role], [IsActive], [CreatedDate], [RoleId]) VALUES (68, N'vivek.k@ali-sons.com', N'$2a$11$SyBxn.kherImd4wA/7t99uoX1d/YcL9EYSPqeWhCr/D8PBJSWc1Su', N'vivek.k@ali-sons.com', N'Vivek K', N'Admin', 1, '2026-03-24 00:00:00.000', 1);
SET IDENTITY_INSERT [dbo].[Users] OFF;
GO

-- Table: Usersupport_location_Definition (1 rows)
SET IDENTITY_INSERT [dbo].[Usersupport_location_Definition] ON;
GO
INSERT INTO [dbo].[Usersupport_location_Definition] ([UsersupportlocationID], [Usersupport_location_name], [ORDER_BY], [ISDELETED]) VALUES (1, N'Corporate Office', 1, 0);
SET IDENTITY_INSERT [dbo].[Usersupport_location_Definition] OFF;
GO

-- Requester view is now defined in schema.sql (no longer created at runtime)

-- Populate EMPLOYEE_LIST from Users (for SPs that join on employee data)
INSERT INTO [dbo].[EMPLOYEE_LIST] ([emp_id], [emp_name], [email], [department], [company_name], [AD_User], [Status])
SELECT u.UserId, u.FullName, u.Email, u.Role, N'Ali & Sons', u.Username,
       CASE WHEN u.IsActive = 1 THEN 'A' ELSE 'I' END
FROM [dbo].[Users] u
WHERE NOT EXISTS (SELECT 1 FROM [dbo].[EMPLOYEE_LIST] e WHERE e.emp_id = u.UserId);
GO

-- Populate tbl_employee_contact_detail (empty contacts for now)
INSERT INTO [dbo].[tbl_employee_contact_detail] ([Emp_id], [mobile_number], [telephone_number])
SELECT emp_id, NULL, NULL
FROM [dbo].[EMPLOYEE_LIST]
WHERE NOT EXISTS (SELECT 1 FROM [dbo].[tbl_employee_contact_detail] c WHERE c.Emp_id = EMPLOYEE_LIST.emp_id);
GO

-- Technicians (consultants who can be assigned tickets)
SET IDENTITY_INSERT [dbo].[Technicians] ON;
GO
INSERT INTO [dbo].[Technicians] ([TECHNICIANID], [TECHNICIAN_NAME], [Emp_EmailID], [ISDELETED]) VALUES (1, N'Noha Nassar', N'noha.nassar@ali-sons.com', 0);
INSERT INTO [dbo].[Technicians] ([TECHNICIANID], [TECHNICIAN_NAME], [Emp_EmailID], [ISDELETED]) VALUES (5, N'Sohail Iqbal', N'sohail.iqbal@ali-sons.com', 0);
INSERT INTO [dbo].[Technicians] ([TECHNICIANID], [TECHNICIAN_NAME], [Emp_EmailID], [ISDELETED]) VALUES (68, N'Vivek K', N'vivek.k@ali-sons.com', 0);
SET IDENTITY_INSERT [dbo].[Technicians] OFF;
GO

-- Dummy Work Orders (15 tickets for testing)
SET IDENTITY_INSERT [dbo].[WorkOrder] ON;
GO
INSERT INTO [dbo].[WorkOrder] ([WORKORDERID], [REQUESTERID], [CREATEDBYID], [CREATEDTIME], [DUEBYTIME], [TITLE], [DESCRIPTION], [PRIORITYID], [STATUSID], [ISSUECATEGORYID], [CATEGORYID], [TECHNICIANID], [UsersupportlocationID]) VALUES
(1001, 53, 53, '2026-03-15 09:00:00', '2026-03-20 17:00:00', N'NDA Review - Al Masah Capital', N'Review and finalize NDA with Al Masah Capital for the upcoming joint venture.', 1, 1, 1, 5, 1, 1);
INSERT INTO [dbo].[WorkOrder] ([WORKORDERID], [REQUESTERID], [CREATEDBYID], [CREATEDTIME], [DUEBYTIME], [TITLE], [DESCRIPTION], [PRIORITYID], [STATUSID], [ISSUECATEGORYID], [CATEGORYID], [TECHNICIANID], [UsersupportlocationID]) VALUES
(1002, 54, 54, '2026-03-16 10:30:00', '2026-03-25 17:00:00', N'Lease Agreement - Dubai Marina Office', N'Draft lease agreement for the new Dubai Marina office space, 3-year term.', 2, 1, 1, 1, 5, 1);
INSERT INTO [dbo].[WorkOrder] ([WORKORDERID], [REQUESTERID], [CREATEDBYID], [CREATEDTIME], [DUEBYTIME], [TITLE], [DESCRIPTION], [PRIORITYID], [STATUSID], [ISSUECATEGORYID], [CATEGORYID], [TECHNICIANID], [UsersupportlocationID]) VALUES
(1003, 53, 53, '2026-03-17 08:15:00', '2026-03-22 17:00:00', N'Employment Contract Template Update', N'Update standard employment contract template to comply with new UAE labor law amendments.', 1, 301, 2, 5, NULL, 1);
INSERT INTO [dbo].[WorkOrder] ([WORKORDERID], [REQUESTERID], [CREATEDBYID], [CREATEDTIME], [DUEBYTIME], [TITLE], [DESCRIPTION], [PRIORITYID], [STATUSID], [ISSUECATEGORYID], [CATEGORYID], [TECHNICIANID], [UsersupportlocationID]) VALUES
(1004, 55, 55, '2026-03-18 11:00:00', '2026-03-28 17:00:00', N'Vendor Agreement - IT Services', N'Prepare vendor agreement for managed IT services with TechCorp Solutions.', 3, 1, 1, 2, 1, 1);
INSERT INTO [dbo].[WorkOrder] ([WORKORDERID], [REQUESTERID], [CREATEDBYID], [CREATEDTIME], [DUEBYTIME], [TITLE], [DESCRIPTION], [PRIORITYID], [STATUSID], [ISSUECATEGORYID], [CATEGORYID], [TECHNICIANID], [UsersupportlocationID]) VALUES
(1005, 53, 53, '2026-03-19 14:00:00', '2026-03-21 17:00:00', N'Urgent: Court Filing Deadline', N'Prepare and file court documents for case 2026-AUH-4421 before deadline.', 1, 2, 3, 1, 5, 1);
INSERT INTO [dbo].[WorkOrder] ([WORKORDERID], [REQUESTERID], [CREATEDBYID], [CREATEDTIME], [DUEBYTIME], [TITLE], [DESCRIPTION], [PRIORITYID], [STATUSID], [ISSUECATEGORYID], [CATEGORYID], [TECHNICIANID], [UsersupportlocationID]) VALUES
(1006, 54, 54, '2026-03-20 09:30:00', '2026-04-01 17:00:00', N'Agency Agreement - Saudi Market', N'Draft commercial agency agreement for Saudi Arabia market expansion.', 2, 1, 1, 4, 1, 1);
INSERT INTO [dbo].[WorkOrder] ([WORKORDERID], [REQUESTERID], [CREATEDBYID], [CREATEDTIME], [DUEBYTIME], [TITLE], [DESCRIPTION], [PRIORITYID], [STATUSID], [ISSUECATEGORYID], [CATEGORYID], [TECHNICIANID], [UsersupportlocationID]) VALUES
(1007, 55, 55, '2026-03-21 10:00:00', '2026-04-05 17:00:00', N'Insurance Policy Review', N'Annual review of corporate insurance policies and renewal recommendations.', 3, 301, 2, 3, NULL, 1);
INSERT INTO [dbo].[WorkOrder] ([WORKORDERID], [REQUESTERID], [CREATEDBYID], [CREATEDTIME], [DUEBYTIME], [TITLE], [DESCRIPTION], [PRIORITYID], [STATUSID], [ISSUECATEGORYID], [CATEGORYID], [TECHNICIANID], [UsersupportlocationID]) VALUES
(1008, 53, 53, '2026-03-22 08:45:00', '2026-03-26 17:00:00', N'Subcontractor Agreement - Fit-out Works', N'Review subcontractor agreement for office fit-out works at Abu Dhabi HQ.', 2, 1, 1, 2, 5, 1);
INSERT INTO [dbo].[WorkOrder] ([WORKORDERID], [REQUESTERID], [CREATEDBYID], [CREATEDTIME], [DUEBYTIME], [TITLE], [DESCRIPTION], [PRIORITYID], [STATUSID], [ISSUECATEGORYID], [CATEGORYID], [TECHNICIANID], [UsersupportlocationID]) VALUES
(1009, 54, 54, '2026-03-23 13:00:00', '2026-03-30 17:00:00', N'Trademark Registration - New Brand', N'File trademark registration for new subsidiary brand in UAE and GCC.', 2, 3, 1, 5, 1, 1);
INSERT INTO [dbo].[WorkOrder] ([WORKORDERID], [REQUESTERID], [CREATEDBYID], [CREATEDTIME], [DUEBYTIME], [TITLE], [DESCRIPTION], [PRIORITYID], [STATUSID], [ISSUECATEGORYID], [CATEGORYID], [TECHNICIANID], [UsersupportlocationID]) VALUES
(1010, 55, 55, '2026-03-24 09:00:00', '2026-04-03 17:00:00', N'Joint Venture Agreement Draft', N'Draft JV agreement with Emirates Construction Group for infrastructure project.', 1, 1, 1, 3, 5, 1);
INSERT INTO [dbo].[WorkOrder] ([WORKORDERID], [REQUESTERID], [CREATEDBYID], [CREATEDTIME], [DUEBYTIME], [TITLE], [DESCRIPTION], [PRIORITYID], [STATUSID], [ISSUECATEGORYID], [CATEGORYID], [TECHNICIANID], [UsersupportlocationID]) VALUES
(1011, 53, 53, '2026-03-25 11:30:00', '2026-03-27 17:00:00', N'Settlement Agreement Review', N'Review proposed settlement terms for dispute case 2026-DXB-0089.', 1, 2, 3, 1, 1, 1);
INSERT INTO [dbo].[WorkOrder] ([WORKORDERID], [REQUESTERID], [CREATEDBYID], [CREATEDTIME], [DUEBYTIME], [TITLE], [DESCRIPTION], [PRIORITYID], [STATUSID], [ISSUECATEGORYID], [CATEGORYID], [TECHNICIANID], [UsersupportlocationID]) VALUES
(1012, 54, 54, '2026-03-26 10:00:00', '2026-04-10 17:00:00', N'Franchise Agreement - F&B Outlet', N'Prepare franchise agreement for new F&B outlet in Yas Mall.', 3, 301, 1, 4, NULL, 1);
INSERT INTO [dbo].[WorkOrder] ([WORKORDERID], [REQUESTERID], [CREATEDBYID], [CREATEDTIME], [DUEBYTIME], [TITLE], [DESCRIPTION], [PRIORITYID], [STATUSID], [ISSUECATEGORYID], [CATEGORYID], [TECHNICIANID], [UsersupportlocationID]) VALUES
(1013, 55, 55, '2026-03-27 14:30:00', '2026-04-02 17:00:00', N'Power of Attorney - Board Member', N'Draft and notarize POA for new board member authorization.', 2, 4, 3, 5, 1, 1);
INSERT INTO [dbo].[WorkOrder] ([WORKORDERID], [REQUESTERID], [CREATEDBYID], [CREATEDTIME], [DUEBYTIME], [TITLE], [DESCRIPTION], [PRIORITYID], [STATUSID], [ISSUECATEGORYID], [CATEGORYID], [TECHNICIANID], [UsersupportlocationID]) VALUES
(1014, 53, 53, '2026-03-28 09:15:00', '2026-04-08 17:00:00', N'Property Sale Agreement - Al Reem Island', N'Draft sale agreement for commercial property on Al Reem Island.', 2, 1, 1, 1, 5, 1);
INSERT INTO [dbo].[WorkOrder] ([WORKORDERID], [REQUESTERID], [CREATEDBYID], [CREATEDTIME], [DUEBYTIME], [TITLE], [DESCRIPTION], [PRIORITYID], [STATUSID], [ISSUECATEGORYID], [CATEGORYID], [TECHNICIANID], [UsersupportlocationID]) VALUES
(1015, 54, 54, '2026-03-29 08:00:00', '2026-03-31 17:00:00', N'Compliance Audit Preparation', N'Prepare documentation for upcoming regulatory compliance audit.', 1, 602, 2, 3, 68, 1);
SET IDENTITY_INSERT [dbo].[WorkOrder] OFF;
GO

-- Set default admin passwords (Admin@123) for key admin accounts
-- These can be changed after first login via User Management
UPDATE [dbo].[Users] SET PasswordHash = N'$2a$11$Y/oj08.ewOp6NWuVn.N.9uHg6E0T2NoD6wlgmcZkKUjxJqUBHRCJO' WHERE UserID IN (0, 5, 68);
GO

