import { useEffect, useState, useCallback } from 'react'
import { useParams, useNavigate } from 'react-router'
import { Clock, Loader2, CheckCircle2, Hourglass, AlertTriangle, Check, Paperclip, Download, MessageSquare, Reply, History, X, ArrowRightLeft } from 'lucide-react'
import { useBodyScrollLock } from '@/hooks/useBodyScrollLock'
import { useDarkMode } from '@/hooks/useDarkMode'
import { Card } from '@/components/ui/card'
import { Button } from '@/components/ui/button'
import { Label } from '@/components/ui/label'
import { Textarea } from '@/components/ui/textarea'
import { SearchableSelect } from '@/components/ui/searchable-select'
import { cn, formatTicketId } from '@/lib/utils'
import { useToast } from '@/components/ui/toast'
import { useAuth } from '@/context/AuthContext'
import { apiUrl, downloadAuthenticated } from '@/services/api'
import { taskService } from '@/services/taskService'
import type { FinanceTask, AssignableUser } from '@/services/taskService'
import { CompleteTaskModal } from '@/components/CompleteTaskModal'
import { ConversationReplyModal } from '@/components/ConversationReplyModal'
import { DetailHeader } from '@/components/DetailHeader'

interface ParentTicket {
  workOrderId: number; title: string; description: string
  statusName: string; priorityName: string
  categoryName: string | null; subCategoryName: string | null; itemName: string | null
  sectionName: string | null; sectionCode: string | null
  businessUnitName: string | null; buCode: string | null
  requesterName: string; requesterEmail: string; requesterDepartment: string | null
  technicianName?: string | null; technicianEmail?: string | null
  technician?: { name?: string | null; email?: string | null } | null
  dueDate: string | null; createdDate: string
}

const sanitize = (html: string) => {
  const doc = new DOMParser().parseFromString(html, 'text/html')
  doc.querySelectorAll('script,iframe,object,embed').forEach(el => el.remove())
  doc.querySelectorAll('*').forEach(el => { for (const a of [...el.attributes]) { if (a.name.startsWith('on')) el.removeAttribute(a.name) } })
  return doc.body.innerHTML
}

const fmtDate = (iso?: string | null) => iso ? new Date(iso).toLocaleDateString('en-GB', { day: '2-digit', month: 'short', year: 'numeric' }) : 'Not set'
const fmtDateTime = (iso?: string | null) => iso ? new Date(iso).toLocaleString('en-GB', { day: '2-digit', month: 'short', year: 'numeric', hour: 'numeric', minute: '2-digit', hour12: true }) : '-'
function timeRemaining(due?: string | null, overdue?: boolean): string {
  if (!due) return ''
  const days = Math.ceil((new Date(due).getTime() - Date.now()) / 86400000)
  if (overdue || days < 0) { const d = Math.abs(days); return d > 0 ? `Overdue by ${d}d` : 'Overdue' }
  if (days === 0) return 'Due today'
  return `${days}d left`
}

function statusPill(status: string) {
  switch (status) {
    case 'In Progress':       return { cls: 'bg-blue-100 text-blue-700 dark:bg-blue-950/40 dark:text-blue-300', Icon: Clock }
    case 'Awaiting Approval': return { cls: 'bg-amber-100 text-amber-800 dark:bg-amber-950/40 dark:text-amber-300', Icon: Hourglass }
    case 'Completed':         return { cls: 'bg-emerald-100 text-emerald-700 dark:bg-emerald-950/40 dark:text-emerald-300', Icon: CheckCircle2 }
    case 'Cancelled':         return { cls: 'bg-slate-100 text-slate-500 dark:bg-slate-800 dark:text-slate-400', Icon: AlertTriangle }
    default:                  return { cls: 'bg-slate-100 text-slate-600 dark:bg-slate-800 dark:text-slate-300', Icon: Clock }
  }
}

function Field({ label, value }: { label: string; value?: string | null }) {
  return (
    <div>
      <p className="text-[10px] font-medium uppercase tracking-wider text-muted-foreground">{label}</p>
      <p className="text-[13px] font-medium text-foreground mt-0.5">{value || 'N/A'}</p>
    </div>
  )
}

export function TaskDetailPage() {
  const { taskId } = useParams()
  const navigate = useNavigate()
  const toast = useToast()
  const { user, hasPermission } = useAuth()
  const [task, setTask] = useState<FinanceTask | null>(null)
  const [ticket, setTicket] = useState<ParentTicket | null>(null)
  const [attachments, setAttachments] = useState<{ attachmentName: string; attachmentPath: string; attachmentSize?: string }[]>([])
  const [timeline, setTimeline] = useState<{ id: number; action?: string; fieldName?: string; newValue?: string; changedDateTime: string; changedByUserName?: string }[]>([])
  const [conversations, setConversations] = useState<{ conversationId: number; convTitle: string; senderName: string; senderEmail?: string; isIncoming: boolean; createdOn: string }[]>([])
  const [loading, setLoading] = useState(true)
  const [completing, setCompleting] = useState(false)
  const [completeOpen, setCompleteOpen] = useState(false)
  const [reply, setReply] = useState<{ to: string; subject: string } | null>(null)
  const [showTaskHistory, setShowTaskHistory] = useState(false)
  const isDark = useDarkMode()
  // Task reassignment (finance comment #3: the Task detail page had no way to change the assignee).
  const [reassignOpen, setReassignOpen] = useState(false)
  const [assignUsers, setAssignUsers] = useState<AssignableUser[]>([])
  const [assignUserId, setAssignUserId] = useState('')
  const [reassignReason, setReassignReason] = useState('')
  const [reassigning, setReassigning] = useState(false)
  const canReassign = hasPermission('tickets.reassign')  // hasPermission returns true for Admin
  const authHeaders: Record<string, string> = { Authorization: `Bearer ${localStorage.getItem('token')}` }

  // Refetch only the parent-ticket conversations (used after sending a reply).
  const reloadConversations = useCallback(async (parentWorkOrderId?: number) => {
    const pid = parentWorkOrderId ?? task?.parentWorkOrderId
    if (!pid) return
    const cv = await fetch(apiUrl(`/workorders/${pid}/conversations`), { headers: authHeaders }).then(r => r.json()).catch(() => ({ data: [] }))
    setConversations(cv.data || [])
    /* eslint-disable-next-line react-hooks/exhaustive-deps */
  }, [task?.parentWorkOrderId])

  // Refetch only the task itself + its (parent) history timeline (used after completing).
  const reloadTask = useCallback(async () => {
    try {
      const res = await taskService.getById(Number(taskId))
      const t = res.data || null
      setTask(t)
      if (t?.parentWorkOrderId) {
        const hi = await fetch(apiUrl(`/workorders/${t.parentWorkOrderId}/history`), { headers: authHeaders }).then(r => r.json()).catch(() => ({ data: [] }))
        const needle = `"${t.title}"`
        setTimeline((hi.data || []).filter((h: { action?: string; newValue?: string }) => `${h.action || ''} ${h.newValue || ''}`.includes(needle)))
      }
    } catch { toast.error('Failed to load task') }
    /* eslint-disable-next-line react-hooks/exhaustive-deps */
  }, [taskId])

  const load = useCallback(async () => {
    setLoading(true)
    try {
      const res = await taskService.getById(Number(taskId))
      const t = res.data || null
      setTask(t)
      if (t?.parentWorkOrderId) {
        // Use the lightweight header (no heavy HTML description body) so the meta cards paint fast.
        const [wr, at, hi, cv] = await Promise.all([
          fetch(apiUrl(`/workorders/${t.parentWorkOrderId}/header`), { headers: authHeaders }).then(r => r.json()),
          fetch(apiUrl(`/workorders/${t.parentWorkOrderId}/attachments`), { headers: authHeaders }).then(r => r.json()).catch(() => ({ data: [] })),
          fetch(apiUrl(`/workorders/${t.parentWorkOrderId}/history`), { headers: authHeaders }).then(r => r.json()).catch(() => ({ data: [] })),
          fetch(apiUrl(`/workorders/${t.parentWorkOrderId}/conversations`), { headers: authHeaders }).then(r => r.json()).catch(() => ({ data: [] })),
        ])
        const wd: ParentTicket | null = wr.data || null
        if (wd) {
          wd.technicianName = wd.technician?.name || wd.technicianName || null
          wd.technicianEmail = wd.technician?.email || wd.technicianEmail || null
        }
        setTicket(wd)
        setAttachments(at.data || [])
        setConversations(cv.data || [])
        // Task-focused timeline: only history rows that mention this task by title.
        const needle = `"${t.title}"`
        setTimeline((hi.data || []).filter((h: { action?: string; newValue?: string }) => `${h.action || ''} ${h.newValue || ''}`.includes(needle)))
        // Lazy-load the heavy parent description after the meta cards paint (non-blocking).
        if (wd) {
          fetch(apiUrl(`/workorders/${t.parentWorkOrderId}/description`), { headers: authHeaders }).then(r => r.json())
            .then(d => { if (d?.data?.description) setTicket(prev => prev ? { ...prev, description: d.data.description } : prev) })
            .catch(() => {})
        }
      }
    } catch { toast.error('Failed to load task') }
    finally { setLoading(false) }
    /* eslint-disable-next-line react-hooks/exhaustive-deps */
  }, [taskId])
  useEffect(() => { load() }, [load])

  const open = !!task && (task.status === 'In Progress' || task.status === 'Pending')
  const isMine = !!task && user?.userId === task.assignedToUserId
  const isRejected = !!task && task.approvalStatus === 'Rejected'
  // Reassign is allowed while the task is still live (not Completed/Cancelled).
  const reassignable = !!task && task.status !== 'Completed' && task.status !== 'Cancelled'

  const openReassign = async () => {
    setAssignUserId(''); setReassignReason(''); setReassignOpen(true)
    try { const r = await taskService.assignableUsers(); setAssignUsers(r.data || []) } catch { setAssignUsers([]) }
  }
  const submitReassign = async () => {
    if (!task || !assignUserId || !reassignReason.trim()) return
    setReassigning(true)
    try {
      await taskService.reassign(task.taskId, Number(assignUserId), reassignReason.trim())
      toast.success('Task reassigned'); setReassignOpen(false); await reloadTask()
    } catch (e) { toast.error(e instanceof Error ? e.message : 'Failed to reassign task') }
    finally { setReassigning(false) }
  }

  const complete = async (remarks: string, files: File[]) => {
    if (!task) return
    setCompleting(true)
    try {
      if (files.length) await taskService.uploadAttachments(task.taskId, files)
      await taskService.complete(task.taskId, remarks)
      toast.success('Task completed')
      setCompleteOpen(false)
      await reloadTask()
    } catch (e) { toast.error(e instanceof Error ? e.message : 'Failed to complete task') }
    finally { setCompleting(false) }
  }

  if (loading) return <div className="py-20 text-center"><Loader2 className="h-6 w-6 animate-spin mx-auto text-muted-foreground" /></div>
  if (!task) return <div className="py-20 text-center text-[13px] text-muted-foreground">Task not found.</div>

  const sp = statusPill(task.status)
  const SpIcon = sp.Icon

  return (
    <div className="w-full">
      {/* Header (shared with the ticket detail page) */}
      <DetailHeader
        onBack={() => navigate('/my-tasks')}
        backLabel="Back to My Tasks"
        eyebrow={<>Task #{task.taskId}<span className="text-white/40"> · </span>Ticket {formatTicketId(task.parentWorkOrderId)}{task.isMandatory && <span className="rounded-full bg-white/15 px-2 py-0.5 text-[10px] font-semibold text-white normal-case tracking-normal">Mandatory</span>}</>}
        title={task.title}
        actions={
          task.status === 'Completed' ? (
            <span className="inline-flex items-center gap-1.5 text-[12.5px] text-emerald-300 font-medium"><CheckCircle2 className="h-4 w-4" /> Completed</span>
          ) : open && isMine ? (
            <Button onClick={() => setCompleteOpen(true)} className="gap-1.5 h-9 px-4 text-[12px]" style={{ background: 'linear-gradient(135deg, #B8962E 0%, #D4AF5A 100%)', color: '#0C1524' }}>
              <Check className="h-4 w-4" /> {isRejected ? 'Resubmit' : 'Mark Completed'}
            </Button>
          ) : open ? (
            <span className="text-[12px] text-white/60">Only {task.assignedToName || 'the assignee'} can complete this</span>
          ) : undefined
        }
      >
        <span className={cn('inline-flex items-center gap-1.5 rounded-full px-3 py-1 text-[12px] font-semibold', sp.cls)}>
          <SpIcon className="h-3.5 w-3.5" /> {task.status}
        </span>
        {task.dueDate && (
          <span className="text-white/50 text-[12px] flex items-center gap-1.5">
            <Clock className="h-3 w-3" /> Due {fmtDate(task.dueDate)}
          </span>
        )}
        {task.slaText && <span className="text-white/50 text-[12px]">{task.slaText}</span>}
        {task.dueDate && (
          <span className={cn('rounded-full px-2.5 py-0.5 text-[11px] font-semibold',
            task.isOverdue ? 'bg-rose-500/20 text-rose-200'
            : timeRemaining(task.dueDate, task.isOverdue) === 'Due today' ? 'bg-amber-500/20 text-amber-100'
            : 'bg-emerald-500/20 text-emerald-100')}>
            {timeRemaining(task.dueDate, task.isOverdue)}
          </span>
        )}
      </DetailHeader>

      <div className="space-y-3">

      {task.status === 'Awaiting Approval' && (
        <div className="flex items-center gap-2 rounded-lg border border-amber-300/50 bg-amber-50 dark:bg-amber-950/20 dark:border-amber-800/40 px-4 py-2 text-[12.5px] text-amber-700 dark:text-amber-300">
          <Hourglass className="h-4 w-4 shrink-0" /> Awaiting approval{task.approverName ? ` from ${task.approverName}` : ''} · SLA paused until approved or sent back.
        </div>
      )}
      {task.approvalStatus === 'Rejected' && task.status !== 'Completed' && task.approvalRemarks && (
        <div className="rounded-lg border border-rose-300/50 bg-rose-50 dark:bg-rose-950/20 dark:border-rose-800/40 px-4 py-2 text-[12.5px] text-rose-700 dark:text-rose-300">
          Sent back for rework: {task.approvalRemarks}
        </div>
      )}

      <div className="grid grid-cols-1 lg:grid-cols-3 gap-4 items-start">
        {/* LEFT — task details on top, then parent ticket */}
        <div className="lg:col-span-2 space-y-4">
          {/* Task details */}
          <Card className="p-5">
            <div className="flex items-center gap-2.5 mb-3">
              <span className="flex h-9 w-9 shrink-0 items-center justify-center rounded-full bg-[#0F2B5B] text-[11px] font-semibold text-white">
                {(task.assignedToName || 'NA').split(' ').map(n => n[0]).slice(0, 2).join('').toUpperCase()}
              </span>
              <div className="min-w-0">
                <h3 className="text-[12px] font-semibold uppercase tracking-wider text-muted-foreground">Task details</h3>
                <p className="text-[13px] font-medium text-foreground truncate">{task.assignedToName || 'Unassigned'}</p>
              </div>
            </div>
            {task.description && (
              <div className="mb-3">
                <p className="text-[11px] font-medium text-muted-foreground uppercase tracking-wider mb-1">Remarks</p>
                <p className="text-[13px] leading-relaxed text-foreground/80 whitespace-pre-wrap">{task.description}</p>
              </div>
            )}
            <div className="grid grid-cols-2 md:grid-cols-3 gap-x-6 gap-y-3 pt-3 border-t border-border/60">
              <div>
                <p className="text-[10px] font-medium uppercase tracking-wider text-muted-foreground">Assigned To</p>
                <div className="flex items-center gap-2 mt-0.5">
                  <p className="text-[13px] font-medium text-foreground">{task.assignedToName || 'N/A'}</p>
                  {canReassign && reassignable && (
                    <button onClick={openReassign} className="text-[11px] text-info hover:underline inline-flex items-center gap-1 cursor-pointer shrink-0">
                      <ArrowRightLeft className="h-3 w-3" /> Reassign
                    </button>
                  )}
                </div>
              </div>
              <Field label="Created By" value={task.createdByName} />
              <Field label="SLA" value={task.slaText} />
              <Field label="Due Date" value={fmtDateTime(task.dueDate)} />
              <Field label="Created" value={fmtDateTime(task.createdDate)} />
              {task.requiresApproval && <Field label="Approval" value={task.approvalStatus || 'Required'} />}
              {task.requiresApproval && task.approverName && <Field label="Approver" value={task.approverName} />}
            </div>
            {task.completionRemarks && (
              <div className="mt-3 pt-3 border-t border-border/60">
                <p className="text-[10px] font-medium uppercase tracking-wider text-muted-foreground">Completion Remarks</p>
                <p className="text-[13px] text-foreground/90 mt-0.5 leading-relaxed">{task.completionRemarks}</p>
              </div>
            )}
            {task.approvalRemarks && (
              <div className="mt-3 pt-3 border-t border-border/60">
                <p className="text-[10px] font-medium uppercase tracking-wider text-muted-foreground">Approval Remarks</p>
                <p className="text-[13px] text-foreground/90 mt-0.5 leading-relaxed">{task.approvalRemarks}</p>
              </div>
            )}
          </Card>

          {/* Parent ticket */}
          {ticket && (
            <Card className="p-5">
              <h3 className="text-[12px] font-semibold uppercase tracking-wider text-muted-foreground mb-2">Parent ticket · #{ticket.workOrderId}</h3>
              <p className="text-[16px] font-semibold text-foreground">{ticket.title}</p>
              {ticket.description && (
                <div className="mt-1.5 text-[13px] leading-relaxed text-foreground/80 max-h-28 overflow-auto" dangerouslySetInnerHTML={{ __html: sanitize(ticket.description) }} />
              )}
              <div className="grid grid-cols-2 md:grid-cols-3 gap-x-6 gap-y-3 mt-4 pt-4 border-t border-border/60">
                <Field label="Business Unit" value={ticket.businessUnitName ? (ticket.buCode ? `${ticket.buCode} | ${ticket.businessUnitName}` : ticket.businessUnitName) : null} />
                <Field label="Section" value={ticket.sectionName ? (ticket.sectionCode ? `${ticket.sectionCode} | ${ticket.sectionName}` : ticket.sectionName) : null} />
                <Field label="Priority" value={ticket.priorityName} />
                <Field label="Category" value={ticket.categoryName} />
                <Field label="Sub-Category" value={ticket.subCategoryName} />
                <Field label="Item" value={ticket.itemName} />
                <div>
                  <p className="text-[10px] font-medium uppercase tracking-wider text-muted-foreground">Assigned To</p>
                  <p className="text-[13px] font-medium text-foreground mt-0.5">{ticket.technicianName || 'Unassigned'}</p>
                  {ticket.technicianEmail && <p className="text-[11px] text-muted-foreground truncate">{ticket.technicianEmail}</p>}
                </div>
                <Field label="Requester" value={ticket.requesterName} />
                <Field label="Ticket Due" value={fmtDateTime(ticket.dueDate)} />
              </div>
              {attachments.length > 0 && (
                <div className="mt-4 pt-4 border-t border-border/60">
                  <p className="text-[10px] font-medium uppercase tracking-wider text-muted-foreground mb-2">Attachments</p>
                  <div className="flex flex-wrap gap-2">
                    {attachments.map((a, i) => (
                      <button key={i} type="button"
                        onClick={() => downloadAuthenticated(`/workorders/attachments/download?path=${encodeURIComponent(a.attachmentPath)}`, a.attachmentName)}
                        className="inline-flex items-center gap-1.5 rounded-full border border-border bg-card px-3 py-1 text-[12px] text-foreground hover:bg-accent/20 transition-colors cursor-pointer">
                        <Paperclip className="h-3 w-3 text-muted-foreground" /> <span className="max-w-[200px] truncate">{a.attachmentName}</span> <Download className="h-3 w-3 text-muted-foreground" />
                      </button>
                    ))}
                  </div>
                </div>
              )}
            </Card>
          )}
        </div>

        {/* RIGHT — task timeline + conversations + quick actions */}
        <div className="space-y-4">
          {timeline.length > 0 && (
            <Card className="p-4">
              <h3 className="text-[12px] font-semibold uppercase tracking-wider text-muted-foreground mb-3">Task timeline</h3>
              <div className="space-y-0">
                {[...timeline]
                  .sort((a, b) => new Date(a.changedDateTime).getTime() - new Date(b.changedDateTime).getTime())
                  .map((h, i, arr) => {
                    const f = (h.fieldName || '').toLowerCase()
                    const txt = h.action || h.newValue || ''
                    let label: string
                    if (f.includes('added')) {
                      const nm = txt.match(/assigned to (.+?)(?:\s*\(|$)/i)
                      label = `Task created and assigned → ${nm ? nm[1].trim() : (h.changedByUserName || '')}`
                    } else if (f.includes('reassign')) {
                      const from = txt.match(/from (.+?) to /i)
                      const to = txt.match(/\bto (.+?)(?:\s*\||$)/i)
                      label = `Reassigned${from ? ` from ${from[1].trim()}` : ''} → ${to ? to[1].trim() : '?'}`
                    } else if (f.includes('resubmit')) label = 'Resubmitted'
                    else if (f.includes('completed')) label = 'Completed'
                    else if (f.includes('approved')) label = 'Approved'
                    else if (f.includes('rejected')) label = 'Rejected'
                    else if (f.includes('cancel')) label = 'Cancelled'
                    else if (f.includes('paused')) label = 'SLA paused'
                    else if (f.includes('resumed')) label = 'SLA resumed'
                    else label = h.fieldName || 'Update'
                    const dot = f.includes('cancel') || f.includes('reject') ? 'bg-rose-500'
                      : f.includes('completed') || f.includes('approved') || f.includes('resumed') ? 'bg-emerald-500'
                      : f.includes('reassign') ? 'bg-violet-500'
                      : f.includes('resubmit') ? 'bg-amber-500'
                      : f.includes('paused') ? 'bg-amber-500' : 'bg-indigo-500'
                    return (
                      <div key={h.id} className="flex gap-2.5">
                        <div className="flex flex-col items-center">
                          <span className={cn('mt-1.5 h-2 w-2 rounded-full shrink-0', dot)} />
                          {i < arr.length - 1 && <span className="w-px flex-1 bg-border my-1" />}
                        </div>
                        <div className="flex-1 min-w-0 pb-3">
                          <p className="text-[12.5px] font-medium text-foreground leading-snug line-clamp-2">{label}</p>
                          <p className="text-[10.5px] text-muted-foreground mt-0.5">{fmtDateTime(h.changedDateTime)}{h.changedByUserName ? ` · ${h.changedByUserName}` : ''}</p>
                        </div>
                      </div>
                    )
                  })}
              </div>
            </Card>
          )}

          {/* Conversations on the parent ticket (read view for the task owner) */}
          <Card className="p-4">
            <div className="flex items-center gap-2 mb-3">
              <MessageSquare className="h-4 w-4 text-info" />
              <h3 className="text-[12px] font-semibold uppercase tracking-wider text-muted-foreground">Conversations</h3>
              <span className="rounded-full bg-muted px-2 py-0.5 text-[10px] font-semibold text-muted-foreground">{conversations.length}</span>
              <Button size="sm" variant="outline" className="ml-auto h-7 text-[11px] gap-1.5"
                onClick={() => setReply({ to: ticket?.requesterEmail || '', subject: ticket?.title ? (ticket.title.startsWith('Re:') ? ticket.title : `Re: ${ticket.title}`) : '' })}>
                <Reply className="h-3.5 w-3.5" /> Reply
              </Button>
            </div>
            {conversations.length > 0 ? (
              <div className="space-y-2">
                {conversations.map(c => (
                  <button key={c.conversationId} type="button"
                    onClick={() => setReply({ to: c.senderEmail || ticket?.requesterEmail || '', subject: c.convTitle ? (c.convTitle.startsWith('Re:') ? c.convTitle : `Re: ${c.convTitle}`) : '' })}
                    className="w-full flex items-start gap-2.5 rounded-lg border border-border/70 px-3 py-2.5 text-left hover:bg-accent/15 transition-colors cursor-pointer">
                    <span className={cn('mt-1 h-1.5 w-1.5 rounded-full shrink-0', c.isIncoming ? 'bg-blue-500' : 'bg-emerald-500')} />
                    <div className="flex-1 min-w-0">
                      <p className="text-[12.5px] font-medium text-foreground truncate">{c.convTitle || '(no subject)'}</p>
                      <p className="text-[11px] text-muted-foreground">{c.isIncoming ? 'From' : 'To'} {c.senderName || '-'} · {fmtDate(c.createdOn)}</p>
                    </div>
                    <Reply className="h-3.5 w-3.5 text-muted-foreground shrink-0 mt-0.5" />
                  </button>
                ))}
              </div>
            ) : (
              <p className="text-[12.5px] text-muted-foreground italic text-center py-3">No conversations yet. Use Reply to start one.</p>
            )}
          </Card>

          {/* Quick Actions (same card style as the ticket detail page) */}
          <Card>
            <div className="px-5 py-3 border-b border-border bg-muted/30 rounded-t-xl">
              <h3 className="text-[14px] font-semibold text-foreground">Quick Actions</h3>
            </div>
            <div className="p-4 space-y-2.5">
              {open && isMine && (
                <Button className="w-full justify-start text-[12px] h-9 gap-2" style={{ background: 'linear-gradient(135deg, #B8962E 0%, #D4AF5A 100%)', color: '#0C1524' }} onClick={() => setCompleteOpen(true)}>
                  <Check className="h-3.5 w-3.5" /> {isRejected ? 'Resubmit' : 'Mark Complete'}
                </Button>
              )}
              {canReassign && reassignable && (
                <Button variant="outline" className="w-full justify-start text-[12px] h-9 gap-2" onClick={openReassign}>
                  <ArrowRightLeft className="h-3.5 w-3.5" /> Reassign Task
                </Button>
              )}
              <Button variant="outline" className="w-full justify-start text-[12px] h-9 gap-2" onClick={() => setShowTaskHistory(true)}>
                <History className="h-3.5 w-3.5" /> View Task History
              </Button>
            </div>
          </Card>
        </div>
      </div>

      {completeOpen && (
        <CompleteTaskModal
          taskTitle={task.title}
          requiresApproval={task.requiresApproval}
          submitting={completing}
          onConfirm={complete}
          onClose={() => setCompleteOpen(false)}
          {...(isRejected ? { title: 'Resubmit task', submitLabel: 'Resubmit', remarksLabel: 'Resubmission remarks' } : {})}
        />
      )}

      {reply && ticket && (
        <ConversationReplyModal
          workOrderId={ticket.workOrderId}
          taskId={task?.taskId}
          defaultTo={reply.to}
          defaultSubject={reply.subject}
          lockedCc={[ticket.requesterEmail, ticket.technicianEmail].filter(Boolean) as string[]}
          lockSubject
          onSent={() => reloadConversations(ticket.workOrderId)}
          onClose={() => setReply(null)}
        />
      )}

      {showTaskHistory && (
        <TaskHistoryModal taskId={task.taskId} rows={timeline} onClose={() => setShowTaskHistory(false)} />
      )}

      {reassignOpen && (
        <div className="fixed inset-0 z-[70] flex items-center justify-center" style={{ background: 'rgba(0,0,0,0.5)' }} onClick={() => setReassignOpen(false)}>
          <div className="bg-card rounded-xl w-full max-w-[460px] overflow-hidden shadow-2xl" onClick={e => e.stopPropagation()}>
            <div className="flex items-center justify-between px-5 py-3.5" style={{ background: '#0F2B5B' }}>
              <div>
                <p className="text-[15px] font-semibold text-white">Reassign task</p>
                <p className="text-[11px] text-white/50 truncate max-w-[360px]">{task.title}</p>
              </div>
              <button onClick={() => setReassignOpen(false)} className="rounded-md p-1.5 text-white/60 hover:text-white hover:bg-white/10 transition-colors cursor-pointer"><X className="h-4 w-4" /></button>
            </div>
            <div className="p-5 space-y-3.5" style={{ background: isDark ? 'var(--color-card)' : '#FAFBFC' }}>
              <p className="text-[12px] text-muted-foreground">Currently <strong className="text-foreground">{task.assignedToName || 'Unassigned'}</strong></p>
              <div>
                <Label required>Reassign to</Label>
                <SearchableSelect
                  value={assignUserId}
                  onChange={setAssignUserId}
                  placeholder={assignUsers.length ? 'Select a user' : 'Loading users...'}
                  options={assignUsers.map(u => ({ value: u.userId, label: u.fullName, keywords: u.email || '' }))}
                />
              </div>
              <div>
                <Label required>Reason for reassignment</Label>
                <Textarea value={reassignReason} onChange={e => setReassignReason(e.target.value)} rows={3}
                  placeholder="Why is this task being reassigned? (recorded in the ticket audit history)" maxLength={500} />
              </div>
              <p className="text-[11px] text-muted-foreground flex items-center gap-1.5">
                <Clock className="h-3 w-3" /> The task SLA is recalculated from now for the new owner.
              </p>
            </div>
            <div className="flex justify-end gap-2 px-5 py-3 border-t" style={{ borderColor: isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0' }}>
              <Button variant="outline" size="sm" onClick={() => setReassignOpen(false)}>Cancel</Button>
              <Button size="sm" disabled={!assignUserId || Number(assignUserId) === task.assignedToUserId || !reassignReason.trim() || reassigning} onClick={submitReassign}>
                {reassigning ? <Loader2 className="h-3.5 w-3.5 animate-spin mr-1" /> : null} Reassign
              </Button>
            </div>
          </div>
        </div>
      )}
      </div>
    </div>
  )
}

function TaskHistoryModal({ taskId, rows, onClose }: {
  taskId: number
  rows: { id: number; action?: string; fieldName?: string; newValue?: string; changedDateTime: string; changedByUserName?: string }[]
  onClose: () => void
}) {
  useBodyScrollLock(true)
  const ordered = [...rows].sort((a, b) => new Date(b.changedDateTime).getTime() - new Date(a.changedDateTime).getTime())
  return (
    <div className="fixed inset-0 z-[70] flex items-center justify-center" style={{ background: 'rgba(0,0,0,0.5)' }} onClick={onClose}>
      <div className="bg-card rounded-xl w-full max-w-[640px] overflow-hidden shadow-2xl" onClick={e => e.stopPropagation()}>
        <div className="flex items-center justify-between px-5 py-3.5" style={{ background: '#0F2B5B' }}>
          <div>
            <p className="text-[15px] font-semibold text-white">Task History</p>
            <p className="text-[11px] text-white/50">All changes recorded for task #{taskId}</p>
          </div>
          <button onClick={onClose} className="rounded-md p-1.5 text-white/60 hover:text-white hover:bg-white/10 transition-colors cursor-pointer"><X className="h-4 w-4" /></button>
        </div>
        <div className="p-5 overflow-y-auto max-h-[65vh]">
          {ordered.length > 0 ? (
            <table className="w-full text-[12px]">
              <thead>
                <tr className="border-b border-border">
                  <th className="text-left py-2 px-3 text-muted-foreground font-medium">Timestamp</th>
                  <th className="text-left py-2 px-3 text-muted-foreground font-medium">Action</th>
                  <th className="text-left py-2 px-3 text-muted-foreground font-medium">By</th>
                </tr>
              </thead>
              <tbody>
                {ordered.map(h => (
                  <tr key={h.id} className="border-b border-border/50">
                    <td className="py-2 px-3 text-muted-foreground whitespace-nowrap align-top">{fmtDateTime(h.changedDateTime)}</td>
                    <td className="py-2 px-3 text-foreground">{h.action || h.newValue || h.fieldName}</td>
                    <td className="py-2 px-3 text-foreground whitespace-nowrap align-top">{h.changedByUserName || '-'}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          ) : (
            <p className="text-[13px] text-muted-foreground italic text-center py-8">No history recorded yet.</p>
          )}
        </div>
        <div className="flex justify-end px-5 py-3 border-t" style={{ borderColor: 'var(--border, #E2E8F0)' }}>
          <Button variant="outline" size="sm" onClick={onClose}>Close</Button>
        </div>
      </div>
    </div>
  )
}

