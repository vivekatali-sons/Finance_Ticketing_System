-- Widen Finance_TicketTasks.Status CHECK constraint to allow 'Awaiting Approval'.
-- The task-approval workflow moves a completed approval-required task into
-- 'Awaiting Approval' until its section approver decides. The original
-- CK_FinTask_Status only permitted Pending | In Progress | Completed | Cancelled,
-- so the status UPDATE in usp_FinanceTask_Complete failed with error 547.
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

IF EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = 'CK_FinTask_Status')
    ALTER TABLE dbo.Finance_TicketTasks DROP CONSTRAINT CK_FinTask_Status;
GO

ALTER TABLE dbo.Finance_TicketTasks WITH CHECK
    ADD CONSTRAINT CK_FinTask_Status CHECK
    ([Status] IN (N'Pending', N'In Progress', N'Awaiting Approval', N'Completed', N'Cancelled'));
GO
