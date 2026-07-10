/* =============================================================================
   2026-07-09  On-Hold tickets must NOT be flagged OVERDUE (SLA is paused)
   -----------------------------------------------------------------------------
   BUG (ticket 2026-000223, On Hold, due 08-Jul, showing OVERDUE on detail page
        AND counted in the dashboard "Overdue" tile):

     Every overdue computation gated on  s.ISPENDING = 1.
     StatusDefinition.ISPENDING is TRUE for On Hold (status 2) -- On Hold is still
     an "open/pending" status -- so a paused ticket past its due date was wrongly
     flagged overdue. The existing  TaskSlaPausedSince IS NULL  guard only excludes
     TASK-paused tickets, not STATUS = On Hold.

   FIX: add  AND w.STATUSID <> 2  (On Hold = paused, clock stopped) to every
   overdue / SLA-breach predicate. Applied LIVE to FSS_ServiceDesk_V2 and verified:
     - ticket 223 IsOverdue 1 -> 0
     - dashboard OverdueTickets logic 599 -> 381  (218 On-Hold tickets were wrongly counted)
     - notification bell + contract-tracking overdue: 0 On-Hold tickets remain

   SPs patched (predicate count):
     usp_WorkOrder_List ............... 6  (IsOverdue column, @KpiOverdue, @Overdue filter, SLABreached)
     usp_Dashboard_Summary ............ 5  (OverdueTickets tile + SlaBreachPercent)
     usp_Dashboard_TicketDrilldown .... 1
     usp_WorkOrder_Alerts ............. IsOverdue column + WHERE (paused tickets no longer alert)
     usp_ContractTracking_List ........ 2  (@OverdueCount OUTPUT + IsOverdue column)

   Predicate shape, before -> after (representative):
     ... AND s.ISPENDING = 1 AND w.TaskSlaPausedSince IS NULL
     ... AND s.ISPENDING = 1 AND w.TaskSlaPausedSince IS NULL AND w.STATUSID <> 2 /*Onhold=paused, not overdue*/

   PAIRED BACKEND CHANGE (needs deploy) -- backend/Models/DTOs/WorkOrderDTOs.cs:
     The ticket LIST item + DETAIL DTOs compute IsOverdue in C# (read-only property,
     so the SP column is ignored for those). Both were  DueDate < Now  with no / wrong
     status check (detail excluded only status 4). Changed BOTH to:
        IsOverdue => DueDate.HasValue && DueDate < DateTime.Now && StatusId == 1
     i.e. overdue only while the SLA clock is actually running (In Progress). This is
     what fixes the OVERDUE badge on the ticket DETAIL page; it ships with the deploy.

   NOTE: this migration is a RECORD of the live patch. The SPs were altered in place
   via OBJECT_DEFINITION + surgical predicate insertion; see the fix scripts. Re-running
   the insertion is idempotent (the guard  <> 2  is only added where absent).
   ============================================================================= */
