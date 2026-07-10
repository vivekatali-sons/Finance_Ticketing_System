SET IDENTITY_INSERT dbo.RoleDefinition ON;
IF NOT EXISTS(SELECT 1 FROM dbo.RoleDefinition WHERE RoleId=1) INSERT INTO dbo.RoleDefinition (RoleId,RoleName,[Description],IsActive,CreatedDate,TicketScope) VALUES (1,N'Admin',N'Full administrative access',1,GETDATE(),N'all');
IF NOT EXISTS(SELECT 1 FROM dbo.RoleDefinition WHERE RoleId=2) INSERT INTO dbo.RoleDefinition (RoleId,RoleName,[Description],IsActive,CreatedDate,TicketScope) VALUES (2,N'User',N'Standard user / requester',1,GETDATE(),N'all');
IF NOT EXISTS(SELECT 1 FROM dbo.RoleDefinition WHERE RoleId=3) INSERT INTO dbo.RoleDefinition (RoleId,RoleName,[Description],IsActive,CreatedDate,TicketScope) VALUES (3,N'Manager',N'Manager with oversight across tickets',1,GETDATE(),N'all');
IF NOT EXISTS(SELECT 1 FROM dbo.RoleDefinition WHERE RoleId=4) INSERT INTO dbo.RoleDefinition (RoleId,RoleName,[Description],IsActive,CreatedDate,TicketScope) VALUES (4,N'Assignee',N'Finance assignee | handles assigned tickets and tasks',1,GETDATE(),N'all');
IF NOT EXISTS(SELECT 1 FROM dbo.RoleDefinition WHERE RoleId=5) INSERT INTO dbo.RoleDefinition (RoleId,RoleName,[Description],IsActive,CreatedDate,TicketScope) VALUES (5,N'BPO',N'Business process outsourcing user',1,GETDATE(),N'all');
SET IDENTITY_INSERT dbo.RoleDefinition OFF;
