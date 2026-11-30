/*  2026-07-17 | Go-live email floor: notify on ACTIVITY, not ticket age
    -----------------------------------------------------------------------------
    PROBLEM
    The outbound go-live floor in usp_FinanceOutbox_FetchPending gated purely on the
    TICKET's creation date (w.CREATEDTIME >= @goLive, 2026-07-07 13:00). Its intent was
    to mute the OLD migrated backlog at go-live. But it also muted REAL work happening
    now: when someone sent an approval, replied, or acted on a task for a ticket that
    happened to be created before the floor and is STILL OPEN, that notification was
    silently suppressed. 79 such notifications (to 24 people) were sitting in 'queued'.

    FIX
    The claim guard now allows a queued row when EITHER:
      (a) the ticket was created after the floor (unchanged), OR
      (b) the ticket is STILL OPEN (STATUSID NOT IN (3,4,602)) AND the notification is a
          fresh workflow event | approval / reply / task + assignment modes.
    Old closure notices (TicketClosed / TicketCancelled / TicketResolved) are NOT in the
    (b) mode list, so the old backlog of closure emails stays suppressed | no spam.

    HARD LEGACY CUTOFF (added 2026-07-17, same day, after a user report):
    Branch (b) additionally requires w.CREATEDTIME >= @legacyCutoff ('2026-01-01'). A
    still-open FY2023/24/25 migrated ticket must NEVER be emailed, even on fresh activity |
    those are dead history and read as old-system spam. Only genuinely current (2026) tickets
    qualify. Note: unrelated legacy-system / SLA-breach emails a user may receive do NOT come
    from this V2 system at all (V2 has no SLA-breach notification mode).

    Applied live on PROD 2026-07-17. Released the 79 pending actionable notifications
    (verified: actionable-open-pre-floor queue 79 -> 0, closure notices held at 837,
    0 failures). The SP body is maintained in
        poller/Finance.GraphPoller/database/sp_financepoller.sql
    which the poller re-applies on every boot | so this guard MUST live in that file.

    Only the claim CTE inside usp_FinanceOutbox_FetchPending changed. Excerpt of the new
    EXISTS guard (see sp_financepoller.sql for the full SP):
*/

/*
          AND EXISTS (SELECT 1 FROM dbo.WorkOrder w
                      WHERE w.WORKORDERID = ob.workOrderId
                        AND (
                              ( w.CREATEDTIME >= @goLive
                                AND NOT (w.STATUSID IN (3,4,602) AND ob.mode IN ('ack','TicketCreated','TicketAssigned')) )
                              OR
                              ( w.STATUSID NOT IN (3,4,602)
                                AND ob.mode IN ('ApprovalRequired','Request_approval','ConversationReply',
                                                'TaskAssigned','TaskRejected','TaskOnHold','TaskApproved',
                                                'AllTasksCompleted','TicketAssigned','TicketReassigned') )
                            ))
*/
