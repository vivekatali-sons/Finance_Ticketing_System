import { useDarkMode } from '@/hooks/useDarkMode'
import { useBodyScrollLock } from '@/hooks/useBodyScrollLock'
import { useState, useEffect, useCallback } from 'react'
import { useParams, useNavigate } from 'react-router'
import {
  ArrowLeft, Clock, User, FileText, Loader2,
  History, CheckCircle2, XCircle, X, Paperclip, Send, RefreshCw, ArrowRightLeft,
  PauseCircle, Download, Info, Plus, Trash2, AlertTriangle, Mail,
} from 'lucide-react'
import { Button } from '@/components/ui/button'
import { Card } from '@/components/ui/card'
import { Avatar } from '@/components/ui/avatar'
import { Badge } from '@/components/ui/badge'
import { Input } from '@/components/ui/input'
import { Textarea } from '@/components/ui/textarea'
import { Select } from '@/components/ui/select'
import { cn } from '@/lib/utils'
import { useToast } from '@/components/ui/toast'
import { useAuth } from '@/context/AuthContext'
import { apiUrl, downloadAuthenticated } from '@/services/api'
import { TicketTasksSection } from '@/components/TicketTasksSection'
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
  technicianName: string | null; technicianEmail: string | null
  requesterName: string; requesterEmail: string; requesterPhone: string | null
  requesterDepartment: string | null; requesterLocation: string | null
  slaName: string | null; siteName: string | null
  createdDate: string; dueDate: string | null; resolvedDate: string | null; closedDate: string | null
  isOverdue: boolean
  onHoldReason: string | null; cancelledReason: string | null
}

interface HistoryEntry {
  id: number; fieldName: string; oldValue: string | null; newValue: string | null
  changedByUserId: string; changedByUserName: string; changedDateTime: string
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
interface SLAPreview { slaName: string; resolutionDays: number; resolutionHours: number }
interface UserItem { userId: number; fullName: string; email: string; isActive: boolean }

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
  const { user } = useAuth()
  const isDark = useDarkMode()
  const isAdmin = user?.role === 'Admin'

  const authHeaders: Record<string, string> = { Authorization: `Bearer ${localStorage.getItem('token')}` }
  const jsonHeaders = { ...authHeaders, 'Content-Type': 'application/json' }

  // Core data
  const [ticket, setTicket] = useState<TicketDetail | null>(null)
  const [loading, setLoading] = useState(true)
  const [statuses, setStatuses] = useState<LookupItem[]>([])
  const [conversations, setConversations] = useState<ConversationListItem[]>([])
  const [attachments, setAttachments] = useState<Attachment[]>([])
  const [approvalSummary, setApprovalSummary] = useState<ApprovalSummary | null>(null)
  const [history, setHistory] = useState<HistoryEntry[]>([])
  const [onHoldHistory, setOnHoldHistory] = useState<OnHoldEntry[]>([])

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
  const [categories, setCategories] = useState<LookupItem[]>([])
  const [selectedCategoryId, setSelectedCategoryId] = useState('')
  const [categorySla, setCategorySla] = useState<SLAPreview | null>(null)
  const [categorySlaLoading, setCategorySlaLoading] = useState(false)
  const [categorySubmitting, setCategorySubmitting] = useState(false)

  // Resolution form
  const [resolutionText, setResolutionText] = useState('')
  const [resolutionSubmitting, setResolutionSubmitting] = useState(false)

  // Approval send form
  const [allUsers, setAllUsers] = useState<{ id: number; name: string; email: string }[]>([])
  const [usersLoading, setUsersLoading] = useState(false)
  const [approvalRecipients, setApprovalRecipients] = useState<{ uid: string; email: string; sequence: number }[]>([])
  const [approvalReason, setApprovalReason] = useState('')
  const [approvalEmailBody, setApprovalEmailBody] = useState('')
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
  const [replyCc, setReplyCc] = useState('')
  const [replySubject, setReplySubject] = useState('')
  const [replyBody, setReplyBody] = useState('')
  const [replyFiles, setReplyFiles] = useState<File[]>([])
  const [replySubmitting, setReplySubmitting] = useState(false)

  // Pagination for history modals
  const [histPage, setHistPage] = useState(1)
  const [holdPage, setHoldPage] = useState(1)
  const PAGE_SIZE = 10

  /* ============================== Data Loading ============================== */

  const loadTicket = useCallback(() => {
    fetch(apiUrl(`/workorders/${id}`), { headers: authHeaders }).then(r => r.json())
      .then(res => {
        if (res.data) {
          const d = res.data
          d.technicianName = d.technician?.name || d.technicianName || null
          d.technicianEmail = d.technician?.email || d.technicianEmail || null
          d.requesterName = d.requester?.name || d.requesterName || null
          d.requesterEmail = d.requester?.email || d.requesterEmail || null
          d.requesterDepartment = d.requester?.department || d.requesterDepartment || null
          d.requesterPhone = d.requester?.phone || d.requesterPhone || null
          d.requesterLocation = d.requester?.location || d.requesterLocation || null
          d.categoryId = d.categoryId || d.category?.id || 0
          if (d.statusName === 'Assigned' && !d.technicianName) d.statusName = 'Unassigned'
          setTicket(d)
        }
      }).catch(() => {}).finally(() => setLoading(false))
  }, [id])

  const loadConversations = useCallback(() => {
    fetch(apiUrl(`/workorders/${id}/conversations`), { headers: authHeaders }).then(r => r.json())
      .then(res => { if (res.data) setConversations(res.data) }).catch(() => {})
  }, [id])

  const loadAttachments = useCallback(() => {
    fetch(apiUrl(`/workorders/${id}/attachments`), { headers: authHeaders }).then(r => r.json())
      .then(res => { if (res.data) setAttachments(res.data) }).catch(() => {})
  }, [id])

  const loadApprovals = useCallback(() => {
    fetch(apiUrl(`/approvals/workorder/${id}`), { headers: authHeaders }).then(r => r.json())
      .then(res => { if (res.data) setApprovalSummary(res.data) }).catch(() => {})
  }, [id])

  const loadStatuses = useCallback(() => {
    fetch(apiUrl('/lookup/statuses/active'), { headers: authHeaders }).then(r => r.json())
      .then(res => { if (res.data) setStatuses(res.data) }).catch(() => {})
  }, [])

  useEffect(() => {
    setLoading(true)
    loadTicket()
    loadConversations()
    loadAttachments()
    loadApprovals()
    loadStatuses()
    fetch(apiUrl(`/workorders/${id}/history`), { headers: authHeaders }).then(r => r.json())
      .then(res => { if (res.data) setHistory(res.data) }).catch(() => {})
    fetch(apiUrl(`/workorders/${id}/onhold-history`), { headers: authHeaders }).then(r => r.json())
      .then(res => { if (res.data) setOnHoldHistory(res.data) }).catch(() => {})
  }, [id])

  const reloadAll = () => { loadTicket(); loadConversations(); loadAttachments(); loadApprovals() }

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

      const body: Record<string, unknown> = { statusId: Number(selectedStatusId) }
      if (needsResolution()) body.resolution = statusResolution
      if (isOnHold && combined) body.onHoldReason = combined
      if (isCancelled && combined) body.cancelledReason = combined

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

  const openCategoryModal = async () => {
    if (categories.length === 0) {
      try {
        const res = await fetch(apiUrl('/lookup/categories'), { headers: authHeaders })
        const data = await res.json()
        if (data.data) setCategories(data.data)
      } catch { toast.error('Failed to load categories'); return }
    }
    setSelectedCategoryId('')
    setCategorySla(null)
    setShowCategoryModal(true)
  }

  const handleCategorySelect = async (val: string) => {
    setSelectedCategoryId(val)
    setCategorySla(null)
    if (Number(val) !== ticket?.categoryId) {
      setCategorySlaLoading(true)
      try {
        const res = await fetch(apiUrl(`/sla/category/${val}`), { headers: authHeaders })
        const data = await res.json()
        if (data.success && data.data) setCategorySla(data.data)
      } catch {} finally { setCategorySlaLoading(false) }
    }
  }

  const handleCategorySubmit = async () => {
    if (!selectedCategoryId || !ticket) return
    if (Number(selectedCategoryId) === ticket.categoryId) { setShowCategoryModal(false); return }
    setCategorySubmitting(true)
    try {
      await fetch(apiUrl(`/workorders/${id}`), {
        method: 'POST', headers: jsonHeaders,
        body: JSON.stringify({ categoryId: Number(selectedCategoryId) }),
      })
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
    setResolutionSubmitting(true)
    try {
      const res = await fetch(apiUrl(`/workorders/${id}/status`), {
        method: 'POST', headers: jsonHeaders,
        body: JSON.stringify({ statusId: ticket!.statusId, resolution: resolutionText }),
      })
      const data = await res.json()
      if (res.ok && data.success !== false) {
        toast.success('Resolution saved successfully')
        setShowResolutionModal(false)
        reloadAll()
      } else { toast.error(data.message || 'Failed to save resolution') }
    } catch (e: any) { toast.error(e.message || 'Failed to save resolution') }
    finally { setResolutionSubmitting(false) }
  }

  /* ============================== Approval Send ============================== */

  const openApprovalModal = async () => {
    setApprovalRecipients([{ uid: Date.now().toString(), email: '', sequence: 1 }])
    setApprovalReason('')
    setApprovalEmailBody('')
    setShowApprovalModal(true)
    if (allUsers.length === 0) {
      setUsersLoading(true)
      try {
        const res = await fetch(apiUrl('/users?page=1&pageSize=200'), { headers: authHeaders })
        const data = await res.json()
        const items = data.data?.items || data.data || []
        setAllUsers(items.filter((u: UserItem) => u.isActive !== false).map((u: UserItem) => ({
          id: u.userId, name: u.fullName, email: u.email,
        })))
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
    const seqs = valid.map(r => r.sequence)
    if (new Set(seqs).size !== seqs.length) { toast.info('Each recipient must have a unique stage'); return }

    setApprovalSubmitting(true)
    try {
      const approvers = valid.map(item => {
        const u = allUsers.find(u => u.email === item.email)
        return { approverId: 0, approverEmail: item.email, approverName: u?.name || '', sequence: item.sequence }
      }).sort((a, b) => a.sequence - b.sequence)

      const res = await fetch(apiUrl('/approvals'), {
        method: 'POST', headers: jsonHeaders,
        body: JSON.stringify({
          workOrderId: Number(id), approvers,
          emailSubject: `Approval Request - Ticket #${id}`,
          emailBody: approvalEmailBody || undefined,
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
        loadTicket()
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
      const res = await fetch(apiUrl(`/workorders/${id}/attachments?conversationId=${convId}`), { headers: authHeaders })
      const data = await res.json()
      if (data.data) setConvAttachments(data.data)
    } catch {} finally { setConvAttLoading(false) }
  }

  /* ============================== Reply ============================== */

  const openReplyModal = () => {
    if (!selectedConv) return
    const subj = selectedConv.convTitle?.startsWith('Re:') ? selectedConv.convTitle : `Re: ${selectedConv.convTitle || ''}`
    setReplyTo(selectedConv.senderEmail || selectedConv.receivedEmailId || '')
    setReplyCc('')
    setReplySubject(subj)
    setReplyBody('')
    setReplyFiles([])
    setShowConvModal(false)
    setShowReplyModal(true)
  }

  const handleReplySubmit = async () => {
    if (!replyTo.trim() || !replySubject.trim() || !replyBody.trim()) {
      toast.info('Please fill in all required fields'); return
    }
    setReplySubmitting(true)
    try {
      const fd = new FormData()
      fd.append('workOrderId', String(ticket!.workOrderId))
      fd.append('to', replyTo)
      if (replyCc) fd.append('cc', replyCc)
      fd.append('subject', replySubject)
      fd.append('body', replyBody)
      replyFiles.forEach(f => fd.append('attachments', f))

      const res = await fetch(apiUrl('/conversations/reply'), { method: 'POST', headers: authHeaders, body: fd })
      const data = await res.json()
      if (res.ok && data.success !== false) {
        toast.success('Reply sent successfully')
        setShowReplyModal(false)
        loadConversations()
      } else { toast.error(data.message || 'Failed to send reply') }
    } catch (e: any) { toast.error(e.message || 'Failed to send reply') }
    finally { setReplySubmitting(false) }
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
    if (!ticket) return []
    const currentName = ticket.statusName.toLowerCase()
    const isOnHold = currentName.includes('hold')
    return statuses.filter(s => {
      if (s.id === ticket.statusId) return false
      if (!isOnHold) return true
      const n = s.name.toLowerCase()
      return n.includes('progress') || n.includes('cancel')
    })
  }

  /* ============================== Render ============================== */

  if (loading) return (
    <div className="flex items-center justify-center py-24">
      <Loader2 className="h-6 w-6 animate-spin text-muted-foreground" />
    </div>
  )

  if (!ticket) return (
    <div className="text-center py-24">
      <h2 className="text-lg font-semibold text-foreground">Ticket not found</h2>
      <Button variant="outline" onClick={() => navigate('/tickets')} className="mt-4">Back to Tickets</Button>
    </div>
  )

  return (
    <div className="max-w-[1400px] mx-auto">
      {/* ==================== HERO HEADER ==================== */}
      <div className={cn(
        'rounded-xl p-6 sm:p-7 mb-6 relative overflow-hidden',
        isDark ? 'bg-slate-900' : 'bg-gradient-to-br from-slate-800 to-slate-900'
      )}>
        <div className="absolute -top-10 -right-10 w-48 h-48 rounded-full bg-blue-500/10" />
        <div className="absolute top-5 right-8 w-28 h-28 rounded-full bg-blue-500/5" />

        {/* Top row: Back + Actions */}
        <div className="flex justify-between items-center mb-5 relative z-10">
          <button onClick={() => navigate('/tickets')}
            className="flex items-center gap-2 text-white/70 hover:text-white text-[13px] rounded-md border border-white/15 px-3 py-1.5 transition-colors cursor-pointer">
            <ArrowLeft className="h-3.5 w-3.5" /> Back to Tickets
          </button>
          <div className="flex gap-2">
            {isAdmin && (
              <Button variant="ghost" size="sm" onClick={openCategoryModal}
                className="text-white border border-white/20 bg-white/10 hover:bg-white/20 text-[12px] h-8">
                <ArrowRightLeft className="h-3.5 w-3.5 mr-1.5" /> Change Category
              </Button>
            )}
            {isAdmin && (
              <Button variant="ghost" size="sm" onClick={() => setShowStatusModal(true)}
                className="text-white border border-white/20 bg-white/10 hover:bg-white/20 text-[12px] h-8">
                <RefreshCw className="h-3.5 w-3.5 mr-1.5" /> Change Status
              </Button>
            )}
          </div>
        </div>

        {/* Ticket number + Title */}
        <div className="relative z-10 mb-4">
          <span className="text-blue-400 text-[13px] font-semibold tracking-wider uppercase block mb-1">
            Ticket #{ticket.workOrderId}
          </span>
          <h1 className="text-white text-xl sm:text-2xl font-bold leading-tight max-w-[70%]">{ticket.title}</h1>
        </div>

        {/* Badges + Meta */}
        <div className="flex items-center gap-3 flex-wrap relative z-10">
          <Badge variant={STATUS_VARIANT[ticket.statusName] || 'muted'} className="text-[12px] px-3 py-1">{ticket.statusName}</Badge>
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
        </div>
      </div>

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
          <Card key={item.label} className={cn('p-4', ticket.isOverdue && item.label === 'Due Date' && 'border-destructive/30 bg-destructive/5')}>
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
          { label: 'Category', value: ticket.categoryName },
          { label: 'Site', value: ticket.siteName || 'N/A' },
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
            <div className="px-5 py-3 border-b border-border bg-muted/30 rounded-t-xl">
              <h3 className="text-[14px] font-semibold text-foreground">Description</h3>
            </div>
            {ticket.description ? (
              <div className="p-5 border-l-[3px] border-blue-500 text-[13px] leading-relaxed text-foreground/80 max-h-[450px] overflow-auto prose prose-sm max-w-none dark:prose-invert"
                dangerouslySetInnerHTML={{ __html: sanitize(ticket.description) }} />
            ) : (
              <div className="p-5 text-center text-[13px] text-muted-foreground italic">No description provided</div>
            )}
          </Card>

          {/* Tasks delegated within this ticket */}
          <TicketTasksSection
            ticketId={ticket.workOrderId}
            defaultCategoryId={ticket.categoryId}
          />

          {/* Resolution */}
          {ticket.resolution && (
            <Card className="border-emerald-200 dark:border-emerald-800/50">
              <div className="px-5 py-3 border-b border-emerald-200 dark:border-emerald-800/50 bg-emerald-50 dark:bg-emerald-950/20 rounded-t-xl flex items-center gap-2">
                <CheckCircle2 className="h-4 w-4 text-emerald-600" />
                <h3 className="text-[14px] font-semibold text-emerald-800 dark:text-emerald-400">Resolution</h3>
              </div>
              <div className="p-5 border-l-[3px] border-emerald-500 text-[13px] leading-relaxed text-foreground/80 max-h-[350px] overflow-auto"
                dangerouslySetInnerHTML={{ __html: sanitize(ticket.resolution) }} />
            </Card>
          )}

          {/* On Hold Reason */}
          {ticket.onHoldReason && (
            <Card className="border-amber-200 dark:border-amber-800/50">
              <div className="px-5 py-3 border-b border-amber-200 dark:border-amber-800/50 bg-amber-50 dark:bg-amber-950/20 rounded-t-xl flex items-center gap-2">
                <PauseCircle className="h-4 w-4 text-amber-600" />
                <h3 className="text-[14px] font-semibold text-amber-800 dark:text-amber-400">On Hold Reason</h3>
              </div>
              <div className="p-5 border-l-[3px] border-amber-500 text-[13px] leading-relaxed text-foreground/80 max-h-[300px] overflow-auto"
                dangerouslySetInnerHTML={{ __html: sanitize(ticket.onHoldReason) }} />
            </Card>
          )}

          {/* Cancelled Reason */}
          {ticket.cancelledReason && (
            <Card className="border-red-200 dark:border-red-800/50">
              <div className="px-5 py-3 border-b border-red-200 dark:border-red-800/50 bg-red-50 dark:bg-red-950/20 rounded-t-xl flex items-center gap-2">
                <XCircle className="h-4 w-4 text-red-600" />
                <h3 className="text-[14px] font-semibold text-red-800 dark:text-red-400">Cancelled Reason</h3>
              </div>
              <div className="p-5 border-l-[3px] border-red-500 text-[13px] leading-relaxed text-foreground/80 max-h-[300px] overflow-auto"
                dangerouslySetInnerHTML={{ __html: sanitize(ticket.cancelledReason) }} />
            </Card>
          )}

          {/* Attachments */}
          <Card>
            <div className="px-5 py-3 border-b border-border bg-muted/30 rounded-t-xl flex items-center gap-2">
              <Paperclip className="h-4 w-4 text-blue-500" />
              <h3 className="text-[14px] font-semibold text-foreground">Attachments</h3>
              <span className="text-[11px] text-muted-foreground bg-muted rounded-full px-2 py-0.5">{attachments.length}</span>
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
                          sub: [h.oldValue, h.newValue].filter(Boolean).join(' → ') || (h.changedByUserName ? `by ${h.changedByUserName}` : undefined),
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
                        // Generic catch-all for any other tracked field
                        events.push({
                          label: h.fieldName,
                          sub: [h.oldValue, h.newValue].filter(Boolean).join(' → ') || (h.changedByUserName ? `by ${h.changedByUserName}` : undefined),
                          date: h.changedDateTime,
                          dot: 'bg-slate-400', ring: 'ring-slate-100 dark:ring-slate-800',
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
                        <div className={isLast ? '' : 'pb-4'}>
                          <p className="text-[11px] text-muted-foreground">{e.label}{e.sub ? ` · ${e.sub}` : ''}</p>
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
              {isAdmin && (
                <Button variant="outline" className="w-full justify-start text-[12px] h-9 gap-2" onClick={openResolutionModal}>
                  <FileText className="h-3.5 w-3.5" /> {ticket.resolution ? 'Edit Resolution' : 'Add Resolution'}
                </Button>
              )}
              {isAdmin && (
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
              ticket.resolution
                ? 'bg-gradient-to-r from-emerald-50 to-emerald-100/50 dark:from-emerald-950/30 dark:to-emerald-950/10'
                : 'bg-gradient-to-r from-amber-50 to-amber-100/50 dark:from-amber-950/30 dark:to-amber-950/10'
            )}>
              <div className={cn(
                'h-11 w-11 rounded-full flex items-center justify-center shrink-0',
                ticket.resolution ? 'bg-emerald-200 dark:bg-emerald-900' : 'bg-amber-200 dark:bg-amber-900'
              )}>
                {ticket.resolution
                  ? <CheckCircle2 className="h-5 w-5 text-emerald-600" />
                  : <Clock className="h-5 w-5 text-amber-600" />
                }
              </div>
              <div>
                <p className={cn('text-[13px] font-semibold', ticket.resolution ? 'text-emerald-800 dark:text-emerald-400' : 'text-amber-800 dark:text-amber-400')}>
                  {ticket.resolution ? 'Resolution Entered' : 'Resolution Pending'}
                </p>
                <p className={cn('text-[11px]', ticket.resolution ? 'text-emerald-600 dark:text-emerald-500' : 'text-amber-600 dark:text-amber-500')}>
                  {ticket.resolution ? 'Ready for approval or closure' : 'Add resolution before closing'}
                </p>
              </div>
            </div>
          </Card>
        </div>
      </div>

      {/* ==================== MODALS ==================== */}

      {/* 1. Status Change Modal */}
      <Modal open={showStatusModal} onClose={() => { setShowStatusModal(false); resetStatusForm() }} width="max-w-md">
        <ModalHeader title="Change Status" subtitle={`Currently: ${ticket.statusName}`} onClose={() => { setShowStatusModal(false); resetStatusForm() }} />
        <div className="p-6 space-y-4 overflow-y-auto max-h-[55vh]">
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
              <div>
                <label className="text-[11px] font-medium text-muted-foreground uppercase tracking-wider mb-1.5 block">Additional Information</label>
                <Textarea value={additionalInfo} onChange={e => setAdditionalInfo(e.target.value)} rows={3} placeholder="Optional details..." />
              </div>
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
          <Button size="sm" onClick={handleStatusSubmit} disabled={!selectedStatusId || statusSubmitting || (needsReason() && !selectedReasonId) || (needsResolution() && !statusResolution.trim())}>
            {statusSubmitting ? <Loader2 className="h-3.5 w-3.5 animate-spin mr-1" /> : null} Update Status
          </Button>
          <Button variant="outline" size="sm" onClick={() => { setShowStatusModal(false); resetStatusForm() }}>Cancel</Button>
        </div>
      </Modal>

      {/* 2. Category Change Modal */}
      <Modal open={showCategoryModal} onClose={() => setShowCategoryModal(false)} width="max-w-lg">
        <ModalHeader title="Change Category" onClose={() => setShowCategoryModal(false)} />
        <div className="p-6 space-y-4 overflow-y-auto max-h-[55vh]">
          <div className="flex items-center gap-2 p-3 rounded-lg bg-blue-50 dark:bg-blue-950/20 border border-blue-200 dark:border-blue-800/50 text-[12px] text-blue-700 dark:text-blue-400">
            <Info className="h-3.5 w-3.5 shrink-0" /> SLA and due date will update based on the new category.
          </div>
          <div>
            <label className="text-[11px] font-medium text-muted-foreground uppercase tracking-wider mb-1.5 block">Current Category</label>
            <div className="text-[13px] font-medium text-foreground p-2.5 rounded-lg bg-muted border border-border">{ticket.categoryName || 'Not set'}</div>
          </div>
          <div>
            <label className="text-[11px] font-medium text-muted-foreground uppercase tracking-wider mb-1.5 block">New Category</label>
            <Select value={selectedCategoryId} onChange={e => handleCategorySelect(e.target.value)}
              placeholder="Select a category..."
              options={categories.filter(c => c.id !== ticket.categoryId).map(c => ({ value: c.id, label: c.name }))} />
            <p className="text-[10px] text-muted-foreground mt-1">Selecting a new category will update the SLA timeline</p>
          </div>
          {categorySlaLoading && (
            <div className="flex items-center gap-2 text-[12px] text-muted-foreground py-1"><Loader2 className="h-3 w-3 animate-spin" /> Looking up SLA...</div>
          )}
          {categorySla && !categorySlaLoading && (
            <div className="flex items-center gap-2 p-3 rounded-lg bg-emerald-50 dark:bg-emerald-950/20 border border-emerald-200 dark:border-emerald-800/50 text-[12px] text-emerald-700 dark:text-emerald-400">
              <CheckCircle2 className="h-3.5 w-3.5 shrink-0" />
              <span>New SLA: <strong>{categorySla.slaName}</strong> - {categorySla.resolutionDays > 0 ? `${categorySla.resolutionDays}d ` : ''}{categorySla.resolutionHours > 0 ? `${categorySla.resolutionHours}h` : ''}</span>
            </div>
          )}
        </div>
        <div className="flex justify-end gap-2 px-6 py-4 border-t border-border shrink-0">
          <Button size="sm" onClick={handleCategorySubmit} disabled={!selectedCategoryId || categorySubmitting}>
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
              {approvalRecipients.map(item => (
                <div key={item.uid} className="grid grid-cols-[1fr_120px_40px] gap-2 items-center">
                  <select value={item.email} onChange={e => updateRecipient(item.uid, 'email', e.target.value)}
                    className="flex h-9 w-full rounded-lg border border-input bg-card px-3 py-1.5 text-[12px] focus:outline-none focus:border-gold focus:ring-2 focus:ring-gold/20 text-foreground">
                    <option value="">Select recipient...</option>
                    {(usersLoading ? [] : allUsers)
                      .filter(u => u.email === item.email || !approvalRecipients.some(r => r.uid !== item.uid && r.email === u.email))
                      .map(u => <option key={u.email} value={u.email}>{u.name} ({u.email})</option>)}
                  </select>
                  <select value={item.sequence} onChange={e => updateRecipient(item.uid, 'sequence', Number(e.target.value))}
                    className="flex h-9 w-full rounded-lg border border-input bg-card px-2 py-1.5 text-[12px] focus:outline-none focus:border-gold focus:ring-2 focus:ring-gold/20 text-foreground">
                    {[1,2,3,4,5,6,7,8,9,10].map(n => <option key={n} value={n}>Stage {n}</option>)}
                  </select>
                  <button onClick={() => removeRecipient(item.uid)}
                    className={cn('h-9 w-9 flex items-center justify-center rounded-lg transition-colors cursor-pointer',
                      approvalRecipients.length <= 1 ? 'text-muted-foreground/30' : 'text-muted-foreground hover:text-destructive hover:bg-destructive/10')}
                    disabled={approvalRecipients.length <= 1}>
                    <Trash2 className="h-3.5 w-3.5" />
                  </button>
                </div>
              ))}
              <p className="text-[10px] text-muted-foreground mt-2">Stage 1 receives the approval request first. After approval, Stage 2 is notified, and so on.</p>
            </div>
          </div>

          <div>
            <label className="text-[12px] font-medium text-foreground mb-1.5 block">Email Message</label>
            <Textarea value={approvalEmailBody} onChange={e => setApprovalEmailBody(e.target.value)} rows={5}
              placeholder="Enter your approval request message here..." />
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
                      <th className="text-left py-2 px-3 text-muted-foreground font-medium">Field Name</th>
                      <th className="text-left py-2 px-3 text-muted-foreground font-medium">Old Value</th>
                      <th className="text-left py-2 px-3 text-muted-foreground font-medium">New Value</th>
                      <th className="text-left py-2 px-3 text-muted-foreground font-medium">Updated By</th>
                      <th className="text-left py-2 px-3 text-muted-foreground font-medium">Updated On</th>
                    </tr>
                  </thead>
                  <tbody>
                    {history.slice((histPage - 1) * PAGE_SIZE, histPage * PAGE_SIZE).map(h => (
                      <tr key={h.id} className="border-b border-border/50 hover:bg-muted/30">
                        <td className="py-2 px-3 font-medium text-foreground">{h.fieldName}</td>
                        <td className="py-2 px-3 text-muted-foreground">{h.oldValue || '-'}</td>
                        <td className="py-2 px-3 text-foreground font-medium">{h.newValue || '-'}</td>
                        <td className="py-2 px-3 text-foreground">{h.changedByUserName || h.changedByUserId || '-'}</td>
                        <td className="py-2 px-3 text-muted-foreground">{formatDate(h.changedDateTime)}</td>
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
                {selectedConv.isIncoming && (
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
      <Modal open={showReplyModal} onClose={() => setShowReplyModal(false)} width="max-w-2xl">
        <ModalHeader title="Reply to Email" subtitle={`Ticket #${ticket.workOrderId}`} onClose={() => setShowReplyModal(false)} />
        <div className="p-6 space-y-4 overflow-y-auto max-h-[60vh]">
          <div className="grid grid-cols-2 gap-4">
            <div>
              <label className="text-[12px] font-medium text-foreground mb-1.5 block">To *</label>
              <Input value={replyTo} onChange={e => setReplyTo(e.target.value)} placeholder="recipient@example.com" />
            </div>
            <div>
              <label className="text-[12px] font-medium text-foreground mb-1.5 block">CC</label>
              <Input value={replyCc} onChange={e => setReplyCc(e.target.value)} placeholder="cc@example.com" />
            </div>
          </div>
          <div>
            <label className="text-[12px] font-medium text-foreground mb-1.5 block">Subject *</label>
            <Input value={replySubject} onChange={e => setReplySubject(e.target.value)} placeholder="Email subject" />
          </div>
          <div>
            <label className="text-[12px] font-medium text-foreground mb-1.5 block">Body *</label>
            <Textarea value={replyBody} onChange={e => setReplyBody(e.target.value)} rows={8} placeholder="Type your reply here..." />
          </div>
          <div>
            <label className="text-[12px] font-medium text-foreground mb-1.5 block">Attachments</label>
            <input type="file" multiple onChange={e => setReplyFiles(Array.from(e.target.files || []))}
              className="text-[12px] text-foreground file:mr-3 file:rounded-md file:border file:border-border file:bg-muted file:px-3 file:py-1.5 file:text-[11px] file:font-medium file:text-foreground file:cursor-pointer" />
            {replyFiles.length > 0 && (
              <p className="text-[11px] text-muted-foreground mt-1">{replyFiles.length} file(s) selected</p>
            )}
          </div>
        </div>
        <div className="flex justify-end gap-3 px-6 py-4 border-t border-border shrink-0">
          <Button variant="outline" onClick={() => setShowReplyModal(false)}>Cancel</Button>
          <Button onClick={handleReplySubmit} disabled={replySubmitting}>
            {replySubmitting ? <Loader2 className="h-3.5 w-3.5 animate-spin mr-1" /> : <Send className="h-3.5 w-3.5 mr-1" />} Send Reply
          </Button>
        </div>
      </Modal>
    </div>
  )
}

export default TicketDetailPage
