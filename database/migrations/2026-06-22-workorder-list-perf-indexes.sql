-- Performance indexes for usp_WorkOrder_List filters that had no index.
-- WorkOrder already has indexes on STATUSID, TECHNICIANID, REQUESTERID, CREATEDTIME;
-- these cover the remaining hot Finance filter columns. Created online-safe
-- (idempotent). Pairs with the SARGable predicate fixes in the list SP
-- (date columns no longer wrapped in CAST, createdById compared as string).
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name='IX_WorkOrder_CategoryId' AND object_id=OBJECT_ID('dbo.WorkOrder'))
    CREATE NONCLUSTERED INDEX IX_WorkOrder_CategoryId ON dbo.WorkOrder (CATEGORYID) INCLUDE (STATUSID, PRIORITYID, CREATEDTIME);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name='IX_WorkOrder_BusinessUnitId' AND object_id=OBJECT_ID('dbo.WorkOrder'))
    CREATE NONCLUSTERED INDEX IX_WorkOrder_BusinessUnitId ON dbo.WorkOrder (BusinessUnitId) INCLUDE (STATUSID, CREATEDTIME);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name='IX_WorkOrder_SectionId' AND object_id=OBJECT_ID('dbo.WorkOrder'))
    CREATE NONCLUSTERED INDEX IX_WorkOrder_SectionId ON dbo.WorkOrder (SectionId) INCLUDE (STATUSID, CREATEDTIME);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name='IX_WorkOrder_PriorityId' AND object_id=OBJECT_ID('dbo.WorkOrder'))
    CREATE NONCLUSTERED INDEX IX_WorkOrder_PriorityId ON dbo.WorkOrder (PRIORITYID) INCLUDE (STATUSID, CREATEDTIME);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name='IX_WorkOrder_CreatedById' AND object_id=OBJECT_ID('dbo.WorkOrder'))
    CREATE NONCLUSTERED INDEX IX_WorkOrder_CreatedById ON dbo.WorkOrder (CREATEDBYID) INCLUDE (STATUSID, CREATEDTIME);
GO
