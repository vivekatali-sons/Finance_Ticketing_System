import { useEffect, useMemo, useState } from 'react'
import { useNavigate } from 'react-router'
import { ClipboardCheck, Check, XCircle, Loader2, Users, X, ExternalLink, Download } from 'lucide-react'
import { Card } from '@/components/ui/card'
import { Badge } from '@/components/ui/badge'
import { Button } from '@/components/ui/button'
import { MultiSelect } from '@/components/ui/multi-select'
import { FilterPanel, type FilterPill } from '@/components/FilterPanel'
import { useDarkMode } from '@/hooks/useDarkMode'
import { useToast } from '@/components/ui/toast'
import { formatTicketId } from '@/lib/utils'
import { taskService, type FinanceTask } from '@/services/taskService'
import { approvalService, type PendingTicketApproval, type ApprovalBulkItem } from '@/services/approvalService'
import { ApproveDecisionModal } from '@/components/ApproveDecisionModal'
import { BulkReassignModal } from '@/components/BulkReassignModal'

// ADMIN-only: every pending approval across the org (task-level AND ticket-level),
// showing WHO each one is currently pending on, with approve/reject and bulk
// approver-reassign. The personal "My Approvals" page stays personal.

// A selection key must be unique across BOTH kinds, so prefix it.
const key = (kind: 'task' | 'ticket', id: number) => `${kind}:${id}`

const TYPE_OPTIONS = [{ value: 'task', label: 'Task' }, { value: 'ticket', label: 'Ticket' }]
const nameOptions = (names: (string | undefined | null)[]) =>
  Array.from(new Set(names.filter((n): n is string => !!n))).sort().map(n => ({ value: n, label: n }))

export function AllApprovalsPage() {
  const [tasks, setTasks] = useState<FinanceTask[]>([])
  const [ticketApprovals, setTicketApprovals] = useState<PendingTicketApproval[]>([])
  const [loading, setLoading] = useState(false)
  const [acting, setActing] = useState<number | null>(null)
  const [actingTicket, setActingTicket] = useState<number | null>(null)
  const [decision, setDecision] = useState<{ task: FinanceTask; approved: boolean } | null>(null)
  const [selected, setSelected] = useState<Set<string>>(new Set())
  const [showBulk, setShowBulk] = useState(false)
  // Both endpoints return the full pending set (unpaged), so filtering is client-side.
  // One filter per column: Type | Item/Task | Assigned To | Pending On | Raised By.
  const [search, setSearch] = useState('')
  const [types, setTypes] = useState<(string | number)[]>([])
  const [items, setItems] = useState<(string | number)[]>([])
  const [pendingOn, setPendingOn] = useState<(string | number)[]>([])
  const [assignedTo, setAssignedTo] = useState<(string | number)[]>([])
  const [raisedBy, setRaisedBy] = useState<(string | number)[]>([])
  const [showFilters, setShowFilters] = useState(false)
  const isDark = useDarkMode()
  const navigate = useNavigate()
  const toast = useToast()

  const reload = async () => {
    setLoading(true)
    try {
      const [taskRes, ticketRes] = await Promise.all([
        taskService.pendingApprovalAll(),
        approvalService.pendingAll(),
      ])
      setTasks(taskRes.data || [])
      setTicketApprovals(ticketRes.data || [])
      setSelected(new Set())
    } catch (e) {
      toast.error(e instanceof Error ? e.message : 'Failed to load approvals')
    } finally { setLoading(false) }
  }
  useEffect(() => { reload() /* eslint-disable-next-line react-hooks/exhaustive-deps */ }, [])

  const decideTicket = async (approvalId: number, approved: boolean) => {
    const comments = approved ? undefined : (window.prompt('Reason for rejection (optional):') ?? undefined)
    setActingTicket(approvalId)
    try {
      await approvalService.updateStatus(approvalId, approved ? 'Approved' : 'Rejected', comments)
      toast.success(approved ? 'Ticket approved' : 'Ticket rejected')
      reload()
    } catch (e) { toast.error(e instanceof Error ? e.message : 'Failed to submit decision') }
    finally { setActingTicket(null) }
  }

  const submitDecision = async (remarks: string, signedDocument?: File) => {
    if (!decision) return
    const { task, approved } = decision
    setActing(task.taskId)
    try {
      await taskService.approve(task.taskId, approved, remarks || undefined, signedDocument)
      toast.success(approved ? 'Task approved' : 'Task sent back')
      setDecision(null)
      reload()
    } catch (e) { toast.error(e instanceof Error ? e.message : 'Failed to submit decision') }
    finally { setActing(null) }
  }

  // Filter options come from the FULL loaded set, so a narrowed list never hides
  // the option you would need to widen it again.
  const pendingOnOptions = useMemo(
    () => nameOptions([...tasks.map(t => t.approverName), ...ticketApprovals.map(a => a.approverName)]),
    [tasks, ticketApprovals])
  const assignedToOptions = useMemo(
    () => nameOptions([...tasks.map(t => t.assignedToName), ...ticketApprovals.map(a => a.assignedToName)]),
    [tasks, ticketApprovals])
  const itemOptions = useMemo(
    () => nameOptions([...tasks.map(t => t.title), ...ticketApprovals.map(a => a.ticketTitle || a.categoryName)]),
    [tasks, ticketApprovals])
  const raisedByOptions = useMemo(
    () => nameOptions([...tasks.map(t => t.createdByName), ...ticketApprovals.map(a => a.requesterName)]),
    [tasks, ticketApprovals])

  const q = search.trim().toLowerCase()
  // One predicate per column so the filters mean exactly what the header says.
  const matches = (
    kind: 'task' | 'ticket',
    approver?: string | null, assignee?: string | null,
    item?: string | null, raiser?: string | null,
    haystack: (string | undefined | null)[] = [],
  ) => {
    if (types.length > 0 && !types.includes(kind)) return false
    if (items.length > 0 && !items.includes(item || '')) return false
    if (pendingOn.length > 0 && !pendingOn.includes(approver || '')) return false
    if (assignedTo.length > 0 && !assignedTo.includes(assignee || '')) return false
    if (raisedBy.length > 0 && !raisedBy.includes(raiser || '')) return false
    if (q && !haystack.some(h => (h || '').toLowerCase().includes(q))) return false
    return true
  }

  const shownTasks = tasks.filter(t => matches('task', t.approverName, t.assignedToName, t.title, t.createdByName,
    [t.title, formatTicketId(t.parentWorkOrderId), String(t.taskId), t.approverName, t.assignedToName, t.createdByName, t.categoryName]))
  const shownTicketApprovals = ticketApprovals.filter(a => matches('ticket', a.approverName, a.assignedToName, a.ticketTitle || a.categoryName, a.requesterName,
    [a.ticketTitle, formatTicketId(a.workOrderId), String(a.approvalId), a.approverName, a.assignedToName, a.requesterName, a.categoryName]))

  const loadedTotal = tasks.length + ticketApprovals.length
  const total = shownTasks.length + shownTicketApprovals.length
  const hasFilters = !!q || types.length > 0 || items.length > 0 || pendingOn.length > 0 || assignedTo.length > 0 || raisedBy.length > 0
  const clearFilters = () => { setSearch(''); setTypes([]); setItems([]); setPendingOn([]); setAssignedTo([]); setRaisedBy([]) }

  // Export the FULL filtered set (both endpoints are unpaged, so shown* already holds every
  // matching row — no page cap). Task + ticket approvals merged into one CSV with a Type column.
  const handleExport = () => {
    const fmt = (d?: string | null) => d ? new Date(d).toLocaleString('en-GB', { day: '2-digit', month: 'short', year: 'numeric', hour: '2-digit', minute: '2-digit' }) : ''
    const headers = ['Type', 'Ticket ID', 'Title / Item', 'Pending On', 'Assigned To', 'Raised By', 'Category', 'Created', 'Due Date']
    const rows: (string | number)[][] = [
      ...shownTasks.map(t => ['Task', t.parentWorkOrderId, t.title || '', t.approverName || '', t.assignedToName || '', t.createdByName || '', t.categoryName || '', fmt(t.createdDate), fmt(t.dueDate)]),
      ...shownTicketApprovals.map(a => ['Ticket', a.workOrderId, a.ticketTitle || a.categoryName || '', a.approverName || '', a.assignedToName || '', a.requesterName || '', a.categoryName || '', fmt(a.createdOn), fmt(a.dueDate)]),
    ]
    const csv = '﻿' + [headers, ...rows].map(r => r.map(c => `"${String(c ?? '').replace(/"/g, '""')}"`).join(',')).join('\r\n')
    const blob = new Blob([csv], { type: 'text/csv;charset=utf-8' })
    const url = URL.createObjectURL(blob)
    const a = document.createElement('a'); a.href = url; a.download = `approvals_${new Date().toISOString().split('T')[0]}.csv`; a.click(); URL.revokeObjectURL(url)
  }

  const pills: FilterPill[] = []
  if (types.length)      pills.push({ label: `Type: ${types.join(', ')}`, onClear: () => setTypes([]) })
  if (items.length)      pills.push({ label: `Item/Task: ${items.length === 1 ? items[0] : `${items.length} selected`}`, onClear: () => setItems([]) })
  if (assignedTo.length) pills.push({ label: `Assigned To: ${assignedTo.length === 1 ? assignedTo[0] : `${assignedTo.length} selected`}`, onClear: () => setAssignedTo([]) })
  if (pendingOn.length)  pills.push({ label: `Pending On: ${pendingOn.length === 1 ? pendingOn[0] : `${pendingOn.length} selected`}`, onClear: () => setPendingOn([]) })
  if (raisedBy.length)   pills.push({ label: `Raised By: ${raisedBy.length === 1 ? raisedBy[0] : `${raisedBy.length} selected`}`, onClear: () => setRaisedBy([]) })

  // Only ever select what is visible, so a hidden row can never be silently reassigned.
  const allKeys = [...shownTasks.map(t => key('task', t.taskId)), ...shownTicketApprovals.map(a => key('ticket', a.approvalId))]
  const allChecked = allKeys.length > 0 && allKeys.every(k => selected.has(k))
  const toggleAll = () => setSelected(allChecked ? new Set() : new Set(allKeys))
  const toggleOne = (k: string) => setSelected(prev => { const n = new Set(prev); n.has(k) ? n.delete(k) : n.add(k); return n })

  // Narrowing the filters must drop now-hidden rows out of the selection.
  useEffect(() => {
    setSelected(prev => {
      const visible = new Set(allKeys)
      const next = new Set(Array.from(prev).filter(k => visible.has(k)))
      return next.size === prev.size ? prev : next
    })
    /* eslint-disable-next-line react-hooks/exhaustive-deps */
  }, [q, types, items, pendingOn, assignedTo, raisedBy, tasks, ticketApprovals])

  // Map the selection back into typed items the server can route to the right SP.
  const bulkItems: ApprovalBulkItem[] = Array.from(selected).map(k => {
    const [kind, id] = k.split(':')
    return { kind: kind as 'task' | 'ticket', id: Number(id) }
  })

  const rowBg = (i: number, sel: boolean) =>
    sel ? (isDark ? 'rgba(212,175,90,0.08)' : '#FFFBEB') : i % 2 === 1 ? (isDark ? 'rgba(255,255,255,0.01)' : '#FAFBFD') : 'transparent'

  return (
    <div className="flex flex-col gap-5 min-h-0 h-[calc(100vh-6rem)] sm:h-[calc(100vh-7rem)]">
      <div className="shrink-0 flex items-start justify-between gap-3">
        <div>
          <h1 className="text-[22px] font-semibold text-foreground tracking-tight">All Approvals</h1>
          <p className="text-[13px] text-muted-foreground mt-0.5">
            Every approval pending across the organisation, who it is waiting on, and who the work is assigned to.
            {loadedTotal > 0 && ` Showing ${total} of ${loadedTotal} pending.`}
          </p>
        </div>
        <Button variant="outline" size="sm" className="h-9 text-[13px] gap-2 shrink-0" onClick={handleExport} disabled={total === 0}>
          <Download className="h-3.5 w-3.5" /> Export
        </Button>
      </div>

      <div className="shrink-0"><FilterPanel
        search={search}
        onSearchChange={setSearch}
        searchPlaceholder="Search by ticket, task, category or person..."
        open={showFilters}
        onToggle={() => setShowFilters(v => !v)}
        pills={pills}
        onResetAll={clearFilters}
      >
        <div className="w-[150px]">
          <MultiSelect values={types} onChange={setTypes} options={TYPE_OPTIONS} placeholder="All Types" />
        </div>
        <div className="w-[220px]">
          <MultiSelect values={items} onChange={setItems} options={itemOptions} placeholder="All Items / Tasks" searchable />
        </div>
        <div className="w-[200px]">
          <MultiSelect values={assignedTo} onChange={setAssignedTo} options={assignedToOptions} placeholder="All Assigned To" searchable />
        </div>
        <div className="w-[200px]">
          <MultiSelect values={pendingOn} onChange={setPendingOn} options={pendingOnOptions} placeholder="All Pending On" searchable />
        </div>
        <div className="w-[200px]">
          <MultiSelect values={raisedBy} onChange={setRaisedBy} options={raisedByOptions} placeholder="All Raised By" searchable />
        </div>
      </FilterPanel></div>

      <Card className="flex-1 min-h-0 flex flex-col overflow-hidden" style={{ boxShadow: '0 1px 2px rgba(0,0,0,0.04), 0 3px 10px rgba(0,0,0,0.05)' }}>
        <div className="flex-1 min-h-0 overflow-auto">
          <table className="w-full min-w-[1220px]">
            <thead className="sticky top-0 z-10 [&_th]:bg-card">
              <tr style={{ borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0'}` }}>
                <th className="py-2.5 px-4 pl-5 w-10">
                  <input type="checkbox" checked={allChecked} onChange={toggleAll} className="cursor-pointer" aria-label="Select all" />
                </th>
                {['Type', 'ID', 'Ticket', 'Item / Task', 'Assigned To', 'Pending On', 'Raised By', 'Actions'].map(c => (
                  <th key={c} className="text-left py-2.5 px-4 text-[10px] font-semibold uppercase text-muted-foreground tracking-wider">{c}</th>
                ))}
              </tr>
            </thead>
            <tbody>
              {loading ? (
                Array.from({ length: 4 }).map((_, i) => (
                  <tr key={i}><td colSpan={9} className="py-3.5 px-4"><div className="h-4 rounded bg-muted/60 animate-pulse" /></td></tr>
                ))
              ) : total === 0 ? (
                <tr><td colSpan={9} className="py-12 text-center text-[13px] text-muted-foreground">
                  <ClipboardCheck className="h-8 w-8 mx-auto mb-2 text-muted-foreground/40" />
                  {hasFilters ? 'No approvals match these filters.' : 'Nothing is pending approval.'}
                </td></tr>
              ) : (
                <>
                  {/* Task-level approvals — pending on the task's configured approver */}
                  {shownTasks.map((t, i) => {
                    const k = key('task', t.taskId)
                    return (
                      <tr key={k} style={{ borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.03)' : '#F1F5F9'}`, backgroundColor: rowBg(i, selected.has(k)) }} className="hover:bg-accent/20 transition-colors">
                        <td className="py-3 px-4 pl-5"><input type="checkbox" checked={selected.has(k)} onChange={() => toggleOne(k)} className="cursor-pointer" /></td>
                        <td className="py-3 px-4"><Badge variant="info">Task</Badge></td>
                        <td className="py-3 px-4 text-[12px] font-semibold text-info tabular-nums">#{t.taskId}</td>
                        <td className="py-3 px-4 text-[12px] text-foreground tabular-nums whitespace-nowrap">{formatTicketId(t.parentWorkOrderId)}</td>
                        <td className="py-3 px-4 text-[13px] font-medium text-foreground">{t.title}</td>
                        {/* WHO the work sits with */}
                        <td className="py-3 px-4 text-[12px] font-medium text-foreground whitespace-nowrap">{t.assignedToName || '-'}</td>
                        {/* WHO the approval is waiting on */}
                        <td className="py-3 px-4 text-[12px] font-medium text-foreground whitespace-nowrap">{t.approverName || '-'}</td>
                        <td className="py-3 px-4 text-[12px] text-muted-foreground whitespace-nowrap">{t.createdByName || '-'}</td>
                        <td className="py-3 px-4">
                          <div className="flex items-center gap-1.5">
                            <Button size="sm" variant="outline" className="h-7 text-[11px] px-2.5 gap-1" disabled={acting === t.taskId}
                              onClick={() => setDecision({ task: t, approved: true })}>
                              {acting === t.taskId ? <Loader2 className="h-3 w-3 animate-spin" /> : <Check className="h-3 w-3" />} Approve
                            </Button>
                            <Button size="sm" variant="outline" className="h-7 text-[11px] px-2.5 gap-1" disabled={acting === t.taskId}
                              onClick={() => setDecision({ task: t, approved: false })}>
                              <XCircle className="h-3 w-3" /> Reject
                            </Button>
                            <button title="Open task" onClick={() => navigate(`/tasks/${t.taskId}`)} className="flex h-7 w-7 items-center justify-center rounded-md border text-muted-foreground hover:text-foreground hover:bg-accent/50"><ExternalLink className="h-3.5 w-3.5" /></button>
                          </div>
                        </td>
                      </tr>
                    )
                  })}
                  {/* Ticket-level "Send for Approval" requests — pending on WO_approvals.ApproverName */}
                  {shownTicketApprovals.map((a, i) => {
                    const k = key('ticket', a.approvalId)
                    return (
                      <tr key={k} style={{ borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.03)' : '#F1F5F9'}`, backgroundColor: rowBg(shownTasks.length + i, selected.has(k)) }} className="hover:bg-accent/20 transition-colors">
                        <td className="py-3 px-4 pl-5"><input type="checkbox" checked={selected.has(k)} onChange={() => toggleOne(k)} className="cursor-pointer" /></td>
                        <td className="py-3 px-4"><Badge variant="warning">Ticket</Badge></td>
                        <td className="py-3 px-4 text-[12px] font-semibold text-info tabular-nums">#{a.approvalId}</td>
                        <td className="py-3 px-4 text-[12px] text-foreground tabular-nums whitespace-nowrap">{formatTicketId(a.workOrderId)}</td>
                        <td className="py-3 px-4 text-[13px] font-medium text-foreground">{a.ticketTitle || a.categoryName || '-'}</td>
                        <td className="py-3 px-4 text-[12px] font-medium text-foreground whitespace-nowrap">{a.assignedToName || '-'}</td>
                        <td className="py-3 px-4 text-[12px] font-medium text-foreground whitespace-nowrap">{a.approverName || '-'}</td>
                        <td className="py-3 px-4 text-[12px] text-muted-foreground whitespace-nowrap">{a.requesterName || '-'}</td>
                        <td className="py-3 px-4">
                          <div className="flex items-center gap-1.5">
                            <Button size="sm" variant="outline" className="h-7 text-[11px] px-2.5 gap-1" disabled={actingTicket === a.approvalId}
                              onClick={() => decideTicket(a.approvalId, true)}>
                              {actingTicket === a.approvalId ? <Loader2 className="h-3 w-3 animate-spin" /> : <Check className="h-3 w-3" />} Approve
                            </Button>
                            <Button size="sm" variant="outline" className="h-7 text-[11px] px-2.5 gap-1" disabled={actingTicket === a.approvalId}
                              onClick={() => decideTicket(a.approvalId, false)}>
                              <XCircle className="h-3 w-3" /> Reject
                            </Button>
                            <button title="Open ticket" onClick={() => navigate(`/tickets/${a.workOrderId}`)} className="flex h-7 w-7 items-center justify-center rounded-md border text-muted-foreground hover:text-foreground hover:bg-accent/50"><ExternalLink className="h-3.5 w-3.5" /></button>
                          </div>
                        </td>
                      </tr>
                    )
                  })}
                </>
              )}
            </tbody>
          </table>
        </div>
      </Card>

      {selected.size > 0 && (
        <div className="fixed bottom-6 left-1/2 -translate-x-1/2 z-40 flex items-center gap-3 rounded-xl border bg-card px-4 py-2.5 shadow-xl">
          <span className="text-[12px] font-medium text-foreground tabular-nums">{selected.size} selected</span>
          <button onClick={() => setSelected(new Set())} className="text-[12px] text-muted-foreground hover:text-foreground flex items-center gap-1"><X className="h-3.5 w-3.5" /> Clear</button>
          <Button size="sm" onClick={() => setShowBulk(true)} className="gap-1.5 h-8 text-[12px]"><Users className="h-3.5 w-3.5" /> Reassign approver ({selected.size})</Button>
        </div>
      )}

      {showBulk && (
        <BulkReassignModal
          mode="approval"
          approvalItems={bulkItems}
          onClose={() => setShowBulk(false)}
          onDone={() => { setShowBulk(false); reload() }}
        />
      )}

      {decision && (
        <ApproveDecisionModal
          mode={decision.approved ? 'approve' : 'reject'}
          taskId={decision.task.taskId}
          taskTitle={decision.task.title}
          completionRemarks={decision.task.completionRemarks}
          submitting={acting === decision.task.taskId}
          onConfirm={submitDecision}
          onClose={() => setDecision(null)}
        />
      )}
    </div>
  )
}
