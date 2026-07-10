/* =============================================================================
   2026-07-07  Reconcile CLOSED status of migrated tickets from the old system
   -----------------------------------------------------------------------------
   The old->V2 catch-up snapshots STATUSID at migration time. The old system keeps
   working tickets AFTER they're migrated, so tickets it later Closed(3)/Completed(4)
   still show In Progress / On-Hold / Unassigned (and "Overdue") in V2. Reported by
   users: e.g. #123796/#123802/#123844/#123846 = Closed in old, In Progress in V2.

   This syncs closure (status + resolved/completed time + resolution) from the old DB
   for MIG_DeltaSet tickets, ONLY in the CLOSING direction: it closes V2 tickets that
   the old system has closed, and NEVER reopens a ticket already closed in V2.
   Idempotent + RE-RUNNABLE (run again to pick up newly-closed old tickets until the
   old system is retired). Writes an audit row per ticket to WO_update_history.
   ============================================================================= */
SET NOCOUNT ON;
SET XACT_ABORT ON;
GO

DECLARE @upd TABLE (WOID bigint, oldStatus int, newStatus int);

UPDATE v
SET v.STATUSID           = o.STATUSID,
    v.RESOLVEDTIME        = o.RESOLVEDTIME,
    v.COMPLETEDTIME       = o.COMPLETEDTIME,
    v.Resolution          = COALESCE(NULLIF(o.Resolution, N''), v.Resolution),
    v.WO_Close_mode       = o.WO_Close_mode,
    v.SlaPausedSince      = NULL,
    v.TaskSlaPausedSince  = NULL
OUTPUT inserted.WORKORDERID, deleted.STATUSID, inserted.STATUSID INTO @upd
FROM FSS_ServiceDesk_V2.dbo.WorkOrder v
JOIN FSS_ServiceDesk.dbo.WorkOrder      o  ON o.WORKORDERID  = v.WORKORDERID
WHERE v.WORKORDERID < 2026000000        -- ALL branched/migrated tickets (not just MIG_DeltaSet); excludes V2-native 2026xxxxxx
  AND o.STATUSID IN (3, 4, 602)         -- old is Closed / Completed / Cancelled
  AND v.STATUSID NOT IN (3, 4, 602);    -- v2 still open -> bring it in line (never reopen)

INSERT INTO FSS_ServiceDesk_V2.dbo.WO_update_history (WOID, Field_name, Old_value, New_nValue, Updated_by, Updated_on)
SELECT u.WOID, N'Status',
       so.STATUSNAME,
       N'Reconciled to ' + sn.STATUSNAME + N' from old system (was open due to point-in-time migration)',
       N'migration', GETDATE()
FROM @upd u
JOIN FSS_ServiceDesk_V2.dbo.StatusDefinition so ON so.STATUSID = u.oldStatus
JOIN FSS_ServiceDesk_V2.dbo.StatusDefinition sn ON sn.STATUSID = u.newStatus;

DELETE FROM FSS_ServiceDesk_V2.dbo.MIG_Log WHERE Step = 'reconcile-closed';
INSERT FSS_ServiceDesk_V2.dbo.MIG_Log(Step, Cnt) SELECT 'reconcile-closed', COUNT(*) FROM @upd;

SELECT COUNT(*) AS Reconciled FROM @upd;
GO
