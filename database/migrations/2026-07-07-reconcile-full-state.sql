/* =============================================================================
   2026-07-07  FULL workflow-state reconciliation of legacy tickets from old system
   -----------------------------------------------------------------------------
   V2 is a point-in-time branch/migration of FSS_ServiceDesk. The old system keeps
   working these legacy tickets (status, assignment, due date, priority, resolution,
   escalation), so V2's copies go stale -> closed tickets show In Progress/Overdue,
   wrong assignee, wrong due date, etc. The old system is authoritative for legacy
   tickets until it is retired.

   This MIRRORS the old system's current workflow state into V2 for EVERY shared
   ticket (WORKORDERID < 2026000000 that exists in both DBs). It does NOT touch:
     - V2-only columns: FinanceTaxonomyId, SectionId, BusinessUnitId, OnHoldReason,
       CancelledReason, SlaPausedSince*, ExternalRequester* (kept, except SLA-pause is
       cleared for terminal tickets),
     - taxonomy CATEGORYID/SUBCATEGORYID/ITEMID (V2 owns its own taxonomy mapping),
     - identity/creation fields (REQUESTERID, CREATEDTIME, TITLE, DESCRIPTION, ...).
   Idempotent + RE-RUNNABLE (run again any time to re-sync until the old system is off).
   ============================================================================= */
SET NOCOUNT ON;
SET XACT_ABORT ON;
GO

DECLARE @chg TABLE (WOID bigint, oldStatus int, newStatus int);

UPDATE v SET
    v.STATUSID          = o.STATUSID,
    v.RESPONDEDTIME     = o.RESPONDEDTIME,
    v.DUEBYTIME         = o.DUEBYTIME,
    v.COMPLETEDTIME     = o.COMPLETEDTIME,
    v.RESOLVEDTIME      = o.RESOLVEDTIME,
    v.TIMESPENTONREQ    = o.TIMESPENTONREQ,
    v.PRIORITYID        = o.PRIORITYID,
    v.TECHNICIANGROUPID = o.TECHNICIANGROUPID,
    v.TECHNICIANID      = o.TECHNICIANID,
    v.IsScalated        = o.IsScalated,
    v.On_Hold_Reason    = o.On_Hold_Reason,
    v.Resolution        = o.Resolution,
    v.Reason_for_update = o.Reason_for_update,
    v.WO_Close_mode     = o.WO_Close_mode,
    v.Modify_by         = o.Modify_by,
    v.Modify_on         = o.Modify_on,
    v.SlaPausedSince     = CASE WHEN o.STATUSID IN (3,4,602) THEN NULL ELSE v.SlaPausedSince END,
    v.TaskSlaPausedSince = CASE WHEN o.STATUSID IN (3,4,602) THEN NULL ELSE v.TaskSlaPausedSince END
OUTPUT inserted.WORKORDERID, deleted.STATUSID, inserted.STATUSID INTO @chg
FROM FSS_ServiceDesk_V2.dbo.WorkOrder v
JOIN FSS_ServiceDesk.dbo.WorkOrder    o ON o.WORKORDERID = v.WORKORDERID
WHERE v.WORKORDERID < 2026000000
  -- NEVER reopen a V2-terminal ticket from stale OLD state. Once a technician has
  -- Completed/Closed/Cancelled a ticket in V2 (post go-live), V2 is authoritative for
  -- it and the old system's still-In-Progress copy must NOT overwrite it. Without this
  -- guard the mirror reverted 19 real completions back to In Progress on 2026-07-07,
  -- restarting their SLA clocks. Old->V2 still applies in every other direction
  -- (e.g. OLD closed a ticket V2 shows In Progress => V2 gets closed).
  AND NOT (v.STATUSID IN (3,4,602) AND o.STATUSID NOT IN (3,4,602));

-- Audit only the tickets whose STATUS actually changed (keeps history meaningful)
INSERT INTO FSS_ServiceDesk_V2.dbo.WO_update_history (WOID, Field_name, Old_value, New_nValue, Updated_by, Updated_on)
SELECT c.WOID, N'Status', so.STATUSNAME,
       N'State reconciled to ' + sn.STATUSNAME + N' from old system',
       N'reconcile', GETDATE()
FROM @chg c
JOIN FSS_ServiceDesk_V2.dbo.StatusDefinition so ON so.STATUSID = c.oldStatus
JOIN FSS_ServiceDesk_V2.dbo.StatusDefinition sn ON sn.STATUSID = c.newStatus
WHERE c.oldStatus <> c.newStatus;

DELETE FROM FSS_ServiceDesk_V2.dbo.MIG_Log WHERE Step LIKE 'fullsync-%';
INSERT FSS_ServiceDesk_V2.dbo.MIG_Log(Step,Cnt) SELECT 'fullsync-rows',      COUNT(*) FROM @chg;
INSERT FSS_ServiceDesk_V2.dbo.MIG_Log(Step,Cnt) SELECT 'fullsync-statuschg', COUNT(*) FROM @chg WHERE oldStatus<>newStatus;
INSERT FSS_ServiceDesk_V2.dbo.MIG_Log(Step,Cnt) SELECT 'fullsync-closed',     COUNT(*) FROM @chg WHERE oldStatus NOT IN (3,4,602) AND newStatus IN (3,4,602);
INSERT FSS_ServiceDesk_V2.dbo.MIG_Log(Step,Cnt) SELECT 'fullsync-reopened',   COUNT(*) FROM @chg WHERE oldStatus IN (3,4,602) AND newStatus NOT IN (3,4,602);

SELECT
    (SELECT COUNT(*) FROM @chg) AS RowsSynced,
    (SELECT COUNT(*) FROM @chg WHERE oldStatus<>newStatus) AS StatusChanged,
    (SELECT COUNT(*) FROM @chg WHERE oldStatus NOT IN (3,4,602) AND newStatus IN (3,4,602)) AS Closed,
    (SELECT COUNT(*) FROM @chg WHERE oldStatus IN (3,4,602) AND newStatus NOT IN (3,4,602)) AS Reopened;
GO
