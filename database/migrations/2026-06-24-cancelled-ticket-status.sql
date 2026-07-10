-- ============================================================================
-- Item 17 — Cancelled tickets. The backend already uses STATUS id 602 for cancel
-- (WorkOrderService.STATUS_CANCELLED) and the frontend filter maps 'Cancelled'->602,
-- but StatusDefinition had no such row (only In Progress/Onhold/Closed/Completed),
-- so a cancelled ticket showed a blank status and 'Cancelled' never appeared in the
-- All Tickets status filter. Add it (terminal: not pending, clock stopped).
-- Idempotent.
-- ============================================================================
IF NOT EXISTS (SELECT 1 FROM dbo.StatusDefinition WHERE STATUSID = 602)
    INSERT INTO dbo.StatusDefinition (STATUSID, STATUSNAME, ISPENDING, STATUSSTOPCLOCK, STATUSDESCRIPTION, ISDELETED, STATUSCOLOR)
    VALUES (602, N'Cancelled', 0, 1, N'Ticket cancelled / abandoned', 0, N'#DC2626');
GO
