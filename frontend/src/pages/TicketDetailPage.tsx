import { useDarkMode } from '@/hooks/useDarkMode'
import { useBodyScrollLock } from '@/hooks/useBodyScrollLock'
import { useState, useEffect, useCallback } from 'react'
import { useParams, useNavigate } from 'react-router'
import {
  Clock, User, FileText, Loader2,
  History, CheckCircle2, XCircle, X, Paperclip, Send, RefreshCw, ArrowRightLeft,
  PauseCircle, PlayCircle, Download, Info, Plus, Trash2, AlertTriangle, Mail, Pencil, Archive,
} from 'lucide-react'
import { Button } from '@/components/ui/button'
import { Card } from '@/components/ui/card'
import { Avatar } from '@/components/ui/avatar'
import { Badge } from '@/components/ui/badge'
import { Textarea } from '@/components/ui/textarea'
import { Select } from '@/components/ui/select'
import { cn, formatTicketId, countWords, MIN_REASON_WORDS } from '@/lib/utils'
import { useToast } from '@/components/ui/toast'
import { useAuth } from '@/context/AuthContext'
import { apiUrl, downloadAuthenticated } from '@/services/api'
import { ticketService } from '@/services/ticketService'
import { TicketTasksSection } from '@/components/TicketTasksSection'
import { SearchableSelect } from '@/components/ui/searchable-select'
import { lookupService, type FinanceSection, type FinanceTaxName, type FinanceTaxItem } from '@/services/lookupService'
import { ConversationReplyModal } from '@/components/ConversationReplyModal'
import { DetailHeader } from '@/components/DetailHeader'
const sanitize = (html: string) => {
  const doc = new DOMParser().parseFromString(html, 'text/html')
  doc.querySelectorAll('script,iframe,object,embed').forEach(el => el.remove())
  doc.querySelectorAll('*').forEach(el => { for (const a of [...el.attributes]) { if (a.name.startsWith('on')) el.removeAttribute(a.name) } })
  return doc.body.innerHTML
}

/* ============================== Types ============================== */

interface TicketDetail {
  workOrderId: number; title: string; description: string; resolution: string | null
  statusName: string; statusId: number; priorityName: string; categoryName: string; categoryId: number
  sectionName: string | null; sectionCode: string | null; sectionId: number | null; subCategoryName: string | null; itemName: string | null
  financeTaxonomyId: number | null
  businessUnitName: string | null; buCode: string | null; businessUnitId: number | null
  technicianName: string | null; technicianEmail: string | null
  requesterName: string; requesterEmail: string; requesterPhone: string | null
  requesterDepartment: string | null; requesterLocation: string | null
  slaName: string | null; siteName: string | null
  createdDate: string; dueDate: string | null; resolvedDate: string | null; closedDate: string | null
  isOverdue: boolean
  onHoldReason: string | null; cancelledReason: string | null
  allowTaskCreation?: boolean
}

interface HistoryEntry {
  id: number; fieldName: string; oldValue: string | null; newValue: string | null
  changedByUserId: string; changedByUserName: string; changedDateTime: string
  action?: string | null; changedByRole?: string | null; changedByEmail?: string | null
}

interface OnHoldEntry {
  id: number; holdStartTime: string; holdEndTime: string | null
  holdDurationMinutes: number | null; reason: string
  heldByUserName: string; resumedByUserName: string | null
}

interface Attachment {
  attachmentName: string; attachmentPath: string; attachmentSize?: string
}

interface ConversationListItem {
  conversationId: number; convTitle: string; senderName: string
  senderEmail: string; receivedEmailId: string; isIncoming: boolean; createdOn: string
}

interface ConversationDetail {
  conversationId: number; convTitle: string; convBody: string
  senderName: string; senderEmail: string; receivedEmailId: string
  convTo?: string | null; convCc?: string | null
  isIncoming: boolean; createdOn: string
}

interface ApprovalItem {
  approvalId: number; approverName: string; approverEmail: string
  sequence: number; status: string; approverComments: string | null
  actionDate: string | null; isCurrentApprover: boolean
}

interface ApprovalSummary {
  totalApprovers: number; approvedCount: number; pendingCount: number
  rejectedCount: number; overallStatus: string; approvals: ApprovalItem[]
}

interface LookupItem { id: number; name: string }
interface StatusReason { id: number; reasonText: string }

/* ============================== Constants ============================== */

const STATUS_VARIANT: Record<string, 'info' | 'warning' | 'success' | 'danger' | 'muted'> = {
  'New': 'info', 'Assigned': 'info', 'In Progress': 'info', 'On Hold': 'warning',
  'Completed': 'success', 'Resolved': 'success', 'Closed': 'muted', 'Cancelled': 'danger', 'Unassigned': 'warning',
}

const PRIORITY_VARIANT: Record<string, 'danger' | 'warning' | 'success' | 'muted'> = {
  'Critical': 'danger', 'High': 'danger', '1. High': 'danger',
  'Medium': 'warning', '2. Medium': 'warning',
  'Normal': 'success', '3. Normal': 'success',
  'Low': 'muted', '4. Low': 'muted',
}

const FILE_TYPES: Record<string, { label: string; color: string; bg: string }> = {
  pdf: { label: 'PDF', color: 'text-red-600', bg: 'bg-red-50 dark:bg-red-950/30' },
  doc: { label: 'DOC', color: 'text-blue-600', bg: 'bg-blue-50 dark:bg-blue-950/30' },
  docx: { label: 'DOC', color: 'text-blue-600', bg: 'bg-blue-50 dark:bg-blue-950/30' },
  xls: { label: 'XLS', color: 'text-green-600', bg: 'bg-green-50 dark:bg-green-950/30' },
  xlsx: { label: 'XLS', color: 'text-green-600', bg: 'bg-green-50 dark:bg-green-950/30' },
  ppt: { label: 'PPT', color: 'text-orange-600', bg: 'bg-orange-50 dark:bg-orange-950/30' },
  pptx: { label: 'PPT', color: 'text-orange-600', bg: 'bg-orange-50 dark:bg-orange-950/30' },
  png: { label: 'IMG', color: 'text-purple-600', bg: 'bg-purple-50 dark:bg-purple-950/30' },
  jpg: { label: 'IMG', color: 'text-purple-600', bg: 'bg-purple-50 dark:bg-purple-950/30' },
  jpeg: { label: 'IMG', color: 'text-purple-600', bg: 'bg-purple-50 dark:bg-purple-950/30' },
  gif: { label: 'IMG', color: 'text-purple-600', bg: 'bg-purple-50 dark:bg-purple-950/30' },
  zip: { label: 'ZIP', color: 'text-amber-600', bg: 'bg-amber-50 dark:bg-amber-950/30' },
  rar: { label: 'ZIP', color: 'text-amber-600', bg: 'bg-amber-50 dark:bg-amber-950/30' },
  txt: { label: 'TXT', color: 'text-slate-500', bg: 'bg-slate-50 dark:bg-slate-900/30' },
  msg: { label: 'MSG', color: 'text-cyan-600', bg: 'bg-cyan-50 dark:bg-cyan-950/30' },
  eml: { label: 'EML', color: 'text-cyan-600', bg: 'bg-cyan-50 dark:bg-cyan-950/30' },
}

function getFileType(name: string) {
  const ext = name.split('.').pop()?.toLowerCase() || ''
  return FILE_TYPES[ext] || { label: 'FILE', color: 'text-slate-500', bg: 'bg-slate-50 dark:bg-slate-900/30' }
}

import { formatDateTime, durationMinutes } from '@/lib/datetime'

// Always render in UAE timezone (Asia/Dubai · GST). Backend stores UTC; the
// helper force-parses missing 'Z' suffixes so values don't drift on servers
// in different zones. Returns "29 Apr 2026, 10:07 am".
function formatDate(d: string | null | undefined) {
  if (!d) return '-'
  return formatDateTime(d) || '-'
}

function stripHtml(html: string): string {
  const el = document.createElement('div')
  el.innerHTML = sanitize(html)
  return el.textContent || el.innerText || ''
}

// True only when the (HTML) value has real visible text — guards body cards so a
// whitespace/empty-tag legacy value doesn't render as an empty bordered box.
const hasContent = (html: string | null | undefined): boolean => !!html && stripHtml(html).trim().length > 0

const FINAL_STATUSES = ['resolved', 'closed', 'completed', 'cancelled']

/* ============================== Modal Shell ============================== */

function Modal({ open, onClose, width = 'max-w-lg', children }: {
  open: boolean; onClose: () => void; width?: string; children: React.ReactNode
}) {
  useBodyScrollLock(open)
  if (!open) return null
  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/50" onClick={onClose}>
      <div className={cn('bg-card border border-border rounded-xl shadow-xl w-full mx-4 max-h-[90vh] flex flex-col', width)} onClick={e => e.stopPropagation()}>
        {children}
      </div>
    </div>
  )
}

function ModalHeader({ title, subtitle, onClose, variant = 'default' }: {
  title: string; subtitle?: string; onClose: () => void; variant?: 'default' | 'success' | 'danger'
}) {
  const bgClass = variant === 'success'
    ? 'bg-emerald-600 dark:bg-emerald-700'
    : variant === 'danger'
      ? 'bg-red-600 dark:bg-red-700'
      : 'bg-slate-800 dark:bg-slate-900'
  return (
    <div className={cn('px-6 py-4 rounded-t-xl shrink-0', bgClass)}>
      <div className="flex items-center justify-between">
        <h3 className="text-[16px] font-semibold text-white">{title}</h3>
        <button onClick={onClose} className="text-white/60 hover:text-white cursor-pointer"><X className="h-4 w-4" /></button>
      </div>
      {subtitle && <p className="text-[13px] text-white/70 mt-1">{subtitle}</p>}
    </div>
  )
}

/* ============================== Component ============================== */

export function TicketDetailPage() {
  const { id } = useParams()
  const navigate = useNavigate()
  const toast = useToast()
  const { user, hasPermission, lookups } = useAuth()
  const isDark = useDarkMode()
  const isAdmin = user?.role === 'Admin'
  const canAssign = isAdmin || hasPermission('tickets.reassign')
  // A User cannot send/compose or reply to emails in-app (they reply from their own
  // inbox; the poller maps it back via the [FIN-id] subject). Other roles can.
  const canSendEmail = isAdmin || hasPermission('conversations.send_email')
  // True when the current user is this ticket's requester but NOT its technician
  // (nor admin / reassigner): a view-only experience. They can't add tasks or put
  // tasks on hold, and when they email, the assigned technician is locked in Cc
  // (instead of the requester being locked in To). If they're also the technician,
  // they keep full access. `ticket` is referenced via closure (read at call time).
  const requesterViewOnly = () => {
    const me = (user?.email || '').toLowerCase()
    if (!me || !ticket) return false
    return me === (ticket.requesterEmail || '').toLowerCase()
      && me !== (ticket.technicianEmail || '').toLowerCase()
      && !isAdmin && !canAssign
  }

  const authHeaders: Record<string, string> = { Authorization: `Bearer ${localStorage.getItem('token')}` }
  const jsonHeaders = { ...authHeaders, 'Content-Type': 'application/json' }

  // Core data
  const [ticket, setTicket] = useState<TicketDetail | null>(null)
  const [loading, setLoading] = useState(true)
  const [descLoading, setDescLoading] = useState(false)
  const [loadFailed, setLoadFailed] = useState(false)
  const [statuses, setStatuses] = useState<LookupItem[]>([])
  // DB-driven status transition matrix: the statuses THIS ticket may move to from its
  // current status, already filtered server-side by the actor's admin rights. Drives the
  // Change Status dropdown (replaces the old hard-coded string-matching). Empty for a
  // locked ticket when the viewer isn't an admin.
  const [allowedStatuses, setAllowedStatuses] = useState<{ statusId: number; statusName: string; requiresAdmin: boolean }[]>([])
  const [conversations, setConversations] = useState<ConversationListItem[]>([])
  const [attachments, setAttachments] = useState<Attachment[]>([])
  const [approvalSummary, setApprovalSummary] = useState<ApprovalSummary | null>(null)
  const [history, setHistory] = useState<HistoryEntry[]>([])
  const [onHoldHistory, setOnHoldHistory] = useState<OnHoldEntry[]>([])
  // Count of tasks awaiting approval, bubbled up from TicketTasksSection so the
  // header can show a "Task awaiting approval" badge while keeping real status.
  const [awaitingApprovalCount, setAwaitingApprovalCount] = useState(0)
  // Tasks that block resolving the ticket (not Completed/Cancelled).
  const [openTaskCount, setOpenTaskCount] = useState(0)

  // Reassign-ticket modal (technician + required reason).
  const [showAssignModal, setShowAssignModal] = useState(false)
  const [technicians, setTechnicians] = useState<{ technicianId: number; technicianName: string; email: string }[]>([])
  const [assignTechId, setAssignTechId] = useState('')
  const [assignReason, setAssignReason] = useState('')
  const [assignSubmitting, setAssignSubmitting] = useState(false)

  // Modal visibility
  const [showStatusModal, setShowStatusModal] = useState(false)
  const [showCategoryModal, setShowCategoryModal] = useState(false)
  const [showResolutionModal, setShowResolutionModal] = useState(false)
  const [showApprovalModal, setShowApprovalModal] = useState(false)
  const [showApprovalActionModal, setShowApprovalActionModal] = useState(false)
  const [showHistoryModal, setShowHistoryModal] = useState(false)
  const [showOnHoldModal, setShowOnHoldModal] = useState(false)
  const [showConvModal, setShowConvModal] = useState(false)
  const [showReplyModal, setShowReplyModal] = useState(false)

  // Status change form
  const [selectedStatusId, setSelectedStatusId] = useState('')
  const [statusReasons, setStatusReasons] = useState<StatusReason[]>([])
  const [statusReasonsLoading, setStatusReasonsLoading] = useState(false)
  const [selectedReasonId, setSelectedReasonId] = useState('')
  const [additionalInfo, setAdditionalInfo] = useState('')
  const [statusResolution, setStatusResolution] = useState('')
  const [statusSubmitting, setStatusSubmitting] = useState(false)

  // Category change form
  // Change Category — full taxonomy cascade (Department/Section → Main Cat → Sub Cat → Item),
  // scoped to the ticket's Business Unit. Selecting an Item gives the FinanceTaxonomyId + SLA.
  const [finSections, setFinSections] = useState<FinanceSection[]>([])
  const [catCascade, setCatCascade] = useState({ sectionId: '', mainCat: '', subCat: '', taxonomyId: '' })
  const [catMainCats, setCatMainCats] = useState<FinanceTaxName[]>([])
  const [catSubCats, setCatSubCats] = useState<FinanceTaxName[]>([])
  const [catItems, setCatItems] = useState<FinanceTaxItem[]>([])
  const [catLoading, setCatLoading] = useState({ main: false, sub: false, item: false })
  const [catDuePreview, setCatDuePreview] = useState<string | undefined>(undefined)
  const [categorySubmitting, setCategorySubmitting] = useState(false)

  // Resolution form
  const [resolutionText, setResolutionText] = useState('')
  const [resolutionSubmitting, setResolutionSubmitting] = useState(false)
  const [resolutionFiles, setResolutionFiles] = useState<File[]>([])
  const [releasingHold, setReleasingHold] = useState(false)

  // Approval send form
  const [allUsers, setAllUsers] = useState<{ id: number; name: string; email: string }[]>([])
  const [usersLoading, setUsersLoading] = useState(false)
  const [approvalRecipients, setApprovalRecipients] = useState<{ uid: string; email: string; sequence: number }[]>([])
  const [approvalReason, setApprovalReason] = useState('')
  const [approvalEmailBody, setApprovalEmailBody] = useState('')
  // Stored paths of ticket attachments to include with the approval email.
  const [approvalAttachmentPaths, setApprovalAttachmentPaths] = useState<string[]>([])
  const [approvalSubmitting, setApprovalSubmitting] = useState(false)

  // Approval action (approve/reject)
  const [approvalActionType, setApprovalActionType] = useState<'Approved' | 'Rejected'>('Approved')
  const [approvalActionId, setApprovalActionId] = useState<number>(0)
  const [approvalActionComments, setApprovalActionComments] = useState('')
  const [approvalActionSubmitting, setApprovalActionSubmitting] = useState(false)

  // Conversation detail
  const [selectedConv, setSelectedConv] = useState<ConversationDetail | null>(null)
  const [convLoading, setConvLoading] = useState(false)
  const [convAttachments, setConvAttachments] = useState<Attachment[]>([])
  const [convAttLoading, setConvAttLoading] = useState(false)
  const [convCache, setConvCache] = useState<Record<number, ConversationDetail>>({})

  // Reply form
  const [replyTo, setReplyTo] = useState('')
  const [replySubject, setReplySubject] = useState('')
  // 'send' = composing a fresh email from the Description header; 'reply' = replying to a conversation.
  const [composeMode, setComposeMode] = useState<'reply' | 'send'>('reply')

  // Pagination for history modals
  const [histPage, setHistPage] = useState(1)
  const [holdPage, setHoldPage] = useState(1)
  const PAGE_SIZE = 10

  /* ============================== Data Loading ============================== */

  const normalizeTicket = (d: any) => {
    d.technicianName = d.technician?.name || d.technicianName || null
    d.technicianEmail = d.technician?.email || d.technicianEmail || null
    d.requesterName = d.requester?.name || d.requesterName || null
    d.requesterEmail = d.requester?.email || d.requesterEmail || null
    d.requesterDepartment = d.requester?.department || d.requesterDepartment || null
    d.requesterPhone = d.requester?.phone || d.requesterPhone || null
    d.requesterLocation = d.requester?.location || d.requesterLocation || null
    d.categoryId = d.categoryId || d.category?.id || 0
    if (d.statusName === 'Assigned' && !d.technicianName) d.statusName = 'Unassigned'
    return d
  }

  // Header-only refresh: updates meta (status / SLA / assignee / dates) WITHOUT re-fetching the
  // multi-MB description. Preserves the already-loaded body, so status/task/assign actions don't
  // re-pull the description. Use this for ALL post-action refreshes.
  const loadHeader = useCallback(() => {
    fetch(apiUrl(`/workorders/${id}/header`), { headers: authHeaders }).then(r => r.json())
      .then(res => { if (res.data) setTicket((prev: any) => ({ ...normalizeTicket(res.data), description: prev?.description, resolution: prev?.resolution })) })
      .catch(() => {}).finally(() => setLoading(false))
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [id])

  // Full initial load: header first (fast paint), then stream the heavy description ONCE.
  // Resilient to transient connection drops (Pinggy tunnel): a network/5xx error auto-retries
  // up to 3x before giving up, so a blink doesn't render a permanent "Ticket not found".
  const loadTicket = useCallback((attempt = 0) => {
    setLoadFailed(false)
    fetch(apiUrl(`/workorders/${id}/header`), { headers: authHeaders })
      .then(async r => {
        if (r.status === 404) { setTicket(null); setLoading(false); return }   // genuine not found
        if (!r.ok) throw new Error(String(r.status))                            // transient/server -> retry
        const res = await r.json()
        // Merge-safe: if the /description fetch already landed (race — small/empty
        // descriptions return before this header), keep its description+resolution
        // instead of clobbering them to the header's NULLs.
        if (res?.data) setTicket((prev: any) => ({ ...normalizeTicket(res.data), description: prev?.description ?? null, resolution: prev?.resolution ?? null }))
        setLoading(false)
      })
      .catch(() => {
        if (attempt < 3) { window.setTimeout(() => loadTicket(attempt + 1), 1200); return }
        setLoadFailed(true); setLoading(false)
      })
    if (attempt === 0) {
      setDescLoading(true)
      fetch(apiUrl(`/workorders/${id}/description`), { headers: authHeaders }).then(r => r.json())
        .then(res => { if (res.data) setTicket((prev: any) => prev ? { ...prev, description: res.data.description, resolution: res.data.resolution } : { description: res.data.description, resolution: res.data.resolution }) })
        .catch(() => {}).finally(() => setDescLoading(false))
    }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [id])

  const loadConversations = useCallback(() => {
    fetch(apiUrl(`/workorders/${id}/conversations`), { headers: authHeaders }).then(r => r.json())
      .then(res => { if (res.data) setConversations(res.data) }).catch(() => {})
  }, [id])

  const loadAttachments = useCallback(() => {
    fetch(apiUrl(`/workorders/${id}/attachments`), { headers: authHeaders }).then(r => r.json())
      .then(res => { if (res.data) setAttachments(res.data) }).catch(() => {})
  }, [id])

  // Add attachments to this ticket after creation (up to 300 MB each).
  const [uploadingAtt, setUploadingAtt] = useState(false)
  const addTicketAttachments = async (files: FileList | null) => {
    if (!files || files.length === 0) return
    setUploadingAtt(true)
    try {
      await ticketService.uploadAttachments(Number(id), files)  // centralized upload (same as Create)
      toast.success(`${files.length} file(s) attached`); loadAttachments()
    } catch (e: any) { toast.error(e?.message || 'Upload failed (check the file type/size)') } finally { setUploadingAtt(false) }
  }

  const loadApprovals = useCallback(() => {
    fetch(apiUrl(`/approvals/workorder/${id}`), { headers: authHeaders }).then(r => r.json())
      .then(res => { if (res.data) setApprovalSummary(res.data) }).catch(() => {})
  }, [id])

  // Status options for the Change Status modal come from the session-cached master
  // lookups (/lookup/all) — no dedicated /lookup/statuses/active call on this page.
  useEffect(() => {
    if (lookups?.statuses) setStatuses(lookups.statuses.filter((s: any) => s.isActive !== false) as any)
  }, [lookups])

  // The allowed targets depend on the ticket's CURRENT status, so reload whenever the
  // ticket reloads (e.g. after a status change). 403 (no change_status permission) just
  // yields an empty list — the button is permission-gated anyway.
  const loadAllowedStatuses = useCallback(() => {
    fetch(apiUrl(`/workorders/${id}/allowed-statuses`), { headers: authHeaders }).then(r => r.json())
      .then(res => setAllowedStatuses(Array.isArray(res?.data) ? res.data : [])).catch(() => setAllowedStatuses([]))
  }, [id])

  useEffect(() => {
    setLoading(true)
    loadTicket()
    loadConversations()
    loadAttachments()
    loadApprovals()
    loadAllowedStatuses()
    fetch(apiUrl(`/workorders/${id}/history`), { headers: authHeaders }).then(r => r.json())
      .then(res => { if (res.data) setHistory(res.data) }).catch(() => {})
    // On-hold history loads on demand when the On-Hold history modal opens (it refetches there).
  }, [id])

  const reloadAll = () => { loadHeader(); loadConversations(); loadAttachments(); loadApprovals(); loadAllowedStatuses() }

  const loadHistory = () => {
    fetch(apiUrl(`/workorders/${id}/history`), { headers: authHeaders }).then(r => r.json())
      .then(res => { if (res.data) setHistory(res.data) }).catch(() => {})
  }

  const openAssignModal = () => {
    setAssignTechId('')
    setAssignReason('')
    setShowAssignModal(true)
    if (technicians.length === 0) {
      fetch(apiUrl('/lookup/technicians'), { headers: authHeaders }).then(r => r.json())
        .then(res => { if (res.data) setTechnicians(res.data) }).catch(() => {})
    }
  }

  const submitAssign = async () => {
    if (!assignTechId || !assignReason.trim()) return
    setAssignSubmitting(true)
    try {
      const res = await fetch(apiUrl(`/workorders/${id}/assign`), {
        method: 'POST', headers: jsonHeaders,
        body: JSON.stringify({ technicianId: Number(assignTechId), reason: assignReason.trim() }),
      })
      const data = await res.json()
      if (res.ok && data.success !== false) {
        toast.success('Ticket reassigned')
        setShowAssignModal(false)
        loadHeader(); loadHistory()
      } else {
        toast.error(data.message || 'Failed to reassign ticket')
      }
    } catch (e: any) { toast.error(e.message || 'Failed to reassign ticket') }
    finally { setAssignSubmitting(false) }
  }

  /* ============================== Helpers ============================== */

  const isInFinalState = () => {
    if (!ticket) return true
    return FINAL_STATUSES.includes(ticket.statusName.toLowerCase())
  }

  const selectedStatusName = () => {
    const s = statuses.find(s => s.id === Number(selectedStatusId))
    return s?.name?.toLowerCase() || ''
  }

  const needsReason = () => {
    const n = selectedStatusName()
    return n.includes('hold') || n.includes('cancel')
  }

  const needsResolution = () => {
    const n = selectedStatusName()
    return n.includes('resolved') || n.includes('completed') || n.includes('closed')
  }

  /* ============================== Status Change ============================== */

  const loadStatusReasons = async (statusId: number) => {
    setStatusReasonsLoading(true)
    setStatusReasons([])
    try {
      const res = await fetch(apiUrl(`/lookup/statusreasons/${statusId}`), { headers: authHeaders })
      const data = await res.json()
      if (data.data) setStatusReasons(data.data)
    } catch {} finally { setStatusReasonsLoading(false) }
  }

  const handleStatusIdChange = (val: string) => {
    setSelectedStatusId(val)
    setSelectedReasonId('')
    setAdditionalInfo('')
    setStatusResolution('')
    setStatusReasons([])
    const s = statuses.find(s => s.id === Number(val))
    const name = s?.name?.toLowerCase() || ''
    if (name.includes('hold') || name.includes('cancel')) {
      loadStatusReasons(Number(val))
    }
  }

  const handleStatusSubmit = async () => {
    if (!selectedStatusId) return
    setStatusSubmitting(true)
    try {
      const n = selectedStatusName()
      const isOnHold = n.includes('hold')
      const isCancelled = n.includes('cancel')
      const reasonText = selectedReasonId ? statusReasons.find(r => r.id === Number(selectedReasonId))?.reasonText : undefined
      const combined = [reasonText, additionalInfo].filter(Boolean).join(' - ')

      // Cancelling a ticket requires meaningful additional info (>= 5 words). Guard here
      // too (the button is also disabled) so it can never slip through.
      if (isCancelled && countWords(additionalInfo) < MIN_REASON_WORDS) {
        toast.error(`Please add additional information of at least ${MIN_REASON_WORDS} words explaining the cancellation.`)
        setStatusSubmitting(false)
        return
      }

      const body: Record<string, unknown> = { statusId: Number(selectedStatusId) }
      if (needsResolution()) body.resolution = statusResolution
      if (isOnHold && combined) body.onHoldReason = combined
      // Send the dropdown reason + the free-text details separately so the backend can
      // validate the details word-count and store the combined reason.
      if (isCancelled) { body.cancelledReason = reasonText; body.cancelledDetails = additionalInfo }

      const res = await fetch(apiUrl(`/workorders/${id}/status`), {
        method: 'POST', headers: jsonHeaders, body: JSON.stringify(body),
      })
      const data = await res.json()
      if (res.ok && data.success !== false) {
        toast.success('Status updated successfully')
        setShowStatusModal(false)
        resetStatusForm()
        reloadAll()
      } else {
        toast.error(data.message || 'Failed to update status')
      }
    } catch (e: any) { toast.error(e.message || 'Failed to update status') }
    finally { setStatusSubmitting(false) }
  }

  const resetStatusForm = () => {
    setSelectedStatusId(''); setSelectedReasonId(''); setAdditionalInfo('')
    setStatusResolution(''); setStatusReasons([])
  }

  /* ============================== Category Change ============================== */

  const catBuId = ticket?.businessUnitId || 0

  const openCategoryModal = async () => {
    setCatCascade({ sectionId: '', mainCat: '', subCat: '', taxonomyId: '' })
    setCatMainCats([]); setCatSubCats([]); setCatItems([]); setCatDuePreview(undefined)
    setShowCategoryModal(true)
    if (finSections.length === 0) {
      try { const r = await lookupService.getFinanceSections(); setFinSections(r.data || []) }
      catch { toast.error('Failed to load departments') }
    }
  }

  // Cascade: each pick resets deeper levels + loads the next list (BU-scoped to the ticket).
  const pickCatSection = async (sid: string) => {
    setCatCascade({ sectionId: sid, mainCat: '', subCat: '', taxonomyId: '' })
    setCatMainCats([]); setCatSubCats([]); setCatItems([]); setCatDuePreview(undefined)
    if (!sid || !catBuId) return
    setCatLoading(l => ({ ...l, main: true }))
    try { const r = await lookupService.getFinanceMainCategories(catBuId, Number(sid)); setCatMainCats(r.data || []) }
    catch {} finally { setCatLoading(l => ({ ...l, main: false })) }
  }
  const pickCatMain = async (mc: string) => {
    setCatCascade(c => ({ ...c, mainCat: mc, subCat: '', taxonomyId: '' }))
    setCatSubCats([]); setCatItems([]); setCatDuePreview(undefined)
    if (!mc || !catBuId) return
    setCatLoading(l => ({ ...l, sub: true }))
    try { const r = await lookupService.getFinanceSubCategories(catBuId, Number(catCascade.sectionId), mc); setCatSubCats(r.data || []) }
    catch {} finally { setCatLoading(l => ({ ...l, sub: false })) }
  }
  const pickCatSub = async (sc: string) => {
    setCatCascade(c => ({ ...c, subCat: sc, taxonomyId: '' }))
    setCatItems([]); setCatDuePreview(undefined)
    if (!sc || !catBuId) return
    setCatLoading(l => ({ ...l, item: true }))
    try { const r = await lookupService.getFinanceItems(catBuId, Number(catCascade.sectionId), catCascade.mainCat, sc); setCatItems(r.data || []) }
    catch {} finally { setCatLoading(l => ({ ...l, item: false })) }
  }
  const pickCatItem = async (tid: string) => {
    setCatCascade(c => ({ ...c, taxonomyId: tid }))
    setCatDuePreview(undefined)
    const leaf = catItems.find(i => String(i.taxonomyId) === tid)
    if (leaf?.slaDays && leaf.slaDays > 0) {
      try { const r = await lookupService.getFinanceDueDatePreview(leaf.slaDays); setCatDuePreview(r.data?.dueDate) } catch {}
    }
  }

  const handleCategorySubmit = async () => {
    if (!catCascade.taxonomyId || !ticket) return
    if (Number(catCascade.taxonomyId) === ticket.financeTaxonomyId) { setShowCategoryModal(false); return }
    setCategorySubmitting(true)
    try {
      // Dedicated, permission-gated endpoint (tickets.change_category) — not the broad
      // tickets.edit path. Returns 403 for roles without the permission.
      const res = await fetch(apiUrl(`/workorders/${id}/category`), {
        method: 'POST', headers: jsonHeaders,
        body: JSON.stringify({ financeTaxonomyId: Number(catCascade.taxonomyId) }),
      })
      if (!res.ok) {
        const err = await res.json().catch(() => null)
        toast.error(err?.message || 'Failed to update category')
        return
      }
      toast.success('Category updated, SLA recalculated')
      setShowCategoryModal(false)
      reloadAll()
    } catch { toast.error('Failed to update category') }
    finally { setCategorySubmitting(false) }
  }

  /* ============================== Resolution ============================== */

  const openResolutionModal = () => {
    setResolutionText(ticket?.resolution ? stripHtml(ticket.resolution) : '')
    setShowResolutionModal(true)
  }

  const handleResolutionSubmit = async () => {
    if (!resolutionText.trim()) return
    // Resolving a ticket marks it Completed/Resolved; only allowed once every task is done.
    if (openTaskCount > 0) { toast.error('Complete or cancel all tasks before resolving the ticket.'); return }
    // Save via the dedicated resolve endpoint, gated on tickets.add_resolution and
    // DECOUPLED from tickets.change_status — so an assignee (who has add_resolution but
    // not change_status) can resolve their own work. The backend marks it Completed.
    setResolutionSubmitting(true)
    try {
      // 1) Attach files FIRST (ticket is still open here) via the SAME centralized upload
      //    that Create Ticket uses. If a file is rejected we surface the real reason and do
      //    NOT resolve — so the attachment is never silently lost behind a "saved" toast.
      if (resolutionFiles.length > 0) {
        try {
          await ticketService.uploadAttachments(Number(id), resolutionFiles)
        } catch (e: any) {
          toast.error(e?.message || 'Could not attach the file (check the file type/size). The ticket was not resolved.')
          setResolutionSubmitting(false)
          return
        }
      }
      // 2) Save the resolution (marks the ticket Completed).
      const res = await fetch(apiUrl(`/workorders/${id}/resolve`), {
        method: 'POST', headers: jsonHeaders,
        body: JSON.stringify({ resolution: resolutionText }),
      })
      let data: any = {}
      try { data = await res.json() } catch { /* empty body (e.g. error with no payload) */ }
      if (res.ok && data.success !== false) {
        const attached = resolutionFiles.length
        setResolutionFiles([])
        toast.success(attached > 0 ? `Resolution saved · ${attached} file(s) attached · ticket marked Completed` : 'Resolution saved · ticket marked Completed')
        setShowResolutionModal(false)
        reloadAll()
      } else { toast.error(data.message || data.error || 'Failed to save resolution') }
    } catch (e: any) { toast.error(e.message || 'Failed to save resolution') }
    finally { setResolutionSubmitting(false) }
  }

  /* ============================== Release Hold ============================== */

  const handleReleaseHold = async () => {
    setReleasingHold(true)
    try {
      const res = await fetch(apiUrl(`/workorders/${id}/release-hold`), { method: 'POST', headers: jsonHeaders })
      let data: any = {}
      try { data = await res.json() } catch { /* empty body */ }
      if (res.ok && data.success !== false) {
        toast.success('Hold released · ticket resumed')
        reloadAll()
      } else { toast.error(data.message || data.error || 'Failed to release hold') }
    } catch (e: any) { toast.error(e.message || 'Failed to release hold') }
    finally { setReleasingHold(false) }
  }

  /* ============================== Approval Send ============================== */

  const openApprovalModal = async () => {
    setApprovalRecipients([{ uid: Date.now().toString(), email: '', sequence: 1 }])
    setApprovalReason('')
    setApprovalEmailBody('')
    // Pre-select all ticket attachments so the approver gets the supporting docs.
    setApprovalAttachmentPaths(attachments.map(a => a.attachmentPath))
    setShowApprovalModal(true)
    if (allUsers.length === 0) {
      setUsersLoading(true)
      try {
        // Use the assignable-users lookup (open to any authenticated user) — NOT
        // /users, which needs the users.view permission an Assignee doesn't have,
        // so the recipient dropdown came back empty for non-admins.
        const res = await fetch(apiUrl('/tasks/assignable-users'), { headers: authHeaders })
        const data = await res.json()
        const items: { userId: number; fullName: string; email?: string }[] = data.data || []
        setAllUsers(items.filter(u => u.email).map(u => ({ id: u.userId, name: u.fullName, email: u.email! })))
      } catch {} finally { setUsersLoading(false) }
    }
  }

  const addRecipient = () => {
    const maxSeq = approvalRecipients.length > 0 ? Math.max(...approvalRecipients.map(r => r.sequence)) : 0
    setApprovalRecipients([...approvalRecipients, { uid: Date.now().toString(), email: '', sequence: maxSeq + 1 }])
  }

  const removeRecipient = (uid: string) => {
    if (approvalRecipients.length <= 1) { toast.info('At least one recipient is required'); return }
    setApprovalRecipients(approvalRecipients.filter(r => r.uid !== uid))
  }

  const updateRecipient = (uid: string, field: 'email' | 'sequence', value: string | number) => {
    setApprovalRecipients(approvalRecipients.map(r => r.uid === uid ? { ...r, [field]: value } : r))
  }

  const handleApprovalSubmit = async () => {
    const valid = approvalRecipients.filter(r => r.email)
    if (valid.length === 0) { toast.info('Please add at least one recipient'); return }
    if (!approvalReason.trim()) { toast.info('Please enter a reason for approval'); return }

    setApprovalSubmitting(true)
    try {
      // Stage = the recipient's position (auto). approverId MUST be the real user id
      // so the approval shows up in that user's My Approvals.
      const approvers = valid.map((item, idx) => {
        const u = allUsers.find(u => u.email === item.email)
        return { approverId: u?.id ?? 0, approverEmail: item.email, approverName: u?.name || '', sequence: idx + 1 }
      })

      const res = await fetch(apiUrl('/approvals'), {
        method: 'POST', headers: jsonHeaders,
        body: JSON.stringify({
          workOrderId: Number(id), approvers,
          emailSubject: `Approval Request - Ticket #${id}`,
          emailBody: approvalEmailBody || undefined,
          attachmentPaths: approvalAttachmentPaths.length ? approvalAttachmentPaths : undefined,
        }),
      })
      const data = await res.json()
      if (res.ok && data.success !== false) {
        const onHoldId = statuses.find(s => s.name.toLowerCase().includes('hold'))?.id
        if (onHoldId) {
          await fetch(apiUrl(`/workorders/${id}/status`), {
            method: 'POST', headers: jsonHeaders,
            body: JSON.stringify({ statusId: onHoldId, onHoldReason: approvalReason }),
          })
        }
        toast.success('Approval request sent successfully')
        setShowApprovalModal(false)
        reloadAll()
      } else { toast.error(data.message || 'Failed to send approval request') }
    } catch (e: any) { toast.error(e.message || 'Failed to send for approval') }
    finally { setApprovalSubmitting(false) }
  }

  /* ============================== Approval Action ============================== */

  const openApprovalAction = (approvalId: number, type: 'Approved' | 'Rejected') => {
    setApprovalActionId(approvalId)
    setApprovalActionType(type)
    setApprovalActionComments('')
    setShowApprovalActionModal(true)
  }

  const handleApprovalAction = async () => {
    if (approvalActionType === 'Rejected' && !approvalActionComments.trim()) {
      toast.info('Comments are required when rejecting'); return
    }
    setApprovalActionSubmitting(true)
    try {
      const res = await fetch(apiUrl(`/approvals/${approvalActionId}/status`), {
        method: 'POST', headers: jsonHeaders,
        body: JSON.stringify({ status: approvalActionType, comments: approvalActionComments.trim() || undefined }),
      })
      const data = await res.json()
      if (res.ok && data.success !== false) {
        toast.success(`Approval ${approvalActionType.toLowerCase()} successfully`)
        setShowApprovalActionModal(false)
        loadApprovals()
        loadHeader()
      } else { toast.error(data.message || 'Failed to update approval status') }
    } catch (e: any) { toast.error(e.message || 'Failed to update approval') }
    finally { setApprovalActionSubmitting(false) }
  }

  /* ============================== Conversations ============================== */

  const openConversation = async (convId: number) => {
    if (convCache[convId]) {
      setSelectedConv(convCache[convId])
      setShowConvModal(true)
      loadConvAttachments(convId)
      return
    }
    setSelectedConv(null)
    setShowConvModal(true)
    setConvLoading(true)
    try {
      const res = await fetch(apiUrl(`/conversations/${convId}`), { headers: authHeaders })
      const data = await res.json()
      if (data.data) {
        setSelectedConv(data.data)
        setConvCache(prev => ({ ...prev, [convId]: data.data }))
        loadConvAttachments(convId)
      }
    } catch { toast.error('Failed to load conversation') }
    finally { setConvLoading(false) }
  }

  const loadConvAttachments = async (convId: number) => {
    setConvAttachments([])
    setConvAttLoading(true)
    try {
      // This conversation's OWN attachments (not the ticket's). The workorder
      // attachments endpoint ignores conversationId and returns ALL ticket files,
      // which leaked the creation attachment into every email — use the
      // conversation-scoped endpoint instead.
      const res = await fetch(apiUrl(`/conversations/${convId}/attachments?workOrderId=${id}`), { headers: authHeaders })
      const data = await res.json()
      if (data.data) setConvAttachments(data.data)
    } catch {} finally { setConvAttLoading(false) }
  }

  /* ============================== Reply ============================== */

  const openReplyModal = () => {
    if (!selectedConv) return
    const token = ticket ? `[FIN-${ticket.workOrderId}]` : ''
    let subj = selectedConv.convTitle?.startsWith('Re:') ? selectedConv.convTitle : `Re: ${selectedConv.convTitle || ''}`
    if (token && !subj.includes(token)) subj = `${subj} ${token}`.trim()
    setComposeMode('reply')
    setReplyTo(selectedConv.senderEmail || selectedConv.receivedEmailId || '')
    setReplySubject(subj)
    setShowConvModal(false)
    setShowReplyModal(true)
  }

  // Compose a fresh email from the Description card header. Prefills the
  // requester as recipient and "Re: <ticket title>" as subject; reuses the
  // same shared ConversationReplyModal + /conversations/reply backend path.
  const openSendEmailModal = () => {
    if (!ticket) return
    // Lock the ticket-id token into the subject so the requester's reply threads
    // back into this ticket's conversation (the poller matches [FIN-<id>]).
    const token = `[FIN-${ticket.workOrderId}]`
    const base = ticket.title?.startsWith('Re:') ? ticket.title : `Re: ${ticket.title || ''}`
    const subj = base.includes(token) ? base : `${base} ${token}`.trim()
    setComposeMode('send')
    // A view-only requester is the sender, so To is left for them to fill (the
    // technician is locked in Cc by the modal); otherwise seed the requester.
    setReplyTo(requesterViewOnly() ? '' : (ticket.requesterEmail || ''))
    setReplySubject(subj)
    setShowReplyModal(true)
  }

  /* ============================== History Modal Open ============================== */

  const openHistoryModal = async () => {
    setHistPage(1)
    setShowHistoryModal(true)
    try {
      const res = await fetch(apiUrl(`/workorders/${id}/history`), { headers: authHeaders })
      const data = await res.json()
      if (data.data) setHistory(data.data)
    } catch { toast.error('Failed to load ticket history') }
  }

  const openOnHoldModal = async () => {
    setHoldPage(1)
    setShowOnHoldModal(true)
    try {
      const res = await fetch(apiUrl(`/workorders/${id}/onhold-history`), { headers: authHeaders })
      const data = await res.json()
      if (data.data) setOnHoldHistory(data.data)
    } catch { toast.error('Failed to load on-hold history') }
  }

  /* ============================== Status filter for dropdown ============================== */

  const filteredStatuses = () => {
    // Options come straight from the DB-driven transition matrix
    // (/workorders/{id}/allowed-statuses), which already encodes everything the old
    // hard-coded rules did: locked tickets reopen-only & admin-only, no manual Closed,
    // no Unassigned, the On Hold restrictions, etc. — all editable from the DB now.
    // The ONLY gate left here is dynamic (not a static transition): you can't
    // Complete/Resolve a ticket while it still has open tasks.
    return allowedStatuses
      .filter(s => !(openTaskCount > 0 && /resolv|complet/i.test(s.statusName)))
      .map(s => ({ id: s.statusId, name: s.statusName }))
  }

  /* ============================== Render ============================== */

  if (loading) return (
    <div className="flex items-center justify-center py-24">
      <Loader2 className="h-6 w-6 animate-spin text-muted-foreground" />
    </div>
  )

  if (!ticket) return (
    <div className="text-center py-24">
      {loadFailed ? (
        <>
          <h2 className="text-lg font-semibold text-foreground">Couldn't load this ticket</h2>
          <p className="text-sm text-muted-foreground mt-1">The connection dropped. Please retry.</p>
          <div className="mt-4 flex items-center justify-center gap-2">
            <Button onClick={() => { setLoadFailed(false); setLoading(true); loadTicket() }}>Retry</Button>
            <Button variant="outline" onClick={() => navigate('/tickets')}>Back to Tickets</Button>
          </div>
        </>
      ) : (
        <>
          <h2 className="text-lg font-semibold text-foreground">Ticket not found</h2>
          <Button variant="outline" onClick={() => navigate('/tickets')} className="mt-4">Back to Tickets</Button>
        </>
      )}
    </div>
  )

  // A legacy resolution can be whitespace/empty HTML (truthy but no real text);
  // treat "has a resolution" as "has visible text" everywhere in the render.
  const resolutionHasText = hasContent(ticket.resolution)

  // Change Status + Change Category are gated on PERMISSIONS (tickets.change_status /
  // tickets.change_category), the same gates the backend enforces (RequirePermission).
  // Both are granted only to Admin / Manager / Supervisor — Assignee, User and BPO do
  // NOT hold them, so those roles never see either action. Re-grant to any role later
  // from Roles & Permissions (no code change).
  const canChangeStatus = isAdmin || hasPermission('tickets.change_status')
  const canChangeCategory = isAdmin || hasPermission('tickets.change_category')
  // Resolution + approval actions are permission-driven (NOT hard-coded to admin) so
  // an Assignee on their ticket can add the resolution / send for approval. Toggle
  // these per role from Roles & Permissions (tickets.add_resolution / tickets.send_approval).
  const canAddResolution = isAdmin || hasPermission('tickets.add_resolution')
  const canSendApproval = isAdmin || hasPermission('tickets.send_approval')
  // Release Hold: own permission (decoupled from Change Status) so an assignee can
  // resume their held ticket. Only meaningful while the ticket is actually On Hold.
  const canReleaseHold = isAdmin || hasPermission('tickets.release_hold')
  const isOnHold = ticket ? ticket.statusName.toLowerCase() === 'on hold' : false

  // Closed / Cancelled are LOCKED terminal states: the ticket is view-only (no send
  // email, add task, reassign, resolution, approval).
  const isLocked = ticket ? ['closed', 'cancelled'].includes(ticket.statusName.toLowerCase()) : false
  // Show Change Status ONLY when the DB matrix actually returns at least one target for
  // this user — a button that opens an empty dropdown is pointless. Closed is fully
  // terminal (no rows) so it never shows; a Cancelled ticket still shows it to an admin
  // (whose only option is reopen -> In Progress). No hardcoded status checks here.
  const canChangeStatusNow = canChangeStatus && allowedStatuses.length > 0

  return (
    <div className="w-full">
      {/* ==================== HERO HEADER ==================== */}
      <DetailHeader
        onBack={() => navigate('/tickets')}
        backLabel="Back to Tickets"
        eyebrow={`Ticket ${formatTicketId(ticket.workOrderId)}`}
        title={ticket.title}
        actions={((canChangeCategory && !isLocked) || canChangeStatusNow) ? (
          <>
            {canChangeCategory && !isLocked && (
              <Button variant="ghost" size="sm" onClick={openCategoryModal}
                className="text-white border border-white/20 bg-white/10 hover:bg-white/20 text-[12px] h-8">
                <ArrowRightLeft className="h-3.5 w-3.5 mr-1.5" /> Change Category
              </Button>
            )}
            {canChangeStatusNow && (
              <Button variant="ghost" size="sm" onClick={() => setShowStatusModal(true)}
                className="text-white border border-white/20 bg-white/10 hover:bg-white/20 text-[12px] h-8">
                <RefreshCw className="h-3.5 w-3.5 mr-1.5" /> Change Status
              </Button>
            )}
          </>
        ) : undefined}
      >
        <Badge variant={STATUS_VARIANT[ticket.statusName] || 'muted'} className="text-[12px] px-3 py-1">{ticket.statusName}</Badge>
        {/* A ticket created in THIS system always carries a FinanceTaxonomyId
            (Section + taxonomy are mandatory on create). Migrated/legacy tickets
            have none, so that — not the id — is the reliable "legacy" signal. */}
        {!ticket.financeTaxonomyId && (
          <span title="This ticket was migrated from the previous (legacy) ticketing system. Its full description loads from the archive.">
            <Badge variant="muted"
              className="text-[12px] px-3 py-1 border border-amber-400/40 bg-amber-500/15 text-amber-200">
              <Archive className="h-3.5 w-3.5 mr-1.5" /> Legacy · Migrated from old system
            </Badge>
          </span>
        )}
        {awaitingApprovalCount > 0 && (
          <Badge variant="warning" className="text-[12px] px-3 py-1">
            {awaitingApprovalCount > 1 ? `${awaitingApprovalCount} tasks awaiting approval` : 'Task awaiting approval'}
          </Badge>
        )}
        <Badge variant={PRIORITY_VARIANT[ticket.priorityName] || 'muted'} className="text-[12px] px-3 py-1">{ticket.priorityName} Priority</Badge>
        <span className="text-white/50 text-[12px] flex items-center gap-1.5">
          <Clock className="h-3 w-3" /> {formatDate(ticket.createdDate)}
        </span>
        {ticket.categoryName && <span className="text-white/50 text-[12px]">{ticket.categoryName}</span>}
        {ticket.technicianName && (
          <span className="text-white/50 text-[12px] flex items-center gap-1.5">
            <User className="h-3 w-3" /> {ticket.technicianName}
          </span>
        )}
        {ticket.isOverdue && <Badge variant="danger" className="text-[11px] px-2.5 py-0.5 font-bold">OVERDUE</Badge>}
      </DetailHeader>

      {/* ==================== INFO METRICS GRID ==================== */}
      <div className="grid grid-cols-2 lg:grid-cols-4 gap-4 mb-6">
        {[
          { icon: CheckCircle2, label: 'Status', value: <Badge variant={STATUS_VARIANT[ticket.statusName] || 'muted'}>{ticket.statusName}</Badge>, accent: 'text-blue-500' },
          { icon: AlertTriangle, label: 'Priority', value: <Badge variant={PRIORITY_VARIANT[ticket.priorityName] || 'muted'}>{ticket.priorityName}</Badge>, accent: 'text-orange-500' },
          { icon: User, label: 'Assigned To', value: <span className="text-[13px] font-medium">{ticket.technicianName || 'Unassigned'}</span>, accent: 'text-emerald-500' },
          { icon: Clock, label: 'Due Date', value: (
            <span className={cn('text-[13px] font-medium', ticket.isOverdue && 'text-destructive')}>
              {ticket.dueDate ? formatDate(ticket.dueDate) : 'Not set'}
              {ticket.isOverdue && <span className="text-[11px] block text-destructive">Overdue</span>}
            </span>
          ), accent: ticket.isOverdue ? 'text-red-500' : 'text-amber-500' },
        ].map(item => (
          <Card key={item.label} className={cn('p-4 relative', ticket.isOverdue && item.label === 'Due Date' && 'border-destructive/30 bg-destructive/5')}>
            {item.label === 'Assigned To' && canAssign && !isLocked && (
              <button onClick={openAssignModal} title="Reassign ticket"
                className="absolute top-2 right-2 flex h-6 w-6 items-center justify-center rounded-md text-muted-foreground/60 hover:bg-accent hover:text-foreground transition-colors cursor-pointer">
                <Pencil className="h-3.5 w-3.5" />
              </button>
            )}
            <div className="flex items-center gap-3">
              <div className={cn('h-10 w-10 rounded-lg flex items-center justify-center shrink-0', isDark ? 'bg-muted' : 'bg-muted/50')}>
                <item.icon className={cn('h-4.5 w-4.5', item.accent)} />
              </div>
              <div>
                <p className="text-[11px] text-muted-foreground">{item.label}</p>
                <div className="mt-0.5">{item.value}</div>
              </div>
            </div>
          </Card>
        ))}
      </div>

      {/* ==================== SECONDARY INFO STRIP ==================== */}
      <div className="flex gap-6 mb-6 px-5 py-3.5 rounded-lg bg-muted/50 border border-border/50 flex-wrap">
        {[
          { label: 'Section', value: ticket.sectionName ? (ticket.sectionCode ? `${ticket.sectionCode} | ${ticket.sectionName}` : ticket.sectionName) : 'N/A' },
          { label: 'Category', value: ticket.categoryName || 'N/A' },
          { label: 'Sub-Category', value: ticket.subCategoryName || 'N/A' },
          { label: 'Item', value: ticket.itemName || 'N/A' },
          { label: 'Business Unit', value: ticket.businessUnitName ? (ticket.buCode ? `${ticket.buCode} | ${ticket.businessUnitName}` : ticket.businessUnitName) : 'N/A' },
          { label: 'SLA', value: ticket.slaName || 'N/A' },
          { label: 'Created', value: formatDate(ticket.createdDate) },
        ].map((item, idx, arr) => (
          <div key={item.label} className="flex items-center gap-6">
            <div>
              <p className="text-[11px] text-muted-foreground">{item.label}</p>
              <p className="text-[13px] font-medium text-foreground">{item.value}</p>
            </div>
            {idx < arr.length - 1 && <div className="w-px h-8 bg-border" />}
          </div>
        ))}
      </div>

      {/* ==================== MAIN + SIDEBAR ==================== */}
      <div className="grid grid-cols-1 lg:grid-cols-3 gap-6">
        {/* Main Content */}
        <div className="lg:col-span-2 space-y-5">

          {/* Description */}
          <Card>
            <div className="px-5 py-3 border-b border-border bg-muted/30 rounded-t-xl flex items-center justify-between">
              <h3 className="text-[14px] font-semibold text-foreground">Description</h3>
              {!isLocked && canSendEmail && (
                <Button size="sm" variant="outline" onClick={openSendEmailModal}>
                  <Send className="h-3.5 w-3.5 mr-1.5" /> Send Email
                </Button>
              )}
            </div>
            {hasContent(ticket.description) ? (
              <div className="p-5 border-l-[3px] border-blue-500 text-[13px] leading-relaxed text-foreground/80 max-h-[450px] overflow-auto prose prose-sm max-w-none dark:prose-invert"
                dangerouslySetInnerHTML={{ __html: sanitize(ticket.description) }} />
            ) : descLoading ? (
              <div className="p-5 space-y-2.5">
                <div className="h-3.5 bg-muted rounded animate-pulse w-[92%]" />
                <div className="h-3.5 bg-muted rounded animate-pulse w-[78%]" />
                <div className="h-3.5 bg-muted rounded animate-pulse w-[85%]" />
                <div className="h-3.5 bg-muted rounded animate-pulse w-[60%]" />
              </div>
            ) : (
              <div className="p-5 text-center text-[13px] text-muted-foreground italic">No description provided</div>
            )}
          </Card>

          {/* Tasks delegated within this ticket */}
          <TicketTasksSection
            ticketId={ticket.workOrderId}
            businessUnitId={ticket.businessUnitId}
            businessUnitLabel={ticket.businessUnitName ? (ticket.buCode ? `${ticket.buCode} | ${ticket.businessUnitName}` : ticket.businessUnitName) : null}
            sectionId={ticket.sectionId}
            sectionLabel={ticket.sectionName ? (ticket.sectionCode ? `${ticket.sectionCode} | ${ticket.sectionName}` : ticket.sectionName) : null}
            categoryName={ticket.categoryName}
            subCategoryName={ticket.subCategoryName}
            itemName={ticket.itemName}
            requesterEmail={ticket.requesterEmail}
            technicianEmail={ticket.technicianEmail}
            onAwaitingApprovalCountChange={setAwaitingApprovalCount}
            onOpenTaskCountChange={setOpenTaskCount}
            onTasksChanged={() => { loadHeader(); loadHistory() }}
            locked={isLocked}
            allowTaskCreation={ticket.allowTaskCreation}
          />

          {/* Resolution */}
          {hasContent(ticket.resolution) && (
            <Card className="border-emerald-200 dark:border-emerald-800/50">
              <div className="px-5 py-3 border-b border-emerald-200 dark:border-emerald-800/50 bg-emerald-50 dark:bg-emerald-950/20 rounded-t-xl flex items-center gap-2">
                <CheckCircle2 className="h-4 w-4 text-emerald-600" />
                <h3 className="text-[14px] font-semibold text-emerald-800 dark:text-emerald-400">Resolution</h3>
              </div>
              <div className="p-5 border-l-[3px] border-emerald-500 text-[13px] leading-relaxed text-foreground/80 max-h-[350px] overflow-auto"
                dangerouslySetInnerHTML={{ __html: sanitize(ticket.resolution || '') }} />
            </Card>
          )}

          {/* On Hold Reason */}
          {hasContent(ticket.onHoldReason) && (
            <Card className="border-amber-200 dark:border-amber-800/50">
              <div className="px-5 py-3 border-b border-amber-200 dark:border-amber-800/50 bg-amber-50 dark:bg-amber-950/20 rounded-t-xl flex items-center gap-2">
                <PauseCircle className="h-4 w-4 text-amber-600" />
                <h3 className="text-[14px] font-semibold text-amber-800 dark:text-amber-400">On Hold Reason</h3>
              </div>
              <div className="p-5 border-l-[3px] border-amber-500 text-[13px] leading-relaxed text-foreground/80 max-h-[300px] overflow-auto"
                dangerouslySetInnerHTML={{ __html: sanitize(ticket.onHoldReason || '') }} />
            </Card>
          )}

          {/* Cancelled Reason */}
          {hasContent(ticket.cancelledReason) && (
            <Card className="border-red-200 dark:border-red-800/50">
              <div className="px-5 py-3 border-b border-red-200 dark:border-red-800/50 bg-red-50 dark:bg-red-950/20 rounded-t-xl flex items-center gap-2">
                <XCircle className="h-4 w-4 text-red-600" />
                <h3 className="text-[14px] font-semibold text-red-800 dark:text-red-400">Cancelled Reason</h3>
              </div>
              <div className="p-5 border-l-[3px] border-red-500 text-[13px] leading-relaxed text-foreground/80 max-h-[300px] overflow-auto"
                dangerouslySetInnerHTML={{ __html: sanitize(ticket.cancelledReason || '') }} />
            </Card>
          )}

          {/* Attachments */}
          <Card>
            <div className="px-5 py-3 border-b border-border bg-muted/30 rounded-t-xl flex items-center gap-2">
              <Paperclip className="h-4 w-4 text-blue-500" />
              <h3 className="text-[14px] font-semibold text-foreground">Attachments</h3>
              <span className="text-[11px] text-muted-foreground bg-muted rounded-full px-2 py-0.5">{attachments.length}</span>
              {!isLocked && (
                <label className={cn('ml-auto flex items-center gap-1.5 rounded-md px-2.5 py-1.5 text-[12px] font-medium cursor-pointer transition-colors', uploadingAtt ? 'text-muted-foreground' : 'text-info hover:bg-accent/10')}>
                  {uploadingAtt ? <RefreshCw className="h-3.5 w-3.5 animate-spin" /> : <Plus className="h-3.5 w-3.5" />}
                  {uploadingAtt ? 'Uploading...' : 'Add'}
                  <input type="file" multiple hidden disabled={uploadingAtt}
                    onChange={e => { addTicketAttachments(e.target.files); e.currentTarget.value = '' }} />
                </label>
              )}
            </div>
            <div className="p-5">
              {attachments.length > 0 ? (
                <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
                  {attachments.map((a, i) => {
                    const ft = getFileType(a.attachmentName)
                    return (
                      <button key={i} type="button"
                        onClick={() => downloadAuthenticated(`/workorders/attachments/download?path=${encodeURIComponent(a.attachmentPath)}`, a.attachmentName)}
                        className="flex items-center gap-3 rounded-lg border border-border px-3.5 py-3 hover:bg-accent/10 transition-colors text-left cursor-pointer w-full">
                        <div className={cn('h-10 w-10 rounded-lg flex items-center justify-center shrink-0', ft.bg)}>
                          <span className={cn('text-[10px] font-extrabold tracking-wider', ft.color)}>{ft.label}</span>
                        </div>
                        <div className="flex-1 min-w-0">
                          <p className="text-[12px] font-medium text-foreground truncate">{a.attachmentName}</p>
                          {a.attachmentSize && <p className="text-[10px] text-muted-foreground">{a.attachmentSize}</p>}
                        </div>
                        <Download className="h-3.5 w-3.5 text-muted-foreground shrink-0" />
                      </button>
                    )
                  })}
                </div>
              ) : (
                <p className="text-[13px] text-muted-foreground italic text-center py-4">No attachments</p>
              )}
            </div>
          </Card>

          {/* Approval Tracking */}
          <Card>
            <div className="px-5 py-3 border-b border-border bg-muted/30 rounded-t-xl flex items-center justify-between">
              <div className="flex items-center gap-2">
                <CheckCircle2 className="h-4 w-4 text-blue-500" />
                <h3 className="text-[14px] font-semibold text-foreground">Approval Tracking</h3>
              </div>
              {approvalSummary && approvalSummary.totalApprovers > 0 && (
                <Badge variant={approvalSummary.overallStatus === 'Approved' ? 'success' : approvalSummary.overallStatus === 'Rejected' ? 'danger' : 'warning'}>
                  {approvalSummary.overallStatus === 'NoApprovals' ? 'Pending' : approvalSummary.overallStatus}
                </Badge>
              )}
            </div>
            <div className="p-5">
              {approvalSummary && approvalSummary.totalApprovers > 0 ? (
                <>
                  {/* Counters */}
                  <div className="grid grid-cols-3 gap-3 mb-4">
                    <div className="text-center p-3 rounded-lg bg-emerald-50 dark:bg-emerald-950/20 border border-emerald-200 dark:border-emerald-800/50">
                      <p className="text-xl font-bold text-emerald-600">{approvalSummary.approvedCount}</p>
                      <p className="text-[11px] text-emerald-700 dark:text-emerald-400">Approved</p>
                    </div>
                    <div className="text-center p-3 rounded-lg bg-amber-50 dark:bg-amber-950/20 border border-amber-200 dark:border-amber-800/50">
                      <p className="text-xl font-bold text-amber-600">{approvalSummary.pendingCount}</p>
                      <p className="text-[11px] text-amber-700 dark:text-amber-400">Pending</p>
                    </div>
                    <div className="text-center p-3 rounded-lg bg-red-50 dark:bg-red-950/20 border border-red-200 dark:border-red-800/50">
                      <p className="text-xl font-bold text-red-600">{approvalSummary.rejectedCount}</p>
                      <p className="text-[11px] text-red-700 dark:text-red-400">Rejected</p>
                    </div>
                  </div>
                  {/* Approver list */}
                  <div className="space-y-2">
                    {approvalSummary.approvals.map(a => (
                      <div key={a.approvalId} className={cn(
                        'rounded-lg border px-3.5 py-3',
                        a.isCurrentApprover ? 'border-blue-300 dark:border-blue-700 bg-blue-50/50 dark:bg-blue-950/20' : 'border-border'
                      )}>
                        <div className="flex items-center gap-3">
                          <div className="h-6 w-6 rounded-full bg-slate-800 text-white flex items-center justify-center text-[11px] font-bold shrink-0">
                            {a.sequence}
                          </div>
                          <div className="flex-1 min-w-0">
                            <div className="flex items-center gap-2 flex-wrap">
                              <span className="text-[13px] font-medium text-foreground">{a.approverName}</span>
                              {a.isCurrentApprover && <Badge variant="info" className="text-[9px]">Current</Badge>}
                              <Badge variant={a.status === 'Approved' ? 'success' : a.status === 'Rejected' ? 'danger' : 'warning'} className="ml-auto">
                                {a.status}
                              </Badge>
                            </div>
                            <p className="text-[11px] text-muted-foreground">{a.approverEmail}</p>
                          </div>
                        </div>
                        {a.approverComments && (
                          <div className="mt-2 ml-9 p-2 bg-muted/50 rounded-md border-l-2 border-border">
                            <p className="text-[12px] text-muted-foreground italic">"{a.approverComments}"</p>
                          </div>
                        )}
                        {a.actionDate && (
                          <p className="text-[10px] text-muted-foreground mt-1 ml-9">
                            <Clock className="h-2.5 w-2.5 inline mr-1" />{formatDate(a.actionDate)}
                          </p>
                        )}
                        {a.isCurrentApprover && a.status === 'Pending' && user?.email?.toLowerCase() === a.approverEmail?.toLowerCase() && (
                          <div className="flex gap-2 mt-2 ml-9">
                            <Button size="sm" className="h-7 px-3 text-[11px] bg-emerald-600 hover:bg-emerald-700 text-white"
                              onClick={() => openApprovalAction(a.approvalId, 'Approved')}>
                              <CheckCircle2 className="h-3 w-3 mr-1" /> Approve
                            </Button>
                            <Button size="sm" variant="outline" className="h-7 px-3 text-[11px] text-red-600 border-red-300 hover:bg-red-50"
                              onClick={() => openApprovalAction(a.approvalId, 'Rejected')}>
                              <XCircle className="h-3 w-3 mr-1" /> Reject
                            </Button>
                          </div>
                        )}
                      </div>
                    ))}
                  </div>
                </>
              ) : (
                <p className="text-[13px] text-muted-foreground italic text-center py-6">No approvals sent</p>
              )}
            </div>
          </Card>

          {/* Conversations */}
          <Card>
            <div className="px-5 py-3 border-b border-border bg-muted/30 rounded-t-xl flex items-center gap-2">
              <Mail className="h-4 w-4 text-blue-500" />
              <h3 className="text-[14px] font-semibold text-foreground">Conversations</h3>
              <span className="bg-blue-500 text-white rounded-full px-2 py-0.5 text-[11px] font-semibold">{conversations.length}</span>
            </div>
            <div className="p-5">
              {conversations.length > 0 ? (
                <div className="space-y-3">
                  {conversations.map(c => (
                    <div key={c.conversationId} onClick={() => openConversation(c.conversationId)}
                      className={cn(
                        'flex items-start gap-3.5 rounded-lg border p-4 cursor-pointer transition-colors',
                        c.isIncoming
                          ? 'border-blue-200 dark:border-blue-800/50 bg-blue-50/50 dark:bg-blue-950/10 hover:bg-blue-50 dark:hover:bg-blue-950/20'
                          : 'border-emerald-200 dark:border-emerald-800/50 bg-emerald-50/50 dark:bg-emerald-950/10 hover:bg-emerald-50 dark:hover:bg-emerald-950/20'
                      )}>
                      <Avatar name={c.senderName || (c.isIncoming ? 'IN' : 'OT')} size="md"
                        className={cn('shrink-0', c.isIncoming ? 'bg-blue-600' : 'bg-emerald-600')} />
                      <div className="flex-1 min-w-0">
                        <div className="flex items-center justify-between gap-2 mb-1">
                          <p className="text-[13px] font-medium text-foreground truncate">{c.convTitle}</p>
                          <Badge variant={c.isIncoming ? 'info' : 'success'} className="shrink-0 text-[10px]">
                            {c.isIncoming ? 'Incoming' : 'Outgoing'}
                          </Badge>
                        </div>
                        <div className="flex items-center gap-4 text-[11px] text-muted-foreground">
                          <span className="flex items-center gap-1"><Clock className="h-2.5 w-2.5" /> {formatDate(c.createdOn)}</span>
                          {c.senderName && <span className="flex items-center gap-1"><User className="h-2.5 w-2.5" /> {c.senderName}</span>}
                        </div>
                      </div>
                    </div>
                  ))}
                </div>
              ) : (
                <p className="text-[13px] text-muted-foreground italic text-center py-6">No conversations</p>
              )}
            </div>
          </Card>
        </div>

        {/* ==================== SIDEBAR ==================== */}
        <div className="space-y-5">

          {/* Requester */}
          <Card>
            <div className="px-5 py-3 border-b border-border bg-muted/30 rounded-t-xl flex items-center gap-2">
              <User className="h-4 w-4 text-blue-500" />
              <h3 className="text-[14px] font-semibold text-foreground">Requester</h3>
            </div>
            <div className="p-5">
              <div className="flex items-center gap-3 mb-4">
                <Avatar name={ticket.requesterName || 'NA'} size="lg" className="bg-blue-600" />
                <div>
                  <p className="text-[14px] font-semibold text-foreground">{ticket.requesterName || 'Unknown'}</p>
                  <p className="text-[12px] text-muted-foreground">{ticket.requesterEmail || ''}</p>
                </div>
              </div>
              <div className="space-y-2.5 pt-3 border-t border-border">
                {[
                  { label: 'Phone', value: ticket.requesterPhone },
                  { label: 'Department', value: ticket.requesterDepartment },
                  { label: 'Location', value: ticket.requesterLocation },
                ].map(f => (
                  <div key={f.label} className="flex justify-between text-[12px]">
                    <span className="text-muted-foreground">{f.label}</span>
                    <span className="text-foreground font-medium">{f.value || '-'}</span>
                  </div>
                ))}
              </div>
            </div>
          </Card>

          {/* Timeline — Created + every change recorded in WO_update_history.
              Stays in sync with the History modal automatically; covers status
              flips, category changes, assignment, etc. up to the ticket's
              current lifecycle position. */}
          <Card>
            <div className="px-5 py-3 border-b border-border bg-muted/30 rounded-t-xl flex items-center gap-2">
              <Clock className="h-4 w-4 text-blue-500" />
              <h3 className="text-[14px] font-semibold text-foreground">Timeline</h3>
            </div>
            <div className="p-5">
              <div className="flex flex-col">
                {(() => {
                  const events: { label: string; sub?: string; date: string; dot: string; ring: string }[] = [
                    { label: 'Created', date: ticket.createdDate, dot: 'bg-blue-500', ring: 'ring-blue-100 dark:ring-blue-950' },
                  ]
                  const dotByStatus = (s: string | null) => {
                    const v = (s || '').toLowerCase()
                    if (v.includes('progress'))                  return { dot: 'bg-blue-500',    ring: 'ring-blue-100 dark:ring-blue-950' }
                    if (v.includes('onhold') || v === 'on hold') return { dot: 'bg-amber-500',   ring: 'ring-amber-100 dark:ring-amber-950' }
                    if (v.includes('assigned'))                  return { dot: 'bg-violet-500',  ring: 'ring-violet-100 dark:ring-violet-950' }
                    if (v.includes('completed'))                 return { dot: 'bg-slate-400',   ring: 'ring-slate-100 dark:ring-slate-800' }
                    if (v.includes('resolved'))                  return { dot: 'bg-emerald-500', ring: 'ring-emerald-100 dark:ring-emerald-950' }
                    if (v.includes('cancelled'))                 return { dot: 'bg-rose-500',    ring: 'ring-rose-100 dark:ring-rose-950' }
                    return                                              { dot: 'bg-slate-400',   ring: 'ring-slate-100 dark:ring-slate-800' }
                  }
                  history
                    .slice()
                    .sort((a, b) => new Date(a.changedDateTime).getTime() - new Date(b.changedDateTime).getTime())
                    .forEach(h => {
                      const field = (h.fieldName || '').toUpperCase()
                      // The synthetic "Created" node above already represents
                      // ticket creation; skip the duplicate history row for it.
                      if (field === 'CREATED') return
                      if (field === 'STATUSID' || field === 'STATUS') {
                        const { dot, ring } = dotByStatus(h.newValue)
                        const isAssigned = (h.newValue || '').toLowerCase().includes('assigned')
                        const sub = isAssigned && ticket.technicianName
                          ? `to ${ticket.technicianName}`
                          : (h.changedByUserName ? `by ${h.changedByUserName}` : undefined)
                        events.push({ label: h.newValue || 'Status changed', sub, date: h.changedDateTime, dot, ring })
                      } else if (field === 'CATEGORYID' || field === 'CATEGORY') {
                        events.push({
                          label: 'Category changed',
                          // prev → new, plus who made the change (timestamp is shown alongside).
                          sub: [[h.oldValue, h.newValue].filter(Boolean).join(' → '), h.changedByUserName ? `by ${h.changedByUserName}` : '']
                            .filter(Boolean).join('  ·  ') || undefined,
                          date: h.changedDateTime,
                          dot: 'bg-purple-500', ring: 'ring-purple-100 dark:ring-purple-950',
                        })
                      } else if (field === 'TECHNICIANID' || field === 'TECHNICIAN' || field === 'ASSIGNEE') {
                        events.push({
                          label: 'Re-assigned',
                          sub: h.newValue ? `to ${h.newValue}` : (h.changedByUserName ? `by ${h.changedByUserName}` : undefined),
                          date: h.changedDateTime,
                          dot: 'bg-violet-500', ring: 'ring-violet-100 dark:ring-violet-950',
                        })
                      } else if (field === 'PRIORITYID' || field === 'PRIORITY') {
                        events.push({
                          label: 'Priority changed',
                          sub: [h.oldValue, h.newValue].filter(Boolean).join(' → '),
                          date: h.changedDateTime,
                          dot: 'bg-amber-500', ring: 'ring-amber-100 dark:ring-amber-950',
                        })
                      } else if (h.fieldName) {
                        // Task / SLA rows already carry a full sentence in newValue;
                        // show it directly (no redundant field-name prefix), clamped to 2 lines.
                        const narrative = field.startsWith('TASK') || field.startsWith('SLA')
                        events.push({
                          label: narrative ? (h.newValue || h.fieldName) : h.fieldName,
                          sub: narrative ? undefined : ([h.oldValue, h.newValue].filter(Boolean).join(' → ') || (h.changedByUserName ? `by ${h.changedByUserName}` : undefined)),
                          date: h.changedDateTime,
                          dot: field.includes('CANCEL') || field.includes('REJECT') ? 'bg-rose-500' : field.includes('SLA') ? 'bg-amber-500' : narrative ? 'bg-indigo-500' : 'bg-slate-400',
                          ring: 'ring-slate-100 dark:ring-slate-800',
                        })
                      }
                    })
                  return events.map((e, i) => {
                    const isLast = i === events.length - 1
                    return (
                      <div key={i} className="flex items-start gap-3">
                        <div className="flex flex-col items-center">
                          <div className={cn('w-2.5 h-2.5 rounded-full ring-4', e.dot, e.ring)} />
                          {!isLast && <div className="w-0.5 h-8 bg-border" />}
                        </div>
                        <div className={cn('min-w-0', isLast ? '' : 'pb-4')}>
                          <p className="text-[11px] text-muted-foreground line-clamp-2">{e.label}{e.sub ? ` · ${e.sub}` : ''}</p>
                          <p className="text-[13px] font-medium text-foreground">{formatDate(e.date)}</p>
                        </div>
                      </div>
                    )
                  })
                })()}
              </div>
            </div>
          </Card>

          {/* Quick Actions */}
          <Card>
            <div className="px-5 py-3 border-b border-border bg-muted/30 rounded-t-xl">
              <h3 className="text-[14px] font-semibold text-foreground">Quick Actions</h3>
            </div>
            <div className="p-4 space-y-2.5">
              {/* Release Hold — the assignee (anyone with tickets.release_hold) can resume
                  a held ticket. Only shown while the ticket is actually On Hold. */}
              {canReleaseHold && isOnHold && (
                <Button variant="outline" onClick={handleReleaseHold} disabled={releasingHold}
                  className="w-full justify-start text-[12px] h-9 gap-2 border-emerald-300 text-emerald-700 hover:bg-emerald-50 dark:border-emerald-800/60 dark:text-emerald-400 dark:hover:bg-emerald-950/20">
                  <PlayCircle className="h-3.5 w-3.5" /> {releasingHold ? 'Releasing…' : 'Release Hold'}
                </Button>
              )}
              {canAddResolution && !isLocked && (
                <Button variant="outline" className="w-full justify-start text-[12px] h-9 gap-2" onClick={openResolutionModal}>
                  <FileText className="h-3.5 w-3.5" /> {ticket.resolution ? 'Edit Resolution' : 'Add Resolution'}
                </Button>
              )}
              {canSendApproval && !isLocked && (
                <Button variant="outline" className="w-full justify-start text-[12px] h-9 gap-2"
                  onClick={openApprovalModal} disabled={isInFinalState()}>
                  <Send className="h-3.5 w-3.5" /> Send for Approval
                </Button>
              )}
              <Button variant="outline" className="w-full justify-start text-[12px] h-9 gap-2" onClick={openHistoryModal}>
                <History className="h-3.5 w-3.5" /> View Ticket History
              </Button>
              <Button variant="outline" className="w-full justify-start text-[12px] h-9 gap-2" onClick={openOnHoldModal}>
                <PauseCircle className="h-3.5 w-3.5" /> View On-Hold History
              </Button>
              {!ticket.resolution && !FINAL_STATUSES.includes(ticket.statusName.toLowerCase()) && (
                <div className="mt-2 p-3 rounded-lg bg-amber-50 dark:bg-amber-950/20 border border-amber-200 dark:border-amber-800/50">
                  <p className="text-[11px] text-amber-800 dark:text-amber-400">Resolution is required before closing the ticket</p>
                </div>
              )}
            </div>
          </Card>

          {/* Resolution Status Indicator */}
          <Card className={cn(
            'overflow-hidden',
            ticket.resolution ? 'border-emerald-200 dark:border-emerald-800/50' : 'border-amber-200 dark:border-amber-800/50'
          )}>
            <div className={cn(
              'flex items-center gap-3.5 p-5',
              resolutionHasText
                ? 'bg-gradient-to-r from-emerald-50 to-emerald-100/50 dark:from-emerald-950/30 dark:to-emerald-950/10'
                : 'bg-gradient-to-r from-amber-50 to-amber-100/50 dark:from-amber-950/30 dark:to-amber-950/10'
            )}>
              <div className={cn(
                'h-11 w-11 rounded-full flex items-center justify-center shrink-0',
                resolutionHasText ? 'bg-emerald-200 dark:bg-emerald-900' : 'bg-amber-200 dark:bg-amber-900'
              )}>
                {resolutionHasText
                  ? <CheckCircle2 className="h-5 w-5 text-emerald-600" />
                  : <Clock className="h-5 w-5 text-amber-600" />
                }
              </div>
              <div>
                <p className={cn('text-[13px] font-semibold', resolutionHasText ? 'text-emerald-800 dark:text-emerald-400' : 'text-amber-800 dark:text-amber-400')}>
                  {resolutionHasText ? 'Resolution Entered' : 'Resolution Pending'}
                </p>
                <p className={cn('text-[11px]', resolutionHasText ? 'text-emerald-600 dark:text-emerald-500' : 'text-amber-600 dark:text-amber-500')}>
                  {resolutionHasText ? 'Ready for approval or closure' : 'Add resolution before closing'}
                </p>
              </div>
            </div>
          </Card>
        </div>
      </div>

      {/* ==================== MODALS ==================== */}

      {/* Reassign Ticket Modal (technician + required reason) */}
      <Modal open={showAssignModal} onClose={() => setShowAssignModal(false)} width="max-w-md">
        <ModalHeader title="Reassign ticket" subtitle={`Currently: ${ticket.technicianName || 'Unassigned'}`} onClose={() => setShowAssignModal(false)} />
        <div className="p-6 space-y-4">
          <div>
            <label className="text-[11px] font-medium text-muted-foreground uppercase tracking-wider mb-1.5 block">Reassign to</label>
            <SearchableSelect value={assignTechId} onChange={setAssignTechId}
              placeholder={technicians.length ? 'Select a person' : 'Loading...'}
              options={technicians.map(t => ({ value: t.technicianId, label: t.technicianName, keywords: t.email || '' }))} />
          </div>
          <div>
            <label className="text-[11px] font-medium text-muted-foreground uppercase tracking-wider mb-1.5 block">Reason for reassignment <span className="text-destructive">*</span></label>
            <Textarea value={assignReason} onChange={e => setAssignReason(e.target.value)} rows={3} maxLength={500}
              placeholder="Why is this ticket being reassigned? (recorded in the ticket audit history)" />
          </div>
        </div>
        <div className="flex justify-end gap-2 px-6 py-4 border-t border-border">
          <Button variant="outline" size="sm" onClick={() => setShowAssignModal(false)}>Cancel</Button>
          <Button size="sm" disabled={!assignTechId || !assignReason.trim() || assignSubmitting} onClick={submitAssign}>
            {assignSubmitting ? <Loader2 className="h-3.5 w-3.5 animate-spin mr-1" /> : null} Reassign
          </Button>
        </div>
      </Modal>

      {/* 1. Status Change Modal */}
      <Modal open={showStatusModal} onClose={() => { setShowStatusModal(false); resetStatusForm() }} width="max-w-md">
        <ModalHeader title="Change Status" subtitle={`Currently: ${ticket.statusName}`} onClose={() => { setShowStatusModal(false); resetStatusForm() }} />
        <div className="p-6 space-y-4 overflow-y-auto max-h-[55vh]">
          {openTaskCount > 0 && (
            <div className="flex items-start gap-2 rounded-lg border border-amber-300/50 bg-amber-50 dark:bg-amber-950/20 dark:border-amber-800/40 px-3 py-2.5 text-[12px] text-amber-700 dark:text-amber-300">
              <AlertTriangle className="h-4 w-4 shrink-0 mt-0.5" />
              <span>This ticket has {openTaskCount} open task{openTaskCount === 1 ? '' : 's'}. Resolve and Closed are unavailable until every task is completed or cancelled.</span>
            </div>
          )}
          <div>
            <label className="text-[11px] font-medium text-muted-foreground uppercase tracking-wider mb-1.5 block">New Status</label>
            <Select value={selectedStatusId} onChange={e => handleStatusIdChange(e.target.value)}
              placeholder="Select a new status..." options={filteredStatuses().map(s => ({ value: s.id, label: s.name }))} />
          </div>
          {needsReason() && (
            <>
              <div>
                <label className="text-[11px] font-medium text-muted-foreground uppercase tracking-wider mb-1.5 block">
                  {selectedStatusName().includes('hold') ? 'On Hold Reason' : 'Cancelled Reason'}
                </label>
                {statusReasonsLoading ? (
                  <div className="flex items-center gap-2 text-[12px] text-muted-foreground py-2"><Loader2 className="h-3 w-3 animate-spin" /> Loading reasons...</div>
                ) : (
                  <Select value={selectedReasonId} onChange={e => setSelectedReasonId(e.target.value)}
                    placeholder="Select reason..."
                    options={statusReasons.map(r => ({ value: r.id, label: r.reasonText }))} />
                )}
              </div>
              {(() => {
                const isCancel = selectedStatusName().includes('cancel')
                const words = countWords(additionalInfo)
                const short = isCancel && words < MIN_REASON_WORDS
                return (
                  <div>
                    <label className="text-[11px] font-medium text-muted-foreground uppercase tracking-wider mb-1.5 block">
                      Additional Information {isCancel && <span className="text-destructive">*</span>}
                    </label>
                    <Textarea value={additionalInfo} onChange={e => setAdditionalInfo(e.target.value)} rows={3}
                      placeholder={isCancel ? `Explain why this ticket is being cancelled (at least ${MIN_REASON_WORDS} words)…` : 'Optional details...'} />
                    {isCancel && (
                      <p className={cn('text-[10.5px] mt-1', short ? 'text-destructive' : 'text-muted-foreground')}>
                        {short ? `At least ${MIN_REASON_WORDS} words required` : 'Looks good'} · {words} word{words === 1 ? '' : 's'}
                      </p>
                    )}
                  </div>
                )
              })()}
            </>
          )}
          {needsResolution() && (
            <div>
              <label className="text-[11px] font-medium text-muted-foreground uppercase tracking-wider mb-1.5 block">Resolution</label>
              <Textarea value={statusResolution} onChange={e => setStatusResolution(e.target.value)} rows={4} placeholder="Describe how this was resolved..." />
            </div>
          )}
        </div>
        <div className="flex justify-end gap-2 px-6 py-4 border-t border-border shrink-0">
          <Button size="sm" onClick={handleStatusSubmit} disabled={!selectedStatusId || statusSubmitting || (needsReason() && !selectedReasonId) || (needsResolution() && !statusResolution.trim()) || (selectedStatusName().includes('cancel') && countWords(additionalInfo) < MIN_REASON_WORDS)}>
            {statusSubmitting ? <Loader2 className="h-3.5 w-3.5 animate-spin mr-1" /> : null} Update Status
          </Button>
          <Button variant="outline" size="sm" onClick={() => { setShowStatusModal(false); resetStatusForm() }}>Cancel</Button>
        </div>
      </Modal>

      {/* 2. Category Change Modal */}
      <Modal open={showCategoryModal} onClose={() => setShowCategoryModal(false)} width="max-w-2xl">
        <ModalHeader title="Change Category" onClose={() => setShowCategoryModal(false)} />
        <div className="p-6 space-y-4 overflow-y-auto max-h-[55vh]">
          <div className="flex items-center gap-2 p-3 rounded-lg bg-blue-50 dark:bg-blue-950/20 border border-blue-200 dark:border-blue-800/50 text-[12px] text-blue-700 dark:text-blue-400">
            <Info className="h-3.5 w-3.5 shrink-0" /> SLA and due date will update based on the new category.
          </div>
          <div>
            <label className="text-[11px] font-medium text-muted-foreground uppercase tracking-wider mb-1.5 block">Current</label>
            {(() => {
              // Show the live taxonomy as a clean, aligned 2x2 grid of labeled cells —
              // the same Department / Main Category / Sub Category / Item shape as the
              // editable cascade below it. Captioned cells read clearly even when a name
              // repeats (sub == item is common); long values truncate with a tooltip.
              const path = [
                { level: 'Department', value: ticket.sectionCode },
                { level: 'Main Category', value: ticket.categoryName },
                { level: 'Sub Category', value: ticket.subCategoryName },
                { level: 'Item', value: ticket.itemName },
              ]
              if (path.every(p => !p.value))
                return <div className="text-[13px] text-muted-foreground p-2.5 rounded-lg bg-muted border border-border">Not set</div>
              return (
                <div className="grid grid-cols-2 gap-x-4 gap-y-2.5 p-3 rounded-lg bg-muted border border-border">
                  {path.map(p => (
                    <div key={p.level} className="min-w-0">
                      <div className="text-[9px] uppercase tracking-wider text-muted-foreground mb-0.5">{p.level}</div>
                      <div className="text-[12.5px] font-medium text-foreground truncate" title={p.value || ''}>{p.value || '—'}</div>
                    </div>
                  ))}
                </div>
              )
            })()}
          </div>
          {/* Full taxonomy cascade, scoped to this ticket's Business Unit. Each level is
              disabled (shows Loading) until its parent resolves — no stale options. */}
          <div className="grid grid-cols-2 gap-3">
            <div>
              <label className="text-[11px] font-medium text-muted-foreground uppercase tracking-wider mb-1.5 block">Department</label>
              <SearchableSelect value={catCascade.sectionId} onChange={pickCatSection} placeholder="Select department…"
                options={finSections.map(s => ({ value: s.sectionId, label: s.name ? `${s.code} | ${s.name}` : s.code, keywords: `${s.code} ${s.name || ''}` }))} />
            </div>
            <div>
              <label className="text-[11px] font-medium text-muted-foreground uppercase tracking-wider mb-1.5 block">Main Category</label>
              <SearchableSelect value={catCascade.mainCat} onChange={pickCatMain} disabled={!catCascade.sectionId || catLoading.main}
                placeholder={catLoading.main ? 'Loading…' : 'Select main category…'}
                options={catMainCats.map(m => ({ value: m.mainCatName, label: m.mainCatName }))} />
            </div>
            <div>
              <label className="text-[11px] font-medium text-muted-foreground uppercase tracking-wider mb-1.5 block">Sub Category</label>
              <SearchableSelect value={catCascade.subCat} onChange={pickCatSub} disabled={!catCascade.mainCat || catLoading.sub}
                placeholder={catLoading.sub ? 'Loading…' : 'Select sub category…'}
                options={catSubCats.map(s => ({ value: s.subCatName, label: s.subCatName }))} />
            </div>
            <div>
              <label className="text-[11px] font-medium text-muted-foreground uppercase tracking-wider mb-1.5 block">Item</label>
              <SearchableSelect value={catCascade.taxonomyId} onChange={pickCatItem} disabled={!catCascade.subCat || catLoading.item}
                placeholder={catLoading.item ? 'Loading…' : 'Select item…'}
                options={catItems.map(i => ({ value: i.taxonomyId, label: i.itemName }))} />
            </div>
          </div>
          {(() => {
            const leaf = catItems.find(i => String(i.taxonomyId) === catCascade.taxonomyId)
            if (!leaf) return <p className="text-[10px] text-muted-foreground">Pick down to an Item — the SLA is set at the item level.</p>
            return (
              <div className="flex items-center gap-2 p-3 rounded-lg bg-emerald-50 dark:bg-emerald-950/20 border border-emerald-200 dark:border-emerald-800/50 text-[12px] text-emerald-700 dark:text-emerald-400">
                <CheckCircle2 className="h-3.5 w-3.5 shrink-0" />
                <span>New SLA: <strong>{leaf.slaText || (leaf.slaDays ? `${leaf.slaDays} day${leaf.slaDays === 1 ? '' : 's'}` : 'No SLA')}</strong>
                  {catDuePreview && <> · Due {formatDate(catDuePreview)}</>}</span>
              </div>
            )
          })()}
        </div>
        <div className="flex justify-end gap-2 px-6 py-4 border-t border-border shrink-0">
          <Button size="sm" onClick={handleCategorySubmit} disabled={!catCascade.taxonomyId || categorySubmitting}>
            {categorySubmitting ? <Loader2 className="h-3.5 w-3.5 animate-spin mr-1" /> : null} Update Category
          </Button>
          <Button variant="outline" size="sm" onClick={() => setShowCategoryModal(false)}>Cancel</Button>
        </div>
      </Modal>

      {/* 3. Resolution Modal */}
      <Modal open={showResolutionModal} onClose={() => setShowResolutionModal(false)} width="max-w-2xl">
        <ModalHeader title={ticket.resolution ? 'Edit Resolution' : 'Add Resolution'}
          subtitle="Provide detailed information about how the issue was resolved"
          onClose={() => setShowResolutionModal(false)} />
        <div className="p-6 space-y-4">
          <div>
            <label className="text-[12px] font-medium text-foreground mb-1.5 block">Resolution Details</label>
            <Textarea value={resolutionText} onChange={e => setResolutionText(e.target.value)} rows={12}
              maxLength={4000}
              placeholder="Describe in detail how the issue was resolved..." />
            <p className="text-[10px] text-muted-foreground mt-1 text-right">{resolutionText.length} / 4000</p>
          </div>
          <div>
            <label className="text-[12px] font-medium text-foreground mb-1.5 block">Attachments <span className="text-muted-foreground font-normal">(optional)</span></label>
            <label className="flex items-center justify-center gap-2 h-10 rounded-md border border-dashed border-border text-[12px] text-muted-foreground hover:bg-accent/40 cursor-pointer transition-colors">
              <Paperclip className="h-3.5 w-3.5" /> Click to attach files
              <input type="file" multiple className="hidden"
                onChange={e => { setResolutionFiles(prev => [...prev, ...Array.from(e.target.files || [])]); e.currentTarget.value = '' }} />
            </label>
            {resolutionFiles.length > 0 && (
              <div className="mt-2 space-y-1">
                {resolutionFiles.map((f, i) => (
                  <div key={`${f.name}-${i}`} className="flex items-center gap-2 text-[12px] px-2.5 py-1.5 rounded-md bg-accent/40">
                    <Paperclip className="h-3 w-3 text-muted-foreground shrink-0" />
                    <span className="flex-1 truncate">{f.name}</span>
                    <span className="text-[10px] text-muted-foreground tabular-nums shrink-0">{(f.size / 1024 / 1024).toFixed(1)} MB</span>
                    <button type="button" onClick={() => setResolutionFiles(prev => prev.filter((_, j) => j !== i))} className="text-muted-foreground hover:text-destructive shrink-0"><X className="h-3.5 w-3.5" /></button>
                  </div>
                ))}
              </div>
            )}
          </div>
        </div>
        <div className="flex justify-end gap-3 px-6 py-4 border-t border-border shrink-0">
          <Button variant="outline" onClick={() => setShowResolutionModal(false)}>Cancel</Button>
          <Button onClick={handleResolutionSubmit} disabled={!resolutionText.trim() || resolutionSubmitting}>
            {resolutionSubmitting ? <Loader2 className="h-3.5 w-3.5 animate-spin mr-1" /> : <CheckCircle2 className="h-3.5 w-3.5 mr-1" />} Save Resolution
          </Button>
        </div>
      </Modal>

      {/* 4. Approval Send Modal */}
      <Modal open={showApprovalModal} onClose={() => setShowApprovalModal(false)} width="max-w-2xl">
        <ModalHeader title="Send for Approval"
          subtitle="Select recipients and compose your approval request"
          onClose={() => setShowApprovalModal(false)} />
        <div className="p-6 space-y-4 overflow-y-auto max-h-[60vh]">
          <div>
            <label className="text-[12px] font-medium text-foreground mb-1.5 block">Reason for Approval</label>
            <Textarea value={approvalReason} onChange={e => setApprovalReason(e.target.value)} rows={3}
              placeholder="Enter the reason why this ticket needs approval..." maxLength={1000} />
          </div>

          <div>
            <div className="flex items-center justify-between mb-3">
              <label className="text-[12px] font-medium text-foreground flex items-center gap-1.5">
                <Mail className="h-3.5 w-3.5" /> Recipients & Approval Stages
              </label>
              <Button variant="outline" size="sm" className="h-7 text-[11px]" onClick={addRecipient}>
                <Plus className="h-3 w-3 mr-1" /> Add Recipient
              </Button>
            </div>
            <div className="bg-muted/30 rounded-lg border border-border p-4 space-y-2.5">
              <div className="grid grid-cols-[1fr_120px_40px] gap-2 text-[11px] text-muted-foreground mb-1">
                <span>Recipient</span><span>Stage</span><span />
              </div>
              {approvalRecipients.map((item, idx) => (
                <div key={item.uid} className="grid grid-cols-[1fr_120px_40px] gap-2 items-center">
                  <SearchableSelect
                    value={item.email}
                    onChange={(v) => updateRecipient(item.uid, 'email', v)}
                    placeholder={usersLoading ? 'Loading users...' : 'Search name or email...'}
                    options={(usersLoading ? [] : allUsers)
                      .filter(u => u.email === item.email || !approvalRecipients.some(r => r.uid !== item.uid && r.email === u.email))
                      .map(u => ({ value: u.email, label: `${u.name} (${u.email})`, keywords: u.email }))}
                  />
                  {/* Stage is auto-set by the order recipients are added (1st = Stage 1). */}
                  <div className="h-9 flex items-center px-3 text-[12px] text-foreground rounded-lg border border-input bg-muted/40">Stage {idx + 1}</div>
                  <button onClick={() => removeRecipient(item.uid)}
                    className={cn('h-9 w-9 flex items-center justify-center rounded-lg transition-colors cursor-pointer',
                      approvalRecipients.length <= 1 ? 'text-muted-foreground/30' : 'text-muted-foreground hover:text-destructive hover:bg-destructive/10')}
                    disabled={approvalRecipients.length <= 1}>
                    <Trash2 className="h-3.5 w-3.5" />
                  </button>
                </div>
              ))}
              <p className="text-[10px] text-muted-foreground mt-2">Stages are set automatically by the order you add recipients — Stage 1 is asked first; after they approve, Stage 2 is notified, and so on.</p>
            </div>
          </div>

          <div>
            <label className="text-[12px] font-medium text-foreground mb-1.5 block">Email Message</label>
            <Textarea value={approvalEmailBody} onChange={e => setApprovalEmailBody(e.target.value)} rows={5}
              placeholder="Enter your approval request message here..." />
          </div>

          {/* Attachments — selected ticket files are shipped with the approval email. */}
          <div>
            <label className="text-[12px] font-medium text-foreground mb-1.5 block flex items-center gap-1.5">
              <Paperclip className="h-3.5 w-3.5" /> Attachments
            </label>
            {attachments.length === 0 ? (
              <p className="text-[11px] text-muted-foreground italic">No attachments on this ticket.</p>
            ) : (
              <>
                <div className="flex items-center justify-between mb-1.5">
                  <span className="text-[10px] text-muted-foreground">{approvalAttachmentPaths.length} of {attachments.length} selected · included with the approval email</span>
                  <button type="button" className="text-[10px] text-primary hover:underline cursor-pointer"
                    onClick={() => setApprovalAttachmentPaths(approvalAttachmentPaths.length === attachments.length ? [] : attachments.map(a => a.attachmentPath))}>
                    {approvalAttachmentPaths.length === attachments.length ? 'Deselect all' : 'Select all'}
                  </button>
                </div>
                <div className="space-y-1 max-h-40 overflow-auto rounded-lg border border-border p-1.5">
                  {attachments.map((a, i) => {
                    const checked = approvalAttachmentPaths.includes(a.attachmentPath)
                    return (
                      <label key={`${a.attachmentPath}-${i}`} className="flex items-center gap-2 px-2 py-1.5 rounded-md hover:bg-accent/10 cursor-pointer">
                        <input type="checkbox" checked={checked} className="accent-primary"
                          onChange={() => setApprovalAttachmentPaths(checked ? approvalAttachmentPaths.filter(p => p !== a.attachmentPath) : [...approvalAttachmentPaths, a.attachmentPath])} />
                        <Paperclip className="h-3 w-3 text-muted-foreground shrink-0" />
                        <span className="text-[12px] text-foreground truncate flex-1">{a.attachmentName}</span>
                        {a.attachmentSize && <span className="text-[10px] text-muted-foreground shrink-0">{a.attachmentSize}</span>}
                      </label>
                    )
                  })}
                </div>
              </>
            )}
          </div>

          <div className="p-3 rounded-lg bg-amber-50 dark:bg-amber-950/20 border border-amber-200 dark:border-amber-800/50 text-[11px] text-amber-700 dark:text-amber-400">
            Sending for approval will put this ticket On Hold until all approvals are received.
          </div>
        </div>
        <div className="flex justify-end gap-3 px-6 py-4 border-t border-border shrink-0">
          <Button variant="outline" onClick={() => setShowApprovalModal(false)}>Cancel</Button>
          <Button onClick={handleApprovalSubmit} disabled={approvalSubmitting}>
            {approvalSubmitting ? <Loader2 className="h-3.5 w-3.5 animate-spin mr-1" /> : <Send className="h-3.5 w-3.5 mr-1" />} Send Approval Request
          </Button>
        </div>
      </Modal>

      {/* 5. Approve/Reject Modal */}
      <Modal open={showApprovalActionModal} onClose={() => setShowApprovalActionModal(false)} width="max-w-md">
        <ModalHeader
          title={approvalActionType === 'Approved' ? 'Approve Request' : 'Reject Request'}
          subtitle={`Ticket #${id} - ${approvalActionType === 'Approved' ? 'Confirm your approval' : 'Please provide a reason for rejection'}`}
          onClose={() => setShowApprovalActionModal(false)}
          variant={approvalActionType === 'Approved' ? 'success' : 'danger'} />
        <div className="p-6 space-y-4">
          <div>
            <label className="text-[12px] font-medium text-foreground mb-1.5 block">
              {approvalActionType === 'Rejected' ? 'Rejection Reason (Required)' : 'Comments (Optional)'}
            </label>
            <Textarea value={approvalActionComments} onChange={e => setApprovalActionComments(e.target.value)} rows={4}
              maxLength={2000}
              placeholder={approvalActionType === 'Rejected' ? 'Please explain why you are rejecting this request...' : 'Add any comments (optional)...'} />
          </div>
        </div>
        <div className="flex justify-end gap-3 px-6 py-4 border-t border-border shrink-0">
          <Button variant="outline" onClick={() => setShowApprovalActionModal(false)}>Cancel</Button>
          <Button onClick={handleApprovalAction} disabled={approvalActionSubmitting}
            className={approvalActionType === 'Approved' ? 'bg-emerald-600 hover:bg-emerald-700' : 'bg-red-600 hover:bg-red-700'}>
            {approvalActionSubmitting ? <Loader2 className="h-3.5 w-3.5 animate-spin mr-1" /> : (
              approvalActionType === 'Approved' ? <CheckCircle2 className="h-3.5 w-3.5 mr-1" /> : <XCircle className="h-3.5 w-3.5 mr-1" />
            )}
            {approvalActionType === 'Approved' ? 'Approve' : 'Reject'}
          </Button>
        </div>
      </Modal>

      {/* 6. Ticket History Modal */}
      <Modal open={showHistoryModal} onClose={() => setShowHistoryModal(false)} width="max-w-3xl">
        <ModalHeader title="Ticket History" subtitle={`All changes made to ticket #${id}`} onClose={() => setShowHistoryModal(false)} />
        <div className="p-6 overflow-y-auto max-h-[65vh]">
          {history.length > 0 ? (
            <>
              <div className="overflow-x-auto">
                <table className="w-full text-[12px]">
                  <thead>
                    <tr className="border-b border-border">
                      <th className="text-left py-2 px-3 text-muted-foreground font-medium">Timestamp</th>
                      <th className="text-left py-2 px-3 text-muted-foreground font-medium">Action</th>
                      <th className="text-left py-2 px-3 text-muted-foreground font-medium">By</th>
                      <th className="text-left py-2 px-3 text-muted-foreground font-medium">Role</th>
                    </tr>
                  </thead>
                  <tbody>
                    {[...history]
                      .sort((a, b) => {
                        // "Created" is the genesis event — always oldest (bottom).
                        const ca = (a.fieldName || '').toLowerCase() === 'created'
                        const cb = (b.fieldName || '').toLowerCase() === 'created'
                        if (ca !== cb) return ca ? 1 : -1
                        return new Date(b.changedDateTime).getTime() - new Date(a.changedDateTime).getTime()
                      })
                      .slice((histPage - 1) * PAGE_SIZE, histPage * PAGE_SIZE).map(h => (
                      <tr key={h.id} className="border-b border-border/50 hover:bg-muted/30">
                        <td className="py-2 px-3 text-muted-foreground whitespace-nowrap">{formatDate(h.changedDateTime)}</td>
                        <td className="py-2 px-3 text-foreground font-medium">{h.action || h.fieldName}</td>
                        <td className="py-2 px-3 text-foreground">
                          <div>{h.changedByUserName || h.changedByUserId || '-'}</div>
                          {h.changedByEmail && <div className="text-[11px] text-muted-foreground">{h.changedByEmail}</div>}
                        </td>
                        <td className="py-2 px-3 text-muted-foreground">{h.changedByRole || '-'}</td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              </div>
              {history.length > PAGE_SIZE && (
                <div className="flex items-center justify-center gap-2 mt-4">
                  <Button variant="outline" size="sm" className="h-7 text-[11px]" disabled={histPage <= 1} onClick={() => setHistPage(p => p - 1)}>Previous</Button>
                  <span className="text-[11px] text-muted-foreground">Page {histPage} of {Math.ceil(history.length / PAGE_SIZE)}</span>
                  <Button variant="outline" size="sm" className="h-7 text-[11px]" disabled={histPage >= Math.ceil(history.length / PAGE_SIZE)} onClick={() => setHistPage(p => p + 1)}>Next</Button>
                </div>
              )}
            </>
          ) : (
            <p className="text-[13px] text-muted-foreground italic text-center py-8">No history records found</p>
          )}
        </div>
        <div className="flex justify-end px-6 py-4 border-t border-border shrink-0">
          <Button variant="outline" size="sm" onClick={() => setShowHistoryModal(false)}>Close</Button>
        </div>
      </Modal>

      {/* 7. On-Hold History Modal */}
      <Modal open={showOnHoldModal} onClose={() => setShowOnHoldModal(false)} width="max-w-4xl">
        <ModalHeader title="On-Hold History" subtitle={`All on-hold periods for ticket #${id}`} onClose={() => setShowOnHoldModal(false)} />
        <div className="p-6 overflow-y-auto max-h-[65vh]">
          {onHoldHistory.length > 0 ? (
            <>
              <div className="overflow-x-auto">
                <table className="w-full text-[12px]">
                  <thead>
                    <tr className="border-b border-border">
                      <th className="text-left py-2 px-3 text-muted-foreground font-medium">Reason</th>
                      <th className="text-left py-2 px-3 text-muted-foreground font-medium">Hold Start</th>
                      <th className="text-left py-2 px-3 text-muted-foreground font-medium">Hold End</th>
                      <th className="text-left py-2 px-3 text-muted-foreground font-medium">Duration (mins)</th>
                      <th className="text-left py-2 px-3 text-muted-foreground font-medium">Held By</th>
                      <th className="text-left py-2 px-3 text-muted-foreground font-medium">Resumed By</th>
                    </tr>
                  </thead>
                  <tbody>
                    {onHoldHistory.slice((holdPage - 1) * PAGE_SIZE, holdPage * PAGE_SIZE).map(h => {
                      // Live duration when still on hold — uses helper that
                      // measures from holdStart to now in UTC, so the figure
                      // is correct in any timezone.
                      const live = h.holdEndTime ? null : durationMinutes(h.holdStartTime, null)
                      const minutes = h.holdDurationMinutes != null ? h.holdDurationMinutes : live
                      return (
                        <tr key={h.id} className="border-b border-border/50 hover:bg-muted/30">
                          <td className="py-2 px-3 text-foreground">{h.reason || '-'}</td>
                          <td className="py-2 px-3 text-foreground">{formatDate(h.holdStartTime)}</td>
                          <td className="py-2 px-3">{h.holdEndTime ? formatDate(h.holdEndTime) : <Badge variant="warning">Still On Hold</Badge>}</td>
                          <td className="py-2 px-3 text-center text-foreground">
                            {minutes != null ? minutes : '-'}
                            {!h.holdEndTime && minutes != null && <span className="ml-1 text-[10px] text-muted-foreground">(live)</span>}
                          </td>
                          <td className="py-2 px-3 text-foreground">{h.heldByUserName || '-'}</td>
                          <td className="py-2 px-3 text-foreground">{h.resumedByUserName || '-'}</td>
                        </tr>
                      )
                    })}
                  </tbody>
                </table>
              </div>
              {onHoldHistory.length > PAGE_SIZE && (
                <div className="flex items-center justify-center gap-2 mt-4">
                  <Button variant="outline" size="sm" className="h-7 text-[11px]" disabled={holdPage <= 1} onClick={() => setHoldPage(p => p - 1)}>Previous</Button>
                  <span className="text-[11px] text-muted-foreground">Page {holdPage} of {Math.ceil(onHoldHistory.length / PAGE_SIZE)}</span>
                  <Button variant="outline" size="sm" className="h-7 text-[11px]" disabled={holdPage >= Math.ceil(onHoldHistory.length / PAGE_SIZE)} onClick={() => setHoldPage(p => p + 1)}>Next</Button>
                </div>
              )}
            </>
          ) : (
            <p className="text-[13px] text-muted-foreground italic text-center py-8">No on-hold history records found</p>
          )}
        </div>
        <div className="flex justify-end px-6 py-4 border-t border-border shrink-0">
          <Button variant="outline" size="sm" onClick={() => setShowOnHoldModal(false)}>Close</Button>
        </div>
      </Modal>

      {/* 8. Conversation Detail Modal */}
      <Modal open={showConvModal} onClose={() => { setShowConvModal(false); setSelectedConv(null) }} width="max-w-3xl">
        <ModalHeader title={selectedConv?.convTitle || 'Conversation'}
          subtitle={selectedConv ? formatDate(selectedConv.createdOn) : undefined}
          onClose={() => { setShowConvModal(false); setSelectedConv(null) }} />
        {convLoading ? (
          <div className="flex items-center justify-center py-16"><Loader2 className="h-5 w-5 animate-spin text-muted-foreground" /></div>
        ) : selectedConv ? (
          <>
            {/* Sender info */}
            <div className="px-6 py-4 bg-muted/30 border-b border-border flex items-center gap-3.5">
              <Avatar name={selectedConv.senderName || 'NA'} size="md"
                className={selectedConv.isIncoming ? 'bg-blue-600' : 'bg-emerald-600'} />
              <div className="flex-1">
                <div className="flex items-center gap-2">
                  <span className="text-[13px] font-medium text-foreground">{selectedConv.senderName || 'Unknown Sender'}</span>
                  <Badge variant={selectedConv.isIncoming ? 'info' : 'success'} className="text-[10px]">
                    {selectedConv.isIncoming ? 'Incoming' : 'Outgoing'}
                  </Badge>
                </div>
                <p className="text-[11px] text-muted-foreground">{selectedConv.senderEmail || selectedConv.receivedEmailId || ''}</p>
              </div>
            </div>
            {/* Recipients (To / Cc) */}
            {(selectedConv.convTo || selectedConv.convCc) && (
              <div className="px-6 py-2.5 border-b border-border text-[11.5px] text-muted-foreground space-y-0.5">
                {selectedConv.convTo && <div><span className="font-medium text-foreground/70">To:</span> {selectedConv.convTo}</div>}
                {selectedConv.convCc && <div><span className="font-medium text-foreground/70">Cc:</span> {selectedConv.convCc}</div>}
              </div>
            )}
            {/* Body */}
            <div className="px-6 py-5 text-[13px] leading-relaxed text-foreground/80 min-h-[150px] max-h-[400px] overflow-auto prose prose-sm max-w-none dark:prose-invert"
              dangerouslySetInnerHTML={{ __html: sanitize(selectedConv.convBody || '') }} />
            {/* Attachments */}
            <div className="px-6 py-4 border-t border-border bg-muted/30">
              <p className="text-[12px] font-semibold text-foreground mb-2 flex items-center gap-1.5">
                <Paperclip className="h-3.5 w-3.5" /> Attachments ({convAttachments.length})
              </p>
              {convAttLoading ? (
                <div className="flex items-center gap-2 text-[12px] text-muted-foreground"><Loader2 className="h-3 w-3 animate-spin" /> Loading...</div>
              ) : convAttachments.length > 0 ? (
                <div className="flex flex-wrap gap-2">
                  {convAttachments.map((a, i) => {
                    const ft = getFileType(a.attachmentName)
                    return (
                      <button key={i} type="button"
                        onClick={() => downloadAuthenticated(`/workorders/attachments/download?path=${encodeURIComponent(a.attachmentPath)}`, a.attachmentName)}
                        className="flex items-center gap-2 rounded-md border border-border px-3 py-2 hover:bg-accent/10 transition-colors text-left cursor-pointer min-w-[160px]">
                        <div className={cn('h-8 w-8 rounded flex items-center justify-center shrink-0', ft.bg)}>
                          <span className={cn('text-[9px] font-extrabold', ft.color)}>{ft.label}</span>
                        </div>
                        <div className="min-w-0">
                          <p className="text-[11px] font-medium text-foreground truncate max-w-[140px]">{a.attachmentName}</p>
                          {a.attachmentSize && <p className="text-[10px] text-muted-foreground">{a.attachmentSize}</p>}
                        </div>
                      </button>
                    )
                  })}
                </div>
              ) : (
                <p className="text-[12px] text-muted-foreground">No attachments</p>
              )}
            </div>
            {/* Footer */}
            <div className="flex items-center justify-between px-6 py-4 border-t border-border shrink-0">
              <div>
                {selectedConv.isIncoming && canSendEmail && (
                  <Button size="sm" onClick={openReplyModal}><Send className="h-3.5 w-3.5 mr-1.5" /> Reply</Button>
                )}
              </div>
              <Button variant="outline" size="sm" onClick={() => { setShowConvModal(false); setSelectedConv(null) }}>Close</Button>
            </div>
          </>
        ) : (
          <div className="py-12 text-center text-[13px] text-muted-foreground italic">No conversation data</div>
        )}
      </Modal>

      {/* 9. Reply Compose Modal */}
      {showReplyModal && (
        <ConversationReplyModal
          workOrderId={ticket.workOrderId}
          mode={composeMode}
          subtitle={`Ticket ${formatTicketId(ticket.workOrderId)}`}
          defaultTo={replyTo}
          defaultSubject={replySubject}
          lockSubject
          requesterEmail={requesterViewOnly() ? undefined : ticket.requesterEmail}
          lockedCc={requesterViewOnly() && ticket.technicianEmail ? [ticket.technicianEmail] : undefined}
          onSent={loadConversations}
          onClose={() => setShowReplyModal(false)}
        />
      )}
    </div>
  )
}

export default TicketDetailPage
