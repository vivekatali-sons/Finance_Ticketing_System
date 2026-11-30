import { useEffect, useMemo, useState } from 'react'
import { useNavigate } from 'react-router'
import { ClipboardCheck, Clock, ExternalLink, Loader2, AlertTriangle, History, Search, Download } from 'lucide-react'
import { Card } from '@/components/ui/card'
import { Input } from '@/components/ui/input'
import { Badge } from '@/components/ui/badge'
import { Button } from '@/components/ui/button'
import { cn, formatTicketId } from '@/lib/utils'
import { useDarkMode } from '@/hooks/useDarkMode'
import { useToast } from '@/components/ui/toast'
import { useAuth } from '@/context/AuthContext'
import { taskService } from '@/services/taskService'
import type { FinanceTask } from '@/services/taskService'
import { api, apiUrl } from '@/services/api'
import { ApproveDecisionModal } from '@/components/ApproveDecisionModal'

// Ticket-level approval (Send for Approval) awaiting the current user.
interface PendingTicketApproval {
  approvalId: number; workOrderId: number; ticketTitle?: string
  requesterName?: string; categoryName?: string; dueDate?: string
}

// My Approvals — everything awaiting the current user's approval. Today that's
// task completions (round-robin / section-mapped approver); ticket and other
// approvals can be folded into this same page later.
export function MyApprovalsPage() {
  const [tab, setTab] = useState<'pending' | 'history'>('pending')
  const [tasks, setTasks] = useState<FinanceTask[]>([])
  const [ticketApprovals, setTicketApprovals] = useState<PendingTicketApproval[]>([])
  const [history, setHistory] = useState<FinanceTask[]>([])
  const [loading, setLoading] = useState(false)
  const [acting, setActing] = useState<number | null>(null)
  const [actingTicket, setActingTicket] = useState<number | null>(null)
  const [decision, setDecision] = useState<{ task: FinanceTask; approved: boolean } | null>(null)
  const [search, setSearch] = useState('')
  const isDark = useDarkMode()
  const navigate = useNavigate()
  const toast = useToast()
  const { user } = useAuth()

  const reload = async () => {
    setLoading(true)
    try {
      if (tab === 'history') {
        // Everything THIS user has decided (approved / rejected), newest first.
        // pageSize is lifted high so search + export cover the FULL history, not a page.
        const res = await taskService.approvalHistory({ approverUserId: user?.userId, pageSize: 100000 })
        setHistory(res.data?.items || [])
      } else {
        // Both task approvals AND ticket-level (Send for Approval) requests awaiting me.
        const [taskRes, ticketRes] = await Promise.all([
          taskService.pendingApproval(),
          fetch(apiUrl('/approvals/pending'), { headers: { Authorization: `Bearer ${localStorage.getItem('token')}` } }).then(r => r.json()).catch(() => ({ data: [] })),
        ])
        if (taskRes.data) setTasks(taskRes.data)
        setTicketApprovals(ticketRes?.data || [])
      }
    } catch (e) {
      toast.error(e instanceof Error ? e.message : 'Failed to load approvals')
    } finally { setLoading(false) }
  }
  useEffect(() => { reload() /* eslint-disable-next-line react-hooks/exhaustive-deps */ }, [tab])

  // Approve / reject a ticket-level approval (no signed doc; optional comment on reject).
  const decideTicket = async (approvalId: number, approved: boolean) => {
    const comments = approved ? undefined : (window.prompt('Reason for rejection (optional):') ?? undefined)
    setActingTicket(approvalId)
    try {
      await api.post(`/approvals/${approvalId}/status`, { status: approved ? 'Approved' : 'Rejected', comments })
      toast.success(approved ? 'Ticket approved' : 'Ticket rejected')
      reload()
    } catch (e) {
      toast.error(e instanceof Error ? e.message : 'Failed to submit decision')
    } finally { setActingTicket(null) }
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
    } catch (e) {
      toast.error(e instanceof Error ? e.message : 'Failed to submit decision')
    } finally { setActing(null) }
  }

  // Client-side search over the fully-loaded rows (pending returns all; history is loaded whole).
  const q = search.trim().toLowerCase()
  const taskMatch = (t: FinanceTask) => !q || [t.taskId, t.parentWorkOrderId, t.title, t.categoryName, t.itemName, t.assignedToName, t.parentTicketTitle, t.approvalStatus, t.approvalRemarks]
    .some(v => v != null && String(v).toLowerCase().includes(q))
  const ticketMatch = (a: PendingTicketApproval) => !q || [a.approvalId, a.workOrderId, a.ticketTitle, a.categoryName, a.requesterName]
    .some(v => v != null && String(v).toLowerCase().includes(q))
  const shownTasks = useMemo(() => tasks.filter(taskMatch), [tasks, q])
  const shownTicketApprovals = useMemo(() => ticketApprovals.filter(ticketMatch), [ticketApprovals, q])
  const shownHistory = useMemo(() => history.filter(taskMatch), [history, q])

  // Export the CURRENT tab's shown rows to CSV (client-side — the rows are already the full set).
  const csvCell = (v: unknown) => {
    const s = v == null ? '' : String(v)
    return /[",\r\n]/.test(s) ? `"${s.replace(/"/g, '""')}"` : s
  }
  const download = (name: string, headers: string[], rows: unknown[][]) => {
    const body = [headers, ...rows].map(r => r.map(csvCell).join(',')).join('\r\n')
    const blob = new Blob(['﻿' + body], { type: 'text/csv;charset=utf-8' })
    const url = URL.createObjectURL(blob); const a = document.createElement('a')
    a.href = url; a.download = name; a.click(); URL.revokeObjectURL(url)
  }
  const handleExport = () => {
    const today = new Date().toISOString().split('T')[0]
    if (tab === 'history') {
      if (shownHistory.length === 0) return
      download(`my_approvals_history_${today}.csv`,
        ['#', 'Task ID', 'Ticket', 'Task', 'Solver', 'Decision', 'Decided On', 'Remarks'],
        shownHistory.map((t, i) => [i + 1, t.taskId, formatTicketId(t.parentWorkOrderId), t.title, t.assignedToName,
          t.approvalStatus, t.approvalDate ? new Date(t.approvalDate).toLocaleString('en-GB') : '', t.approvalRemarks]))
    } else {
      const rows = [
        ...shownTasks.map(t => ['Task', t.taskId, formatTicketId(t.parentWorkOrderId), t.title, t.categoryName, t.itemName, t.assignedToName, t.dueDate ? new Date(t.dueDate).toLocaleDateString('en-GB') : '']),
        ...shownTicketApprovals.map(a => ['Ticket', '', formatTicketId(a.workOrderId), a.ticketTitle || '', a.categoryName, '', a.requesterName, a.dueDate ? new Date(a.dueDate).toLocaleDateString('en-GB') : '']),
      ]
      if (rows.length === 0) return
      download(`my_approvals_pending_${today}.csv`,
        ['Type', 'Task ID', 'Ticket', 'Item / Task', 'Category', 'Item', 'Completed by / Requester', 'Due'],
        rows)
    }
  }
  const exportCount = tab === 'history' ? shownHistory.length : shownTasks.length + shownTicketApprovals.length

  return (
    <div className="space-y-5">
      <div className="flex items-center justify-between flex-wrap gap-3">
        <div>
          <h1 className="text-[22px] font-semibold text-foreground tracking-tight">My Approvals</h1>
          <p className="text-[13px] text-muted-foreground mt-0.5">
            {tab === 'pending'
              ? <>Items awaiting your approval. {(tasks.length + ticketApprovals.length) > 0 && `${tasks.length + ticketApprovals.length} pending.`}</>
              : 'Tasks you have approved or rejected.'}
          </p>
        </div>
        <div className="inline-flex rounded-lg border border-input bg-card p-0.5 shadow-sm">
          {([['pending', 'Awaiting'], ['history', 'History']] as const).map(([k, lbl]) => (
            <button key={k} onClick={() => setTab(k)}
              className={cn('px-3.5 h-8 text-[12px] font-medium rounded-md transition-colors cursor-pointer inline-flex items-center gap-1.5',
                tab === k ? 'bg-gold/15 text-foreground' : 'text-muted-foreground hover:text-foreground')}>
              {k === 'history' && <History className="h-3.5 w-3.5" />} {lbl}
            </button>
          ))}
        </div>
      </div>

      {/* Toolbar: search + export (operate on the active tab's rows) */}
      <div className="flex items-center gap-3 flex-wrap">
        <div className="relative flex-1 min-w-[220px] max-w-md">
          <Search className="absolute left-3.5 top-1/2 -translate-y-1/2 h-4 w-4 text-muted-foreground/40" />
          <Input placeholder="Search by task ID, ticket, title, category, solver…" value={search} onChange={e => setSearch(e.target.value)}
            className="pl-10 h-9 text-[13px] rounded-lg shadow-sm" />
        </div>
        <span className="text-[12px] text-muted-foreground tabular-nums">{exportCount} {exportCount === 1 ? 'row' : 'rows'}</span>
        <Button variant="outline" size="sm" onClick={handleExport} disabled={exportCount === 0}
          className="h-9 gap-1.5 shrink-0 ml-auto"><Download className="h-3.5 w-3.5" /> Export</Button>
      </div>

      {tab === 'history' ? (
      <Card style={{ boxShadow: '0 1px 2px rgba(0,0,0,0.04), 0 3px 10px rgba(0,0,0,0.05)' }}>
        <div className="overflow-x-auto overflow-y-auto max-h-[70vh]">
          <table className="w-full">
            <thead className="sticky top-0 z-10 [&_th]:bg-card">
              <tr style={{ borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0'}` }}>
                {['#', 'Task ID', 'Ticket', 'Task', 'Solver', 'Decision', 'Decided On', 'Remarks'].map(col => (
                  <th key={col} className="text-left py-2.5 px-4 text-[10px] font-semibold uppercase text-muted-foreground tracking-wider first:pl-5">{col}</th>
                ))}
              </tr>
            </thead>
            <tbody>
              {shownHistory.map((t, i) => (
                <tr key={t.taskId} className="transition-colors hover:bg-accent/20 cursor-pointer"
                  onClick={() => navigate(`/tickets/${t.parentWorkOrderId}`)}
                  style={{ borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.03)' : '#F1F5F9'}`, backgroundColor: i % 2 === 1 ? (isDark ? 'rgba(255,255,255,0.01)' : '#FAFBFD') : 'transparent' }}>
                  <td className="py-3 px-4 pl-5 text-[12px] text-muted-foreground/50 tabular-nums">{i + 1}</td>
                  <td className="py-3 px-4 text-[12px] font-semibold text-info tabular-nums">#{t.taskId}</td>
                  <td className="py-3 px-4 text-[12px] text-info tabular-nums">{formatTicketId(t.parentWorkOrderId)}</td>
                  <td className="py-3 px-4 text-[13px] font-medium text-foreground max-w-[220px] truncate" title={t.title}>{t.title}</td>
                  <td className="py-3 px-4 text-[12px] text-foreground">{t.assignedToName || '-'}</td>
                  <td className="py-3 px-4"><Badge variant={t.approvalStatus === 'Approved' ? 'success' : t.approvalStatus === 'Rejected' ? 'danger' : 'muted'}>{t.approvalStatus || '-'}</Badge></td>
                  <td className="py-3 px-4 text-[12px] text-muted-foreground tabular-nums whitespace-nowrap">{t.approvalDate ? new Date(t.approvalDate).toLocaleString('en-GB', { day: '2-digit', month: 'short', year: 'numeric', hour: 'numeric', minute: '2-digit', hour12: true }) : '-'}</td>
                  <td className="py-3 px-4 text-[12px] text-muted-foreground max-w-[260px] truncate" title={t.approvalRemarks || ''}>{t.approvalRemarks || '-'}</td>
                </tr>
              ))}
              {!loading && shownHistory.length === 0 && (
                <tr><td colSpan={8} className="py-12 text-center text-[13px] text-muted-foreground">
                  <History className="h-8 w-8 mx-auto mb-2 text-muted-foreground/40" />
                  {q ? 'No decisions match your search.' : "You haven't approved or rejected anything yet."}
                </td></tr>
              )}
              {loading && (<tr><td colSpan={8} className="py-10 text-center"><Loader2 className="h-5 w-5 animate-spin mx-auto text-muted-foreground" /></td></tr>)}
            </tbody>
          </table>
        </div>
      </Card>
      ) : (
      <Card style={{ boxShadow: '0 1px 2px rgba(0,0,0,0.04), 0 3px 10px rgba(0,0,0,0.05)' }}>
        <div className="overflow-x-auto overflow-y-auto max-h-[70vh]">
          <table className="w-full">
            <thead className="sticky top-0 z-10 [&_th]:bg-card">
              <tr style={{ borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0'}` }}>
                {['#', 'Task ID', 'Type', 'Item / Task', 'Ticket', 'Category / Item', 'Completed by', 'Due', ''].map(col => (
                  <th key={col || 'a'} className="text-left py-2.5 px-4 text-[10px] font-semibold uppercase text-muted-foreground tracking-wider first:pl-5">{col}</th>
                ))}
              </tr>
            </thead>
            <tbody>
              {shownTasks.map((t, i) => (
                <tr key={t.taskId} className="transition-colors hover:bg-accent/20"
                  style={{ borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.03)' : '#F1F5F9'}`, backgroundColor: i % 2 === 1 ? (isDark ? 'rgba(255,255,255,0.01)' : '#FAFBFD') : 'transparent' }}>
                  <td className="py-3 px-4 pl-5 text-[12px] text-muted-foreground/50 tabular-nums">{i + 1}</td>
                  <td className="py-3 px-4 text-[12px] font-semibold text-info tabular-nums">#{t.taskId}</td>
                  <td className="py-3 px-4"><Badge variant="info">Task</Badge></td>
                  <td className="py-3 px-4">
                    <p className="text-[13px] font-medium text-foreground">{t.title}</p>
                    {t.completionRemarks && <p className="text-[11px] text-foreground/70 line-clamp-2 max-w-[280px]"><span className="text-muted-foreground">Remarks:</span> {t.completionRemarks}</p>}
                  </td>
                  <td className="py-3 px-4">
                    <button onClick={() => navigate(`/tickets/${t.parentWorkOrderId}`)} className="flex items-center gap-1 text-[12px] text-info hover:underline cursor-pointer">
                      {formatTicketId(t.parentWorkOrderId)} <ExternalLink className="h-2.5 w-2.5" />
                    </button>
                    {t.parentTicketTitle && <p className="text-[11px] text-muted-foreground line-clamp-1 max-w-[200px]">{t.parentTicketTitle}</p>}
                  </td>
                  <td className="py-3 px-4">
                    <p className="text-[12px] text-foreground">{t.categoryName || '-'}</p>
                    <p className="text-[11px] text-muted-foreground">{t.itemName || ''}</p>
                  </td>
                  <td className="py-3 px-4 text-[12px] text-foreground">{t.assignedToName || '-'}</td>
                  <td className="py-3 px-4">
                    {t.dueDate ? (
                      <span className={cn('flex items-center gap-1 text-[12px] tabular-nums', t.isOverdue && 'text-destructive font-medium')}>
                        <Clock className="h-3 w-3" /> {new Date(t.dueDate).toLocaleDateString('en-GB', { day: '2-digit', month: 'short' })}
                        {t.isOverdue && <AlertTriangle className="h-3 w-3" />}
                      </span>
                    ) : <span className="text-[11px] text-muted-foreground/60">-</span>}
                  </td>
                  <td className="py-3 px-4">
                    <div className="flex items-center gap-1.5">
                      <Button size="sm" disabled={acting === t.taskId} onClick={() => setDecision({ task: t, approved: true })} className="h-7 text-[11px] px-2" style={{ background: 'var(--color-success, #16A34A)', color: 'white' }}>
                        {acting === t.taskId ? <Loader2 className="h-3 w-3 animate-spin" /> : 'Approve'}
                      </Button>
                      <Button size="sm" variant="outline" disabled={acting === t.taskId} onClick={() => setDecision({ task: t, approved: false })} className="h-7 text-[11px] px-2 text-destructive border-destructive/40">Reject</Button>
                    </div>
                  </td>
                </tr>
              ))}
              {/* Ticket-level approvals (Send for Approval) */}
              {shownTicketApprovals.map((a, i) => (
                <tr key={`tk-${a.approvalId}`} className="transition-colors hover:bg-accent/20"
                  style={{ borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.03)' : '#F1F5F9'}`, backgroundColor: (shownTasks.length + i) % 2 === 1 ? (isDark ? 'rgba(255,255,255,0.01)' : '#FAFBFD') : 'transparent' }}>
                  <td className="py-3 px-4 pl-5 text-[12px] text-muted-foreground/50 tabular-nums">{shownTasks.length + i + 1}</td>
                  <td className="py-3 px-4 text-[12px] text-muted-foreground/50">-</td>
                  <td className="py-3 px-4"><Badge variant="warning">Ticket</Badge></td>
                  <td className="py-3 px-4"><p className="text-[13px] font-medium text-foreground">{a.ticketTitle || `Ticket ${formatTicketId(a.workOrderId)}`}</p></td>
                  <td className="py-3 px-4">
                    <button onClick={() => navigate(`/tickets/${a.workOrderId}`)} className="flex items-center gap-1 text-[12px] text-info hover:underline cursor-pointer">
                      {formatTicketId(a.workOrderId)} <ExternalLink className="h-2.5 w-2.5" />
                    </button>
                  </td>
                  <td className="py-3 px-4"><p className="text-[12px] text-foreground">{a.categoryName || '-'}</p></td>
                  <td className="py-3 px-4 text-[12px] text-foreground">{a.requesterName || '-'}</td>
                  <td className="py-3 px-4">
                    {a.dueDate ? <span className="flex items-center gap-1 text-[12px] tabular-nums"><Clock className="h-3 w-3" /> {new Date(a.dueDate).toLocaleDateString('en-GB', { day: '2-digit', month: 'short' })}</span> : <span className="text-[11px] text-muted-foreground/60">-</span>}
                  </td>
                  <td className="py-3 px-4">
                    <div className="flex items-center gap-1.5">
                      <Button size="sm" disabled={actingTicket === a.approvalId} onClick={() => decideTicket(a.approvalId, true)} className="h-7 text-[11px] px-2" style={{ background: 'var(--color-success, #16A34A)', color: 'white' }}>
                        {actingTicket === a.approvalId ? <Loader2 className="h-3 w-3 animate-spin" /> : 'Approve'}
                      </Button>
                      <Button size="sm" variant="outline" disabled={actingTicket === a.approvalId} onClick={() => decideTicket(a.approvalId, false)} className="h-7 text-[11px] px-2 text-destructive border-destructive/40">Reject</Button>
                    </div>
                  </td>
                </tr>
              ))}
              {!loading && shownTasks.length === 0 && shownTicketApprovals.length === 0 && (
                <tr><td colSpan={9} className="py-12 text-center text-[13px] text-muted-foreground">
                  <ClipboardCheck className="h-8 w-8 mx-auto mb-2 text-muted-foreground/40" />
                  {q ? 'No pending approvals match your search.' : 'Nothing awaiting your approval.'}
                </td></tr>
              )}
              {loading && (
                <tr><td colSpan={9} className="py-10 text-center"><Loader2 className="h-5 w-5 animate-spin mx-auto text-muted-foreground" /></td></tr>
              )}
            </tbody>
          </table>
        </div>
      </Card>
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
