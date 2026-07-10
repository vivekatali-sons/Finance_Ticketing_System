import { useEffect, useState } from 'react'
import {
  ListChecks, Plus, CheckCircle2, Circle, CircleDot, Clock, AlertTriangle, X,
  Loader2, CalendarClock, UserCheck, Hourglass, MoreHorizontal, Check, UserCog, Eye,
  Paperclip, Download, ThumbsUp, ThumbsDown, PauseCircle, Play,
  Layers, Tag, FileText, User,
} from 'lucide-react'
import { Card } from '@/components/ui/card'
import { Button } from '@/components/ui/button'
import { Textarea } from '@/components/ui/textarea'
import { Label } from '@/components/ui/label'
import { SearchableSelect } from '@/components/ui/searchable-select'
import { cn, formatTicketId, countWords, MIN_REASON_WORDS } from '@/lib/utils'
import { useDarkMode } from '@/hooks/useDarkMode'
import { useBodyScrollLock } from '@/hooks/useBodyScrollLock'
import { useToast } from '@/components/ui/toast'
import { taskService } from '@/services/taskService'
import type { FinanceTask, PredefinedTaskOption, AssignableUser, FinanceTaskAttachment } from '@/services/taskService'
import { downloadAuthenticated } from '@/services/api'
import { CompleteTaskModal } from '@/components/CompleteTaskModal'
import { ApproveDecisionModal } from '@/components/ApproveDecisionModal'
import { useAuth } from '@/context/AuthContext'

interface Props {
  ticketId: number
  // Inherited taxonomy context from the parent ticket. A task lives under the
  // same BU/Section/Category/Sub-Category; only the Item is chosen.
  businessUnitId?: number | null
  businessUnitLabel?: string | null
  sectionId?: number | null
  sectionLabel?: string | null
  categoryName?: string | null
  subCategoryName?: string | null
  itemName?: string | null
  // Requester/technician of the parent ticket — used to decide if the current
  // user is a view-only requester (no Add Task / Put-on-hold).
  requesterEmail?: string | null
  technicianEmail?: string | null
  // Lets the parent ticket header surface a "Task awaiting approval" badge
  // without re-fetching the task list itself.
  onAwaitingApprovalCountChange?: (count: number) => void
  // Fired whenever a task changes (add/complete/reassign/cancel) so the parent
  // can refresh the ticket timeline + due date.
  onTasksChanged?: () => void
  // Count of tasks that block resolving the ticket (not Completed/Cancelled).
  onOpenTaskCountChange?: (count: number) => void
  // When the parent ticket is Closed/Cancelled the whole section is view-only
  // (no Add Task, no task actions) for everyone, until it's reopened.
  locked?: boolean
  // Per-item taxonomy flag: when false, this item disallows task creation, so the
  // Add Task button + optional-task suggestions are hidden (existing tasks stay
  // actionable). Defaults true. Toggled from Settings -> Taxonomy.
  allowTaskCreation?: boolean
}

// Tasks section embedded inside the ticket detail page. Lets the working
// assignee spin off sub-actions and delegate them to other users. The task
// inherits the parent ticket's BU/Section/Category/Sub-Category (shown locked);
// the creator only picks an Item, and the SLA/due date derive from that Item.
export function TicketTasksSection({
  ticketId, businessUnitLabel, sectionLabel, categoryName, subCategoryName, itemName,
  requesterEmail, technicianEmail,
  onAwaitingApprovalCountChange, onTasksChanged, onOpenTaskCountChange, locked,
  allowTaskCreation = true,
}: Props) {
  const isDark = useDarkMode()
  const toast = useToast()
  const { user, hasPermission } = useAuth()
  const myUserId = user?.userId
  const isAdmin = user?.role === 'Admin'
  const canReassign = isAdmin || hasPermission('tickets.reassign')
  // Cancelling a task is admin-only by default (permission 'tasks.cancel').
  const canCancel = isAdmin || hasPermission('tasks.cancel')
  // Putting a task On Hold / resuming it is permission-gated (Admin/Manager/Supervisor).
  // An Assignee cannot hold or resume. Configurable in Roles & Permissions.
  const canHold = isAdmin || hasPermission('tasks.hold')
  // A ticket's requester who is NOT also its technician (and not admin / not a
  // task-managing role) is view-only: they can read + email, but cannot add
  // tasks or put tasks on hold. If they are also the technician, full access.
  const meEmail = user?.email?.toLowerCase()
  const isRequester = !!meEmail && meEmail === (requesterEmail || '').toLowerCase()
  const isTechnician = !!meEmail && meEmail === (technicianEmail || '').toLowerCase()
  // Closed/Cancelled (locked) tickets are view-only for everyone (reopen to act).
  const viewOnlyRequester = !!locked || (isRequester && !isTechnician && !isAdmin && !canReassign)
  // Can the current user ADD a task here? Only when the section isn't view-only AND the
  // item permits task creation (admin-controlled per item in Settings -> Taxonomy).
  // Existing tasks remain actionable regardless of this flag.
  const canAddTask = !viewOnlyRequester && allowTaskCreation !== false

  const [tasks, setTasks] = useState<FinanceTask[]>([])
  const [loading, setLoading] = useState(false)
  const [modalOpen, setModalOpen] = useState(false)
  const [menuOpenId, setMenuOpenId] = useState<number | null>(null)

  // Complete modal (remarks + attachment)
  const [completeTarget, setCompleteTarget] = useState<FinanceTask | null>(null)
  const [completing, setCompleting] = useState(false)

  // Reassign modal
  const [reassignTask, setReassignTask] = useState<FinanceTask | null>(null)
  const [assignUsers, setAssignUsers] = useState<AssignableUser[]>([])
  const [assignUserId, setAssignUserId] = useState('')
  const [reassignReason, setReassignReason] = useState('')
  const [reassigning, setReassigning] = useState(false)

  // Cancel modal
  const [cancelTask, setCancelTask] = useState<FinanceTask | null>(null)
  const [cancelReason, setCancelReason] = useState('')
  const [cancelling, setCancelling] = useState(false)

  // Hold modal (mandatory reason; emails the requestor + parent ticket assignee)
  const [holdTask, setHoldTask] = useState<FinanceTask | null>(null)
  const [holdReason, setHoldReason] = useState('')
  const [holding, setHolding] = useState(false)

  // View Task details modal
  const [viewTask, setViewTask] = useState<FinanceTask | null>(null)
  const [viewLoading, setViewLoading] = useState(false)
  const [viewAttachments, setViewAttachments] = useState<FinanceTaskAttachment[]>([])
  const [approving, setApproving] = useState(false)
  // Approve/Reject decision modal (stacks above the view modal).
  const [decision, setDecision] = useState<{ task: FinanceTask; approved: boolean } | null>(null)
  const openViewTask = async (taskId: number) => {
    setViewTask(null); setViewAttachments([]); setViewLoading(true)
    try {
      const [res, att] = await Promise.all([
        taskService.getById(taskId),
        taskService.attachments(taskId).catch(() => ({ data: [] as FinanceTaskAttachment[] })),
      ])
      if (res.data) setViewTask(res.data)
      setViewAttachments(att.data || [])
    } catch { toast.error('Failed to load task') }
    finally { setViewLoading(false) }
  }

  const submitDecision = async (remarks: string, signedDocument?: File) => {
    if (!decision) return
    const { task, approved } = decision
    setApproving(true)
    try {
      // Forward the signed/approved document (required to approve) — previously
      // this embedded approve dropped the file, so the signed copy never attached.
      await taskService.approve(task.taskId, approved, remarks || undefined, signedDocument)
      toast.success(approved ? 'Task approved' : 'Task sent back')
      setDecision(null)
      setViewTask(null)
      await reload()
    } catch (e) {
      toast.error(e instanceof Error ? e.message : 'Failed to submit decision')
    } finally { setApproving(false) }
  }

  // Modal form state. Add Task picks a taxonomy-configured task (predefined option) for
  // the ticket's locked item; optionId holds the selection. form.description = remarks.
  const [form, setForm] = useState({ title: '', description: '', taxonomyId: '', requiresApproval: false })
  const [optionId, setOptionId] = useState('')
  // ALL tasks configured for the item (the Add Task dropdown — includes mandatory +
  // already-added ones so you can add another instance).
  const [allOptions, setAllOptions] = useState<PredefinedTaskOption[]>([])
  const [files, setFiles] = useState<File[]>([])
  const [submitting, setSubmitting] = useState(false)

  // Optional predefined tasks for this ticket's node, offered for one-click add.
  const [options, setOptions] = useState<PredefinedTaskOption[]>([])
  const [addingOption, setAddingOption] = useState<number | null>(null)
  // Confirm before adding a recommended task.
  const [confirmOption, setConfirmOption] = useState<PredefinedTaskOption | null>(null)

  const reload = async () => {
    setLoading(true)
    try {
      const [res, opt] = await Promise.all([
        taskService.listByTicket(ticketId),
        taskService.predefinedOptions(ticketId).catch(() => ({ data: [] as PredefinedTaskOption[] })),
      ])
      if (res.data) setTasks(res.data)
      setOptions(opt.data || [])
      onTasksChanged?.()
    } catch { /* silent */ }
    finally { setLoading(false) }
  }

  const addPredefined = async (opt: PredefinedTaskOption, remarks?: string) => {
    setConfirmOption(null)
    setAddingOption(opt.predefinedTaskId)
    try {
      await taskService.addPredefined(opt.predefinedTaskId, ticketId, remarks)
      toast.success(`Added "${opt.taskName}"`)
      await reload()
    } catch (e) {
      toast.error(e instanceof Error ? e.message : 'Failed to add task')
    } finally { setAddingOption(null) }
  }

  const openComplete = (task: FinanceTask) => { setMenuOpenId(null); setViewTask(null); setCompleteTarget(task) }
  const submitComplete = async (remarks: string, files: File[]) => {
    if (!completeTarget) return
    setCompleting(true)
    try {
      if (files.length) await taskService.uploadAttachments(completeTarget.taskId, files)
      await taskService.complete(completeTarget.taskId, remarks)
      toast.success('Task completed')
      setCompleteTarget(null)
      await reload()
    } catch (e) {
      toast.error(e instanceof Error ? e.message : 'Failed to complete task')
    } finally { setCompleting(false) }
  }

  const openReassign = async (task: FinanceTask) => {
    setMenuOpenId(null)
    setViewTask(null)
    setReassignTask(task)
    setAssignUserId(task.assignedToUserId ? String(task.assignedToUserId) : '')
    setReassignReason('')
    if (assignUsers.length === 0) {
      try {
        const r = await taskService.assignableUsers()
        setAssignUsers(r.data || [])
      } catch { /* silent */ }
    }
  }

  const submitReassign = async () => {
    if (!reassignTask || !assignUserId || !reassignReason.trim()) return
    setReassigning(true)
    try {
      await taskService.reassign(reassignTask.taskId, Number(assignUserId), reassignReason.trim())
      toast.success('Task reassigned')
      setReassignTask(null)
      await reload()
    } catch (e) {
      toast.error(e instanceof Error ? e.message : 'Failed to reassign task')
    } finally { setReassigning(false) }
  }

  const openCancel = (task: FinanceTask) => {
    setMenuOpenId(null)
    setViewTask(null)
    setCancelReason('')
    setCancelTask(task)
  }

  const submitCancel = async () => {
    if (!cancelTask || !cancelReason.trim()) return
    setCancelling(true)
    try {
      await taskService.cancel(cancelTask.taskId, cancelReason.trim())
      toast.success('Task cancelled')
      setCancelTask(null)
      await reload()
    } catch (e) {
      toast.error(e instanceof Error ? e.message : 'Failed to cancel task')
    } finally { setCancelling(false) }
  }

  // Put a task On Hold, or resume it (resuming holds the other active task — one
  // active task at a time, enforced server-side).
  // Resume only (status === 'In Progress'); holding goes through the modal below.
  const setTaskStatus = async (task: FinanceTask, status: 'In Progress') => {
    setMenuOpenId(null)
    try {
      await taskService.updateStatus(task.taskId, status)
      toast.success('Task resumed')
      await reload()
    } catch (e) {
      toast.error(e instanceof Error ? e.message : 'Failed to update task')
    }
  }

  const openHold = (task: FinanceTask) => { setMenuOpenId(null); setHoldReason(''); setHoldTask(task) }
  const submitHold = async () => {
    if (!holdTask || countWords(holdReason) < MIN_REASON_WORDS) return
    setHolding(true)
    try {
      await taskService.updateStatus(holdTask.taskId, 'On Hold', holdReason.trim())
      toast.success('Task put on hold | the requestor and ticket assignee have been notified')
      setHoldTask(null)
      await reload()
      onTasksChanged?.()
    } catch (e) {
      toast.error(e instanceof Error ? e.message : 'Failed to put task on hold')
    } finally { setHolding(false) }
  }

  useEffect(() => { reload() /* eslint-disable-next-line react-hooks/exhaustive-deps */ }, [ticketId])

  const openModal = async () => {
    setForm({ title: '', description: '', taxonomyId: '', requiresApproval: false })
    setOptionId('')
    setFiles([])
    setModalOpen(true)
    try { const r = await taskService.predefinedAll(ticketId); setAllOptions(r.data || []) }
    catch { setAllOptions([]) }
  }

  const formValid = optionId !== ''   // a configured task must be selected

  const submit = async () => {
    if (!optionId) return
    setSubmitting(true)
    try {
      // Spawn the chosen taxonomy-configured task (its SLA/priority/approval + the
      // round-robin assignee are applied server-side). Remarks = description.
      const res = await taskService.addPredefined(Number(optionId), ticketId, form.description.trim() || undefined)
      if (res.data && files.length > 0) {
        await taskService.uploadAttachments(res.data, files)
      }
      toast.success('Task added')
      setModalOpen(false)
      reload()
    } catch (e) {
      toast.error(e instanceof Error ? e.message : 'Failed to add task')
    } finally { setSubmitting(false) }
  }


  const openCount = tasks.filter(t => t.status === 'Pending' || t.status === 'In Progress' || t.status === 'On Hold').length
  const awaitingApprovalCount = tasks.filter(t => t.status === 'Awaiting Approval').length

  // Bubble the awaiting-approval count up so the ticket header can show a badge.
  useEffect(() => {
    onAwaitingApprovalCountChange?.(awaitingApprovalCount)
    /* eslint-disable-next-line react-hooks/exhaustive-deps */
  }, [awaitingApprovalCount])

  // Bubble the count of tasks that block resolving the ticket.
  const blockingTaskCount = openCount + awaitingApprovalCount
  useEffect(() => {
    onOpenTaskCountChange?.(blockingTaskCount)
    /* eslint-disable-next-line react-hooks/exhaustive-deps */
  }, [blockingTaskCount])

  const overdueCount = tasks.filter(t => t.isOverdue && t.status !== 'Completed' && t.status !== 'Cancelled').length

  return (
    <Card>
      {/* Header: compact, with meaningful at-a-glance metrics */}
      <div className="px-4 py-2.5 border-b border-border bg-muted/30 rounded-t-xl flex items-center justify-between gap-3">
        <div className="flex items-center gap-2.5 min-w-0">
          <ListChecks className="h-4 w-4 text-info shrink-0" />
          <h3 className="text-[14px] font-semibold text-foreground">Tasks</h3>
          <div className="flex items-center gap-1.5 flex-wrap">
            {tasks.length > 0 && <MetricChip tone="neutral">{tasks.length} total</MetricChip>}
            {openCount > 0 && <MetricChip tone="blue">{openCount} open</MetricChip>}
            {awaitingApprovalCount > 0 && <MetricChip tone="amber">{awaitingApprovalCount} awaiting</MetricChip>}
            {overdueCount > 0 && <MetricChip tone="rose">{overdueCount} overdue</MetricChip>}
          </div>
        </div>
        {canAddTask && (
          <Button size="sm" onClick={openModal} className="gap-1.5 h-8 text-[12px] shrink-0" style={{ background: 'linear-gradient(135deg, #B8962E 0%, #D4AF5A 100%)', color: '#0C1524' }}>
            <Plus className="h-3.5 w-3.5" /> Add Task
          </Button>
        )}
      </div>

      {/* Recommended (optional predefined) tasks for this node */}
      {canAddTask && options.length > 0 && (
        <div className="px-4 py-2.5 border-b border-border bg-gradient-to-r from-amber-50/60 to-transparent dark:from-amber-950/10">
          <p className="text-[12.5px] font-medium text-foreground/80 mb-2">Optional tasks you can add for this category</p>
          <div className="flex flex-wrap gap-2">
            {options.map(o => (
              <button
                key={o.predefinedTaskId}
                onClick={() => setConfirmOption(o)}
                disabled={addingOption === o.predefinedTaskId}
                className="group flex items-center gap-2.5 rounded-lg border border-amber-300/50 dark:border-amber-800/40 bg-card px-3 py-2 text-left hover:border-amber-400 hover:shadow-sm transition-all disabled:opacity-50"
              >
                <span className="flex h-6 w-6 items-center justify-center rounded-md bg-amber-100 dark:bg-amber-900/30 text-amber-600 group-hover:bg-amber-200 transition-colors">
                  {addingOption === o.predefinedTaskId ? <Loader2 className="h-3.5 w-3.5 animate-spin" /> : <Plus className="h-3.5 w-3.5" />}
                </span>
                <span className="min-w-0">
                  <span className="block text-[12.5px] font-medium text-foreground leading-tight">{o.taskName}</span>
                  {o.slaText && <span className="block text-[10.5px] text-muted-foreground">Effort · {o.slaText}{o.priority ? ` · ${o.priority}` : ''}</span>}
                </span>
              </button>
            ))}
          </div>
        </div>
      )}

      {loading ? (
        <div className="p-6 text-center text-[12px] text-muted-foreground"><Loader2 className="h-4 w-4 animate-spin mx-auto" /></div>
      ) : tasks.length === 0 ? (
        <div className="px-4 py-8 text-center">
          <ListChecks className="h-7 w-7 mx-auto mb-2 text-muted-foreground/30" />
          <p className="text-[13px] text-muted-foreground">No tasks yet.{canAddTask && <> Use a recommendation above or <button onClick={openModal} className="text-info hover:underline cursor-pointer">add a task</button>.</>}</p>
        </div>
      ) : (
        <div className="p-2.5 space-y-1.5">
          {[...tasks].sort((a, b) =>
            // Active task (In Progress) always pinned to the top; rest by creation order.
            ((a.status === 'In Progress' ? 0 : 1) - (b.status === 'In Progress' ? 0 : 1))
            || (new Date(a.createdDate).getTime() - new Date(b.createdDate).getTime())
            || (a.taskId - b.taskId)
          ).map((t, i) => {
            const open = t.status === 'In Progress' || t.status === 'Pending' || t.status === 'On Hold'
            const isActive = t.status === 'In Progress'
            const dl = deadlineChip(t)
            const sp = statusPill(t.status)
            const StatusIcon = sp.Icon
            return (
              <div
                key={t.taskId}
                onClick={() => openViewTask(t.taskId)}
                className={cn(
                  'group relative flex items-center gap-2.5 rounded-lg border border-l-4 pl-2.5 pr-2.5 py-2.5 cursor-pointer transition-all',
                  isActive
                    // Active: tinted background + blue ring so it clearly stands apart.
                    ? 'border-blue-300 dark:border-blue-800 bg-blue-50/70 dark:bg-blue-950/25 shadow-sm ring-1 ring-blue-200/80 dark:ring-blue-900/50 hover:shadow'
                    // Non-active: muted card, brightens on hover.
                    : 'border-border/70 bg-card opacity-90 hover:opacity-100 hover:border-border hover:shadow-sm',
                )}
                style={{ borderLeftColor: accentHex(t) }}
              >
                {/* sequence (first → last) */}
                <span className="w-4 shrink-0 text-center text-[11px] font-medium text-muted-foreground/50 tabular-nums">{i + 1}</span>

                {/* assignee avatar */}
                <span className="flex h-9 w-9 shrink-0 items-center justify-center rounded-full text-[11px] font-semibold text-white shadow-sm"
                  style={avatarStyle(t.assignedToName || '')} title={t.assignedToName || 'Unassigned'}>
                  {initials(t.assignedToName)}
                </span>

                {/* main */}
                <div className="flex-1 min-w-0">
                  <div className="flex items-center gap-2 min-w-0">
                    <p className="flex-1 min-w-0 text-[15px] font-semibold text-foreground truncate">{t.title}</p>
                    {/* pill cluster — status · deadline · rework, grouped */}
                    <div className="flex items-center gap-1.5 shrink-0">
                      <span className={cn('inline-flex items-center gap-1 rounded-full px-2 py-0.5 text-[10.5px] font-semibold', sp.cls)}>
                        <StatusIcon className="h-3 w-3" /> {sp.label}
                      </span>
                      {dl && (
                        <span className={cn('inline-flex items-center gap-1 rounded-full px-2 py-0.5 text-[10.5px] font-semibold', dl.cls)}>
                          <dl.Icon className="h-3 w-3" /> {dl.text}
                        </span>
                      )}
                      {t.approvalStatus === 'Rejected' && t.status !== 'Completed' && (
                        <span className="inline-flex items-center rounded-full px-2 py-0.5 text-[10.5px] font-semibold bg-rose-100 text-rose-700 dark:bg-rose-950/40 dark:text-rose-300">Rework</span>
                      )}
                    </div>
                  </div>
                  <div className="flex items-center gap-x-2.5 gap-y-0.5 mt-1 flex-wrap text-[12px] text-muted-foreground">
                    <span className="text-foreground font-medium">{t.assignedToName || 'Unassigned'}</span>
                    {t.createdByName && <span className="text-muted-foreground/70">· by {t.createdByName}</span>}
                    <span className="text-muted-foreground/60">· {createdLabel(t.createdDate)}</span>
                    {t.status === 'Awaiting Approval' && (
                      <span className="inline-flex items-center gap-1 text-[11px] text-amber-600 dark:text-amber-400">
                        <Hourglass className="h-3 w-3" /> SLA paused{t.approverName ? ` · ${t.approverName}` : ''}
                      </span>
                    )}
                  </div>
                </div>

                {/* quick actions */}
                <div className="flex items-center gap-1 shrink-0" onClick={e => e.stopPropagation()}>
                  <button onClick={() => openViewTask(t.taskId)} title="View task"
                    className="flex h-7 w-7 items-center justify-center rounded-md text-muted-foreground hover:bg-accent hover:text-foreground transition-colors cursor-pointer">
                    <Eye className="h-4 w-4" />
                  </button>
                  <div className="relative">
                    <button onClick={() => setMenuOpenId(menuOpenId === t.taskId ? null : t.taskId)}
                      className="flex h-7 w-7 items-center justify-center rounded-md text-muted-foreground hover:bg-accent hover:text-foreground transition-colors cursor-pointer">
                      <MoreHorizontal className="h-4 w-4" />
                    </button>
                    {menuOpenId === t.taskId && (
                      <>
                        <div className="fixed inset-0 z-40" onClick={() => setMenuOpenId(null)} />
                        <div className="absolute right-0 top-8 z-50 w-44 rounded-lg border bg-card py-1 shadow-lg"
                          style={{ borderColor: isDark ? 'rgba(255,255,255,0.1)' : '#E2E8F0' }}>
                          <button onClick={() => { setMenuOpenId(null); openViewTask(t.taskId) }}
                            className="flex w-full items-center gap-2 px-3 py-1.5 text-[12px] text-foreground hover:bg-accent/50 cursor-pointer">
                            <ListChecks className="h-3.5 w-3.5 text-muted-foreground" /> Open details
                          </button>
                          {canHold && !locked && (t.status === 'In Progress' || t.status === 'Pending') && (
                            <button onClick={() => openHold(t)}
                              className="flex w-full items-center gap-2 px-3 py-1.5 text-[12px] text-foreground hover:bg-accent/50 cursor-pointer">
                              <PauseCircle className="h-3.5 w-3.5 text-amber-500" /> Put on hold
                            </button>
                          )}
                          {canHold && !locked && t.status === 'On Hold' && (
                            <button onClick={() => setTaskStatus(t, 'In Progress')}
                              className="flex w-full items-center gap-2 px-3 py-1.5 text-[12px] text-foreground hover:bg-accent/50 cursor-pointer">
                              <Play className="h-3.5 w-3.5 text-blue-500" /> Resume task
                            </button>
                          )}
                          {canReassign && open && (
                            <button onClick={() => openReassign(t)}
                              className="flex w-full items-center gap-2 px-3 py-1.5 text-[12px] text-foreground hover:bg-accent/50 cursor-pointer">
                              <UserCog className="h-3.5 w-3.5 text-muted-foreground" /> Reassign
                            </button>
                          )}
                          {open && canCancel && (
                            <button onClick={() => openCancel(t)}
                              className="flex w-full items-center gap-2 px-3 py-1.5 text-[12px] text-rose-600 dark:text-rose-400 hover:bg-rose-50 dark:hover:bg-rose-950/30 cursor-pointer">
                              <X className="h-3.5 w-3.5" /> Cancel task
                            </button>
                          )}
                        </div>
                      </>
                    )}
                  </div>
                </div>
              </div>
            )
          })}
        </div>
      )}

      {modalOpen && <AddTaskModal
        isDark={isDark}
        onClose={() => setModalOpen(false)}
        onSubmit={submit}
        submitting={submitting}
        formValid={!!formValid}
        description={form.description}
        setDescription={v => setForm(p => ({ ...p, description: v }))}
        options={allOptions}
        addedNames={tasks.filter(t => t.status !== 'Cancelled').map(t => t.title)}
        optionId={optionId} setOptionId={setOptionId}
        files={files} setFiles={setFiles}
        inherited={{ businessUnitLabel, sectionLabel, categoryName, subCategoryName, itemName }}
      />}

      {(viewTask || viewLoading) && <ViewTaskModal
        isDark={isDark} task={viewTask} loading={viewLoading}
        myUserId={myUserId} canReassign={canReassign} canCancel={canCancel} isAdmin={isAdmin}
        attachments={viewAttachments} approving={approving}
        onClose={() => setViewTask(null)}
        onComplete={openComplete}
        onReassign={openReassign}
        onCancel={openCancel}
        onDecide={(t, approved) => setDecision({ task: t, approved })}
      />}

      {completeTarget && <CompleteTaskModal
        taskTitle={completeTarget.title}
        requiresApproval={completeTarget.requiresApproval}
        submitting={completing}
        onConfirm={submitComplete}
        onClose={() => setCompleteTarget(null)}
        {...(completeTarget.approvalStatus === 'Rejected'
          ? { title: 'Resubmit task', submitLabel: 'Resubmit', remarksLabel: 'Resubmission remarks' }
          : {})}
      />}

      {decision && <ApproveDecisionModal
        mode={decision.approved ? 'approve' : 'reject'}
        taskId={decision.task.taskId}
        taskTitle={decision.task.title}
        completionRemarks={decision.task.completionRemarks}
        submitting={approving}
        onConfirm={submitDecision}
        onClose={() => setDecision(null)}
      />}

      {reassignTask && <ReassignTaskModal
        isDark={isDark} task={reassignTask} users={assignUsers}
        value={assignUserId} onChange={setAssignUserId}
        reason={reassignReason} onReasonChange={setReassignReason}
        submitting={reassigning} onSubmit={submitReassign}
        onClose={() => setReassignTask(null)}
      />}

      {cancelTask && <CancelTaskModal
        isDark={isDark} task={cancelTask}
        reason={cancelReason} onReasonChange={setCancelReason}
        submitting={cancelling} onSubmit={submitCancel}
        onClose={() => setCancelTask(null)}
      />}

      {holdTask && <HoldTaskModal
        isDark={isDark} task={holdTask}
        reason={holdReason} onReasonChange={setHoldReason}
        submitting={holding} onSubmit={submitHold}
        onClose={() => setHoldTask(null)}
      />}

      {confirmOption && <AddOptionConfirmModal
        isDark={isDark} option={confirmOption}
        adding={addingOption === confirmOption.predefinedTaskId}
        onConfirm={remarks => addPredefined(confirmOption, remarks)}
        onClose={() => setConfirmOption(null)}
      />}
    </Card>
  )
}

function AddOptionConfirmModal({ isDark, option, adding, onConfirm, onClose }: {
  isDark: boolean; option: PredefinedTaskOption; adding: boolean; onConfirm: (remarks: string) => void; onClose: () => void
}) {
  useBodyScrollLock(true)
  const [remarks, setRemarks] = useState('')
  return (
    <div className="fixed inset-0 z-[60] flex items-center justify-center" style={{ background: 'rgba(0,0,0,0.5)' }} onClick={onClose}>
      <div className="bg-card rounded-xl w-full max-w-[440px] overflow-hidden shadow-2xl" onClick={e => e.stopPropagation()}>
        <div className="flex items-center justify-between px-5 py-3.5" style={{ background: '#0F2B5B' }}>
          <p className="text-[15px] font-semibold text-white">Add task</p>
          <button onClick={onClose} className="rounded-md p-1.5 text-white/60 hover:text-white hover:bg-white/10 transition-colors cursor-pointer"><X className="h-4 w-4" /></button>
        </div>
        <div className="p-5 space-y-4" style={{ background: isDark ? 'var(--color-card)' : '#FAFBFC' }}>
          <p className="text-[12.5px] text-muted-foreground leading-relaxed">This will create another task under this ticket and start it right away, auto-assigned from this category's pool.</p>
          <div className="rounded-lg border p-3" style={{ borderColor: isDark ? 'rgba(255,255,255,0.08)' : '#E2E8F0', background: isDark ? 'rgba(255,255,255,0.02)' : '#fff' }}>
            <DetailRow label="Task" value={option.taskName} />
            <DetailRow label="SLA" value={option.slaText} />
            {option.priority && <DetailRow label="Priority" value={option.priority} />}
          </div>
          <div>
            <label className="text-[11px] font-medium text-muted-foreground uppercase tracking-wider mb-1.5 block">Remarks <span className="normal-case text-muted-foreground/60">(optional)</span></label>
            <Textarea value={remarks} onChange={e => setRemarks(e.target.value)} rows={3}
              placeholder="e.g. Book invoice number INV-12345 against PO-998…" />
            <p className="text-[10px] text-muted-foreground mt-1">Shown to the assignee on the task and in the task details.</p>
          </div>
        </div>
        <div className="flex justify-end gap-2 px-5 py-3 border-t" style={{ borderColor: isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0' }}>
          <Button variant="outline" size="sm" onClick={onClose}>Cancel</Button>
          <Button size="sm" disabled={adding} onClick={() => onConfirm(remarks)} className="gap-1.5">
            {adding ? <Loader2 className="h-3.5 w-3.5 animate-spin" /> : <Plus className="h-3.5 w-3.5" />} Add task
          </Button>
        </div>
      </div>
    </div>
  )
}

// ── Visual helpers ──────────────────────────────────────────────────────────
function initials(name?: string | null): string {
  const p = (name || '').trim().split(/\s+/)
  return ((p[0]?.[0] || '') + (p[1]?.[0] || '')).toUpperCase() || 'NA'
}
function createdLabel(iso?: string): string {
  if (!iso) return ''
  return 'Created ' + new Date(iso).toLocaleString('en-GB', { day: '2-digit', month: 'short', hour: 'numeric', minute: '2-digit', hour12: true })
}
// Deterministic avatar colour from the name, so each person reads consistently.
function avatarStyle(name: string): React.CSSProperties {
  let h = 0
  for (let i = 0; i < name.length; i++) h = (h * 31 + name.charCodeAt(i)) % 360
  return { backgroundImage: `linear-gradient(135deg, hsl(${h} 52% 42%), hsl(${(h + 28) % 360} 56% 36%))` }
}
function accentHex(t: FinanceTask): string {
  if (t.status === 'Completed') return '#34d399'
  if (t.isOverdue) return '#f43f5e'
  if (t.status === 'Awaiting Approval') return '#fbbf24'
  if (t.status === 'Cancelled') return '#cbd5e1'
  return '#60a5fa'
}
type Chip = { text: string; cls: string; Icon: typeof Clock }
function deadlineChip(t: FinanceTask): Chip | null {
  if (!t.dueDate || t.status === 'Completed' || t.status === 'Cancelled') return null
  const dayMs = 86400000
  const days = Math.ceil((new Date(t.dueDate).getTime() - Date.now()) / dayMs)
  const date = new Date(t.dueDate).toLocaleDateString('en-GB', { day: '2-digit', month: 'short' })
  if (t.isOverdue || days < 0) {
    const od = Math.abs(days)
    return { text: od > 0 ? `Overdue ${od}d` : 'Overdue', Icon: AlertTriangle,
      cls: 'bg-rose-100 text-rose-700 ring-1 ring-rose-200 dark:bg-rose-950/40 dark:text-rose-300 dark:ring-rose-900' }
  }
  if (days <= 2) {
    return { text: days === 0 ? 'Due today' : `Due ${date} · ${days}d`, Icon: Clock,
      cls: 'bg-amber-100 text-amber-700 ring-1 ring-amber-200 dark:bg-amber-950/40 dark:text-amber-300 dark:ring-amber-900' }
  }
  return { text: `Due ${date}`, Icon: Clock,
    cls: 'bg-emerald-100 text-emerald-700 ring-1 ring-emerald-200 dark:bg-emerald-950/40 dark:text-emerald-300 dark:ring-emerald-900' }
}
function statusPill(status: string): { cls: string; Icon: typeof Clock; label: string } {
  switch (status) {
    case 'In Progress':       return { cls: 'bg-blue-100 text-blue-700 dark:bg-blue-950/40 dark:text-blue-300', Icon: CircleDot, label: 'Active' }
    case 'On Hold':           return { cls: 'bg-amber-100 text-amber-700 dark:bg-amber-950/40 dark:text-amber-300', Icon: PauseCircle, label: 'On Hold' }
    case 'Awaiting Approval': return { cls: 'bg-amber-100 text-amber-800 dark:bg-amber-950/40 dark:text-amber-300', Icon: Hourglass, label: 'Awaiting Approval' }
    case 'Completed':         return { cls: 'bg-emerald-100 text-emerald-700 dark:bg-emerald-950/40 dark:text-emerald-300', Icon: CheckCircle2, label: 'Completed' }
    case 'Cancelled':         return { cls: 'bg-slate-100 text-slate-500 dark:bg-slate-800 dark:text-slate-400', Icon: X, label: 'Cancelled' }
    default:                  return { cls: 'bg-slate-100 text-slate-600 dark:bg-slate-800 dark:text-slate-300', Icon: Circle, label: status }
  }
}
function MetricChip({ tone, children }: { tone: 'neutral' | 'blue' | 'amber' | 'rose'; children: React.ReactNode }) {
  const map = {
    neutral: 'bg-muted text-muted-foreground',
    blue: 'bg-blue-100 text-blue-700 dark:bg-blue-950/40 dark:text-blue-300',
    amber: 'bg-amber-100 text-amber-700 dark:bg-amber-950/40 dark:text-amber-300',
    rose: 'bg-rose-100 text-rose-700 dark:bg-rose-950/40 dark:text-rose-300',
  }
  return <span className={cn('rounded-full px-2 py-0.5 text-[10.5px] font-semibold', map[tone])}>{children}</span>
}

function ReassignTaskModal({ isDark, task, users, value, onChange, reason, onReasonChange, submitting, onSubmit, onClose }: {
  isDark: boolean; task: FinanceTask; users: AssignableUser[]
  value: string; onChange: (v: string) => void
  reason: string; onReasonChange: (v: string) => void
  submitting: boolean; onSubmit: () => void; onClose: () => void
}) {
  useBodyScrollLock(true)
  const changed = value && Number(value) !== task.assignedToUserId
  return (
    <div className="fixed inset-0 z-[60] flex items-center justify-center" style={{ background: 'rgba(0,0,0,0.5)' }} onClick={onClose}>
      <div className="bg-card rounded-xl w-full max-w-[460px] overflow-hidden shadow-2xl" onClick={e => e.stopPropagation()}>
        <div className="flex items-center justify-between px-5 py-3.5" style={{ background: '#0F2B5B' }}>
          <div>
            <p className="text-[15px] font-semibold text-white">Reassign task</p>
            <p className="text-[11px] text-white/50 truncate max-w-[360px]">{task.title}</p>
          </div>
          <button onClick={onClose} className="rounded-md p-1.5 text-white/60 hover:text-white hover:bg-white/10 transition-colors cursor-pointer"><X className="h-4 w-4" /></button>
        </div>
        <div className="p-5 space-y-3.5" style={{ background: isDark ? 'var(--color-card)' : '#FAFBFC' }}>
          <div className="flex items-center gap-2 text-[12px] text-muted-foreground">
            <span className="flex h-7 w-7 items-center justify-center rounded-full text-[10px] font-semibold text-white" style={avatarStyle(task.assignedToName || '')}>{initials(task.assignedToName)}</span>
            Currently <strong className="text-foreground">{task.assignedToName || 'Unassigned'}</strong>
          </div>
          <div>
            <Label required>Reassign to</Label>
            <SearchableSelect
              value={value}
              onChange={onChange}
              placeholder={users.length ? 'Select a user' : 'Loading users...'}
              options={users.map(u => ({ value: u.userId, label: u.fullName, keywords: u.email || '' }))}
            />
          </div>
          <div>
            <Label required>Reason for reassignment</Label>
            <Textarea value={reason} onChange={e => onReasonChange(e.target.value)} rows={3}
              placeholder="Why is this task being reassigned? (recorded in the ticket audit history)" maxLength={500} />
          </div>
          <p className="text-[11px] text-muted-foreground flex items-center gap-1.5">
            <Clock className="h-3 w-3" /> The task SLA is recalculated from now for the new owner.
          </p>
        </div>
        <div className="flex justify-end gap-2 px-5 py-3 border-t" style={{ borderColor: isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0' }}>
          <Button variant="outline" size="sm" onClick={onClose}>Cancel</Button>
          <Button size="sm" disabled={!changed || !reason.trim() || submitting} onClick={onSubmit}>
            {submitting ? <Loader2 className="h-3.5 w-3.5 animate-spin mr-1" /> : null} Reassign
          </Button>
        </div>
      </div>
    </div>
  )
}

function CancelTaskModal({ isDark, task, reason, onReasonChange, submitting, onSubmit, onClose }: {
  isDark: boolean; task: FinanceTask
  reason: string; onReasonChange: (v: string) => void
  submitting: boolean; onSubmit: () => void; onClose: () => void
}) {
  useBodyScrollLock(true)
  return (
    <div className="fixed inset-0 z-[60] flex items-center justify-center" style={{ background: 'rgba(0,0,0,0.5)' }} onClick={onClose}>
      <div className="bg-card rounded-xl w-full max-w-[440px] overflow-hidden shadow-2xl" onClick={e => e.stopPropagation()}>
        <div className="flex items-center justify-between px-5 py-3.5" style={{ background: '#7F1D1D' }}>
          <div>
            <p className="text-[15px] font-semibold text-white">Cancel task</p>
            <p className="text-[11px] text-white/60 truncate max-w-[360px]">{task.title}</p>
          </div>
          <button onClick={onClose} className="rounded-md p-1.5 text-white/60 hover:text-white hover:bg-white/10 transition-colors cursor-pointer"><X className="h-4 w-4" /></button>
        </div>
        <div className="p-5 space-y-3" style={{ background: isDark ? 'var(--color-card)' : '#FAFBFC' }}>
          <p className="text-[12.5px] text-muted-foreground">This task will be marked <strong className="text-foreground">Cancelled</strong> and removed from the active queue. This is recorded in the ticket audit history.</p>
          <div>
            <Label required>Reason for cancelling</Label>
            <Textarea value={reason} onChange={e => onReasonChange(e.target.value)} rows={3}
              placeholder="Why is this task no longer needed?" maxLength={500} />
          </div>
        </div>
        <div className="flex justify-end gap-2 px-5 py-3 border-t" style={{ borderColor: isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0' }}>
          <Button variant="outline" size="sm" onClick={onClose}>Keep task</Button>
          <Button size="sm" disabled={!reason.trim() || submitting} onClick={onSubmit}
            style={{ background: '#DC2626', color: 'white' }}>
            {submitting ? <Loader2 className="h-3.5 w-3.5 animate-spin mr-1" /> : null} Cancel task
          </Button>
        </div>
      </div>
    </div>
  )
}

function HoldTaskModal({ isDark, task, reason, onReasonChange, submitting, onSubmit, onClose }: {
  isDark: boolean; task: FinanceTask
  reason: string; onReasonChange: (v: string) => void
  submitting: boolean; onSubmit: () => void; onClose: () => void
}) {
  useBodyScrollLock(true)
  return (
    <div className="fixed inset-0 z-[60] flex items-center justify-center" style={{ background: 'rgba(0,0,0,0.5)' }} onClick={onClose}>
      <div className="bg-card rounded-xl w-full max-w-[440px] overflow-hidden shadow-2xl" onClick={e => e.stopPropagation()}>
        <div className="flex items-center justify-between px-5 py-3.5" style={{ background: '#92660E' }}>
          <div>
            <p className="text-[15px] font-semibold text-white">Put task on hold</p>
            <p className="text-[11px] text-white/60 truncate max-w-[360px]">{task.title}</p>
          </div>
          <button onClick={onClose} className="rounded-md p-1.5 text-white/60 hover:text-white hover:bg-white/10 transition-colors cursor-pointer"><X className="h-4 w-4" /></button>
        </div>
        <div className="p-5 space-y-3" style={{ background: isDark ? 'var(--color-card)' : '#FAFBFC' }}>
          <p className="text-[12.5px] text-muted-foreground">This task's SLA pauses while it's on hold. The reason is recorded in the ticket history &amp; timeline, and the <strong className="text-foreground">requestor and ticket assignee are emailed</strong>.</p>
          <div>
            <Label required>Reason for putting on hold</Label>
            <Textarea value={reason} onChange={e => onReasonChange(e.target.value)} rows={3}
              placeholder={`Why is this task being put on hold? (at least ${MIN_REASON_WORDS} words)`} maxLength={500} autoFocus />
            {(() => { const w = countWords(reason); const short = w < MIN_REASON_WORDS; return (
              <p className={cn('text-[10.5px] mt-1', short ? 'text-destructive' : 'text-muted-foreground')}>
                {short ? `At least ${MIN_REASON_WORDS} words required` : 'Looks good'} · {w} word{w === 1 ? '' : 's'}
              </p>
            )})()}
          </div>
        </div>
        <div className="flex justify-end gap-2 px-5 py-3 border-t" style={{ borderColor: isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0' }}>
          <Button variant="outline" size="sm" onClick={onClose}>Cancel</Button>
          <Button size="sm" disabled={countWords(reason) < MIN_REASON_WORDS || submitting} onClick={onSubmit}
            style={{ background: '#B8962E', color: '#0C1524' }}>
            {submitting ? <Loader2 className="h-3.5 w-3.5 animate-spin mr-1" /> : null} Put on hold
          </Button>
        </div>
      </div>
    </div>
  )
}

function InheritedRow({ label, value }: { label: string; value?: string | null }) {
  return (
    <div>
      <p className="text-[10px] font-medium uppercase tracking-wider text-muted-foreground">{label}</p>
      <p className="text-[12.5px] font-medium text-foreground mt-0.5">{value || 'N/A'}</p>
    </div>
  )
}

function AddTaskModal({
  isDark, onClose, onSubmit, submitting, formValid,
  description, setDescription, options, addedNames, optionId, setOptionId, files, setFiles, inherited,
}: {
  isDark: boolean
  onClose: () => void
  onSubmit: () => void
  submitting: boolean
  formValid: boolean
  description: string
  setDescription: (v: string) => void
  options: PredefinedTaskOption[]
  addedNames: string[]
  optionId: string
  setOptionId: (v: string) => void
  files: File[]
  setFiles: (updater: (p: File[]) => File[]) => void
  inherited: { businessUnitLabel?: string | null; sectionLabel?: string | null; categoryName?: string | null; subCategoryName?: string | null; itemName?: string | null }
}) {
  useBodyScrollLock(true)
  const selected = options.find(o => String(o.predefinedTaskId) === optionId)
  const addedSet = new Set(addedNames.map(n => (n || '').trim().toLowerCase()))
  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center" style={{ background: 'rgba(0,0,0,0.5)' }} onClick={onClose}>
      <div className="bg-card rounded-xl w-full max-w-[640px] overflow-hidden shadow-2xl" onClick={e => e.stopPropagation()}>
        <div className="flex items-center justify-between px-5 py-3.5" style={{ background: '#0F2B5B' }}>
          <div>
            <p className="text-[15px] font-semibold text-white">Add Task</p>
            <p className="text-[11px] text-white/50">Pick a task configured for this item — it starts right away, auto-assigned.</p>
          </div>
          <button onClick={onClose} className="rounded-md p-1.5 text-white/60 hover:text-white hover:bg-white/10 transition-colors cursor-pointer">
            <X className="h-4 w-4" />
          </button>
        </div>
        <div className="p-5 space-y-4" style={{ background: isDark ? 'var(--color-card)' : '#FAFBFC', maxHeight: '70vh', overflowY: 'auto' }}>
          {/* Task — the configured predefined tasks for this item (from taxonomy/settings) */}
          <div>
            <Label required>Task</Label>
            {options.length === 0 ? (
              <p className="text-[12px] text-muted-foreground italic rounded-lg border px-3 py-2.5"
                style={{ borderColor: isDark ? 'rgba(255,255,255,0.08)' : '#E2E8F0' }}>
                No tasks configured for this item in the taxonomy.
              </p>
            ) : (
              <SearchableSelect
                value={optionId}
                onChange={setOptionId}
                placeholder="Select a task…"
                options={options.map(o => ({
                  value: o.predefinedTaskId,
                  label: addedSet.has((o.taskName || '').trim().toLowerCase()) ? `${o.taskName} (already added)` : o.taskName,
                  keywords: o.taskName,
                }))}
              />
            )}
            {selected && (
              <div className="mt-2 rounded-lg border p-2.5 space-y-1.5 text-[11.5px]"
                style={{ borderColor: isDark ? 'rgba(255,255,255,0.08)' : '#E2E8F0', background: isDark ? 'rgba(255,255,255,0.02)' : '#F8FAFC' }}>
                <p className="text-info flex items-center gap-1.5">
                  <Clock className="h-3 w-3" /> SLA: {selected.slaText || (selected.slaDays ? `${selected.slaDays} days` : 'Not set')}{selected.priority ? ` · ${selected.priority} priority` : ''}
                </p>
                <p className="text-muted-foreground flex items-center gap-1.5">
                  <UserCheck className="h-3 w-3" /> Assignee: auto (round-robin from this item's staff pool)
                </p>
              </div>
            )}
          </div>

          {/* Remarks (stored on the task, shown to the assignee) */}
          <div>
            <Label>Remarks</Label>
            <Textarea value={description} onChange={e => setDescription(e.target.value)} placeholder="e.g. Book invoice number INV-12345 against PO-998…" rows={3} />
            <p className="text-[10px] text-muted-foreground mt-1">Shown to the assignee on the task.</p>
          </div>

          {/* Inherited from the parent ticket (locked) — the Item is fixed to the ticket's */}
          <div className="rounded-lg border p-3 grid grid-cols-2 gap-x-4 gap-y-3" style={{ borderColor: isDark ? 'rgba(255,255,255,0.08)' : '#E2E8F0', background: isDark ? 'rgba(255,255,255,0.02)' : '#F8FAFC' }}>
            <div className="col-span-2 -mb-1">
              <span className="text-[10px] font-semibold uppercase tracking-wider text-muted-foreground/70">Inherited from ticket</span>
            </div>
            <InheritedRow label="Business Unit" value={inherited.businessUnitLabel} />
            <InheritedRow label="Section" value={inherited.sectionLabel} />
            <InheritedRow label="Category" value={inherited.categoryName} />
            <InheritedRow label="Sub-Category" value={inherited.subCategoryName} />
            <InheritedRow label="Item" value={inherited.itemName} />
          </div>

          <div>
            <Label>Attachments</Label>
            <label className="flex items-center justify-center gap-2 rounded-lg border border-dashed py-3 cursor-pointer hover:border-gold/40 hover:bg-gold/5 transition-colors">
              <Plus className="h-4 w-4 text-muted-foreground/60" />
              <span className="text-[12px] text-muted-foreground">{files.length === 0 ? 'Click to upload files' : `${files.length} file(s) selected`}</span>
              <input type="file" multiple className="hidden" onChange={e => { if (e.target.files) setFiles(prev => [...prev, ...Array.from(e.target.files!)]) }} />
            </label>
            {files.length > 0 && (
              <div className="mt-2 space-y-1">
                {files.map((f, i) => (
                  <div key={i} className="flex items-center gap-2 text-[12px] text-foreground">
                    <span className="flex-1 truncate">{f.name}</span>
                    <button onClick={() => setFiles(p => p.filter((_, j) => j !== i))} className="text-muted-foreground hover:text-destructive cursor-pointer">
                      <X className="h-3 w-3" />
                    </button>
                  </div>
                ))}
              </div>
            )}
          </div>
        </div>
        <div className="flex justify-end gap-2 px-5 py-3 border-t" style={{ borderColor: isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0' }}>
          <Button variant="outline" size="sm" onClick={onClose}>Cancel</Button>
          <Button size="sm" disabled={!formValid || submitting} onClick={onSubmit}>
            {submitting ? <Loader2 className="h-3.5 w-3.5 animate-spin mr-1" /> : null}
            Create Task
          </Button>
        </div>
      </div>
    </div>
  )
}

function DetailRow({ label, value }: { label: string; value?: string | null }) {
  return (
    <div className="flex justify-between gap-4 py-1.5 border-b border-border/40 last:border-0">
      <span className="text-[11px] uppercase tracking-wider text-muted-foreground shrink-0">{label}</span>
      <span className="text-[12.5px] text-foreground font-medium text-right">{value || '-'}</span>
    </div>
  )
}

// Compact label/value field with a flat icon — laid out in a 2-column grid.
function DetailField({ icon: Icon, label, value }: { icon: typeof Layers; label: string; value?: string | null }) {
  return (
    <div className="flex items-start gap-2 min-w-0">
      <Icon className="h-3.5 w-3.5 mt-0.5 shrink-0 text-muted-foreground/60" />
      <div className="min-w-0">
        <p className="text-[9.5px] uppercase tracking-wider text-muted-foreground leading-tight">{label}</p>
        <p className="text-[12.5px] font-medium text-foreground break-words leading-snug mt-0.5">{value || '-'}</p>
      </div>
    </div>
  )
}

function ViewTaskModal({ isDark, task, loading, myUserId, canReassign, canCancel, isAdmin, attachments, approving, onClose, onComplete, onReassign, onCancel, onDecide }: {
  isDark: boolean; task: FinanceTask | null; loading: boolean
  myUserId?: number; canReassign: boolean; canCancel: boolean; isAdmin: boolean
  attachments: FinanceTaskAttachment[]; approving: boolean
  onClose: () => void
  onComplete: (task: FinanceTask) => void
  onReassign: (task: FinanceTask) => void
  onCancel: (task: FinanceTask) => void
  onDecide: (task: FinanceTask, approved: boolean) => void
}) {
  useBodyScrollLock(true)
  const created = task?.createdDate ? new Date(task.createdDate).toLocaleString(undefined, { dateStyle: 'medium', timeStyle: 'short' }) : null
  const approvedOn = task?.approvalDate ? new Date(task.approvalDate).toLocaleString(undefined, { dateStyle: 'medium', timeStyle: 'short' }) : null
  const completedOn = task?.completedDate ? new Date(task.completedDate).toLocaleString(undefined, { dateStyle: 'medium', timeStyle: 'short' }) : null
  // Split task attachments by type so each is shown in its own section.
  const completionAtts = attachments.filter(a => a.attachmentType !== 'Approval')
  const approvalAtts = attachments.filter(a => a.attachmentType === 'Approval')
  const renderAttachment = (a: FinanceTaskAttachment) => (
    <button key={a.attachmentId}
      onClick={() => downloadAuthenticated(`/tasks/attachments/download?stored=${encodeURIComponent(a.storedFileName)}&name=${encodeURIComponent(a.fileName)}`, a.fileName)}
      className="flex w-full items-center justify-between gap-2 rounded-md border px-2.5 py-1.5 text-left transition-colors hover:bg-accent/30 cursor-pointer"
      style={{ borderColor: isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0' }}>
      <span className="flex items-center gap-2 min-w-0">
        <Paperclip className="h-3.5 w-3.5 shrink-0 text-muted-foreground" />
        <span className="text-[12px] text-foreground truncate">{a.fileName}</span>
      </span>
      <Download className="h-3.5 w-3.5 shrink-0 text-info" />
    </button>
  )
  const open = !!task && (task.status === 'In Progress' || task.status === 'Pending')
  const isMine = !!task && myUserId != null && myUserId === task.assignedToUserId
  const isRejected = !!task && task.approvalStatus === 'Rejected'
  const canApprove = !!task && task.status === 'Awaiting Approval' && (isAdmin || (myUserId != null && myUserId === task.approverUserId))
  const sp = task ? statusPill(task.status) : null
  const dl = task ? deadlineChip(task) : null
  const SpIcon = sp?.Icon
  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center p-3 sm:p-4" style={{ background: 'rgba(0,0,0,0.5)' }} onClick={onClose}>
      <div className="bg-card rounded-xl w-full max-w-[680px] overflow-hidden shadow-2xl" onClick={e => e.stopPropagation()}>
        {/* Header: title + status + identity */}
        <div className="px-5 py-4" style={{ background: 'linear-gradient(135deg, #0F2B5B 0%, #143a73 100%)' }}>
          <div className="flex items-start justify-between gap-3">
            <div className="min-w-0">
              <div className="flex items-center gap-2 flex-wrap">
                <h4 className="text-[16px] font-semibold text-white truncate">{task?.title || 'Task'}</h4>
                {sp && SpIcon && (
                  <span className={cn('inline-flex items-center gap-1 rounded-full px-2 py-0.5 text-[10.5px] font-semibold', sp.cls)}>
                    <SpIcon className="h-3 w-3" /> {sp.label}
                  </span>
                )}
              </div>
              {task && <p className="text-[11px] text-white/50 mt-0.5">Task #{task.taskId} · Ticket {formatTicketId(task.parentWorkOrderId)}</p>}
            </div>
            <button onClick={onClose} className="rounded-md p-1.5 text-white/60 hover:text-white hover:bg-white/10 transition-colors cursor-pointer shrink-0">
              <X className="h-4 w-4" />
            </button>
          </div>
        </div>

        <div className="p-5 space-y-3.5" style={{ background: isDark ? 'var(--color-card)' : '#FAFBFC', maxHeight: '68vh', overflowY: 'auto' }}>
          {loading || !task ? (
            <div className="py-10 text-center"><Loader2 className="h-5 w-5 animate-spin mx-auto text-muted-foreground" /></div>
          ) : (
            <>
              {/* Who's on it + deadline */}
              <div className="flex items-center justify-between gap-3 rounded-lg border p-3"
                style={{ borderColor: isDark ? 'rgba(255,255,255,0.08)' : '#E2E8F0', background: isDark ? 'rgba(255,255,255,0.02)' : '#fff' }}>
                <div className="flex items-center gap-2.5 min-w-0">
                  <span className="flex h-9 w-9 shrink-0 items-center justify-center rounded-full text-[11px] font-semibold text-white" style={avatarStyle(task.assignedToName || '')}>
                    {initials(task.assignedToName)}
                  </span>
                  <div className="min-w-0">
                    <p className="text-[10px] uppercase tracking-wider text-muted-foreground">Owned by</p>
                    <p className="text-[13px] font-medium text-foreground truncate">{task.assignedToName || 'Unassigned'}</p>
                  </div>
                </div>
                {dl && (
                  <span className={cn('inline-flex items-center gap-1 rounded-md px-2 py-1 text-[11.5px] font-medium shrink-0', dl.cls)}>
                    <dl.Icon className="h-3.5 w-3.5" /> {dl.text}
                  </span>
                )}
              </div>

              {task.status === 'Awaiting Approval' && (
                <div className="flex items-center gap-2 rounded-lg border border-amber-300/50 bg-amber-50 dark:bg-amber-950/20 dark:border-amber-800/40 px-3 py-2 text-[12px] text-amber-700 dark:text-amber-300">
                  <Hourglass className="h-3.5 w-3.5" /> Awaiting approval{task.approverName ? ` from ${task.approverName}` : ''} · SLA paused
                </div>
              )}
              {task.approvalStatus === 'Rejected' && task.status !== 'Completed' && task.approvalRemarks && (
                <div className="rounded-lg border border-rose-300/50 bg-rose-50 dark:bg-rose-950/20 dark:border-rose-800/40 px-3 py-2 text-[12px] text-rose-700 dark:text-rose-300">
                  Sent back for rework: {task.approvalRemarks}
                </div>
              )}

              {task.description && (
                <div className="rounded-lg border px-3 py-2.5" style={{ borderColor: isDark ? 'rgba(255,255,255,0.08)' : '#E2E8F0', background: isDark ? 'rgba(255,255,255,0.02)' : '#fff' }}>
                  <p className="text-[10px] uppercase tracking-wider text-muted-foreground mb-1">Remarks</p>
                  <p className="text-[12.5px] text-foreground/90 leading-relaxed whitespace-pre-wrap">{task.description}</p>
                </div>
              )}

              <div className="rounded-lg border p-3.5 grid grid-cols-2 gap-x-4 gap-y-3.5" style={{ borderColor: isDark ? 'rgba(255,255,255,0.08)' : '#E2E8F0', background: isDark ? 'rgba(255,255,255,0.02)' : '#fff' }}>
                <DetailField icon={Layers} label="Category" value={task.categoryName} />
                <DetailField icon={Tag} label="Sub-Category" value={task.subCategoryName} />
                <DetailField icon={FileText} label="Item" value={task.itemName} />
                <DetailField icon={User} label="Created By" value={task.createdByName} />
                <DetailField icon={Clock} label="SLA" value={task.slaText} />
                <DetailField icon={CalendarClock} label="Created" value={created} />
                {task.requiresApproval && <DetailField icon={CheckCircle2} label="Approval" value={task.approvalStatus || 'Required'} />}
                {task.requiresApproval && task.approverName && <DetailField icon={UserCheck} label="Approver" value={task.approverName} />}
              </div>

              {/* Completion evidence (assignee uploads) — who completed it / remarks / when, as a table */}
              {(completionAtts.length > 0 || !!task.completedDate || !!task.completionRemarks) && (
                <div className="rounded-lg border p-3" style={{ borderColor: isDark ? 'rgba(255,255,255,0.08)' : '#E2E8F0', background: isDark ? 'rgba(255,255,255,0.02)' : '#fff' }}>
                  <p className="flex items-center gap-1.5 text-[10px] uppercase tracking-wider text-muted-foreground mb-2">
                    <Paperclip className="h-3 w-3" /> Completion Evidence{completionAtts.length > 0 ? ` (${completionAtts.length})` : ''}
                  </p>
                  {/* completed-by table */}
                  <div className="overflow-hidden rounded-md border mb-2.5" style={{ borderColor: isDark ? 'rgba(255,255,255,0.08)' : '#E2E8F0' }}>
                    <table className="w-full text-left">
                      <thead>
                        <tr className="text-[9.5px] uppercase tracking-wider text-muted-foreground" style={{ background: isDark ? 'rgba(255,255,255,0.04)' : '#F1F5F9' }}>
                          <th className="font-medium px-2.5 py-1.5">Completed By</th>
                          <th className="font-medium px-2.5 py-1.5">Role</th>
                          <th className="font-medium px-2.5 py-1.5 whitespace-nowrap">Completed On</th>
                        </tr>
                      </thead>
                      <tbody>
                        <tr className="border-t" style={{ borderColor: isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0' }}>
                          <td className="px-2.5 py-1.5 text-[12px] font-medium text-foreground">{task.assignedToName || '-'}</td>
                          <td className="px-2.5 py-1.5 text-[12px] text-muted-foreground">{task.assignedToRole || '-'}</td>
                          <td className="px-2.5 py-1.5 text-[12px] text-muted-foreground tabular-nums whitespace-nowrap">{completedOn || '-'}</td>
                        </tr>
                      </tbody>
                    </table>
                  </div>
                  {task.completionRemarks && (
                    <p className="text-[11.5px] text-muted-foreground mb-2"><span className="text-foreground font-medium">Remarks:</span> {task.completionRemarks}</p>
                  )}
                  {completionAtts.length > 0 && <div className="space-y-1.5">{completionAtts.map(renderAttachment)}</div>}
                </div>
              )}

              {/* Signed copy (approver) — approver name/role/timestamp as a table */}
              {(approvalAtts.length > 0 || task.approvalStatus === 'Approved') && (
                <div className="rounded-lg border p-3" style={{ borderColor: 'rgba(22,163,74,0.35)', background: isDark ? 'rgba(22,163,74,0.06)' : 'rgba(22,163,74,0.04)' }}>
                  <p className="flex items-center gap-1.5 text-[10px] uppercase tracking-wider mb-2" style={{ color: '#16A34A' }}>
                    <CheckCircle2 className="h-3 w-3" /> Signed Copy{approvalAtts.length > 0 ? ` (${approvalAtts.length})` : ''}
                  </p>
                  {/* approver table */}
                  <div className="overflow-hidden rounded-md border mb-2.5" style={{ borderColor: isDark ? 'rgba(255,255,255,0.08)' : '#E2E8F0' }}>
                    <table className="w-full text-left">
                      <thead>
                        <tr className="text-[9.5px] uppercase tracking-wider text-muted-foreground" style={{ background: isDark ? 'rgba(255,255,255,0.04)' : '#F1F5F9' }}>
                          <th className="font-medium px-2.5 py-1.5">Approved By</th>
                          <th className="font-medium px-2.5 py-1.5">Role</th>
                          <th className="font-medium px-2.5 py-1.5 whitespace-nowrap">Signed On</th>
                        </tr>
                      </thead>
                      <tbody>
                        <tr className="border-t" style={{ borderColor: isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0' }}>
                          <td className="px-2.5 py-1.5 text-[12px] font-medium text-foreground">{task.approverName || '-'}</td>
                          <td className="px-2.5 py-1.5 text-[12px] text-muted-foreground">{task.approverRole || '-'}</td>
                          <td className="px-2.5 py-1.5 text-[12px] text-muted-foreground tabular-nums whitespace-nowrap">{approvedOn || '-'}</td>
                        </tr>
                      </tbody>
                    </table>
                  </div>
                  {task.approvalRemarks && (
                    <p className="text-[11.5px] text-muted-foreground mb-2"><span className="text-foreground font-medium">Remarks:</span> {task.approvalRemarks}</p>
                  )}
                  {approvalAtts.length > 0 && <div className="space-y-1.5">{approvalAtts.map(renderAttachment)}</div>}
                </div>
              )}
            </>
          )}
        </div>

        {/* Actions: act without leaving the view */}
        <div className="flex items-center justify-between gap-2 px-5 py-3 border-t" style={{ borderColor: isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0' }}>
          <div className="flex items-center gap-2">
            {task && open && canReassign && (
              <Button variant="outline" size="sm" className="gap-1.5" onClick={() => onReassign(task)}>
                <UserCog className="h-3.5 w-3.5" /> Reassign
              </Button>
            )}
            {task && open && canCancel && (
              <Button variant="outline" size="sm" className="gap-1.5 text-rose-600 border-rose-300/50 hover:bg-rose-50 dark:hover:bg-rose-950/30" onClick={() => onCancel(task)}>
                <X className="h-3.5 w-3.5" /> Cancel task
              </Button>
            )}
          </div>
          <div className="flex items-center gap-2">
            {task && open && isMine && (
              <Button size="sm" className="gap-1.5" style={{ background: 'linear-gradient(135deg, #B8962E 0%, #D4AF5A 100%)', color: '#0C1524' }} onClick={() => onComplete(task)}>
                <Check className="h-3.5 w-3.5" /> {isRejected ? 'Resubmit' : 'Mark Complete'}
              </Button>
            )}
            {task && canApprove && (
              <>
                <Button size="sm" disabled={approving} className="gap-1.5" style={{ background: 'var(--color-success, #16A34A)', color: 'white' }} onClick={() => onDecide(task, true)}>
                  <ThumbsUp className="h-3.5 w-3.5" /> Approve
                </Button>
                <Button size="sm" variant="outline" disabled={approving} className="gap-1.5 text-rose-600 border-rose-300/50 hover:bg-rose-50 dark:hover:bg-rose-950/30"
                  onClick={() => onDecide(task, false)}>
                  <ThumbsDown className="h-3.5 w-3.5" /> Reject
                </Button>
              </>
            )}
            <Button variant="outline" size="sm" onClick={onClose}>Close</Button>
          </div>
        </div>
      </div>
    </div>
  )
}
