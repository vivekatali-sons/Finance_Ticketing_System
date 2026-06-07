import { useDarkMode } from '@/hooks/useDarkMode'
import { useBodyScrollLock } from '@/hooks/useBodyScrollLock'
import { useEffect, useState } from 'react'
import { useNavigate, useSearchParams } from 'react-router'
import {
  Search, Plus, ChevronLeft, ChevronRight, Ticket, UserPlus, X,
  Activity, PauseCircle, CheckCircle2, XCircle, BadgeCheck, UserCheck,
  CircleDashed, AlarmClock, Flag, Inbox, Eye, Download, RefreshCw,
  SlidersHorizontal, ChevronDown, Loader2, CalendarClock, Sunrise,
  CalendarRange, Timer,
} from 'lucide-react'
import { Button } from '@/components/ui/button'
import { Input } from '@/components/ui/input'
import { Card } from '@/components/ui/card'
import { Avatar } from '@/components/ui/avatar'
import { AnimatedNumber } from '@/components/ui/AnimatedNumber'
import { cn } from '@/lib/utils'
import { ticketService } from '@/services/ticketService'
import { api, apiUrl } from '@/services/api'
import { useToast } from '@/components/ui/toast'
import { useAuth } from '@/context/AuthContext'
import { formatDate as fmtDate } from '@/lib/datetime'
import type { WorkOrderListItem } from '@/types'

// Status pill config — icons + colours mirror the KPI cards above the table
// so a status badge is recognizable at a glance from the same legend.
const STATUS_CONFIG: Record<string, { icon: typeof CheckCircle2; text: string; bg: string; bgDark: string; border: string }> = {
  'In Progress': { icon: Activity,    text: '#0F766E', bg: '#F0FDFA', bgDark: 'rgba(15,118,110,0.12)', border: '#CCFBF1' },
  'On Hold':     { icon: PauseCircle, text: '#92400E', bg: '#FFFBEB', bgDark: 'rgba(146,64,14,0.12)',  border: '#FDE68A' },
  'Onhold':      { icon: PauseCircle, text: '#92400E', bg: '#FFFBEB', bgDark: 'rgba(146,64,14,0.12)',  border: '#FDE68A' },
  'Completed':   { icon: CheckCircle2,text: '#047857', bg: '#ECFDF5', bgDark: 'rgba(4,120,87,0.12)',   border: '#A7F3D0' },
  'Resolved':    { icon: BadgeCheck,  text: '#166534', bg: '#F0FDF4', bgDark: 'rgba(22,101,52,0.12)',  border: '#BBF7D0' },
  'Cancelled':   { icon: XCircle,     text: '#475569', bg: '#F8FAFC', bgDark: 'rgba(71,85,105,0.12)',  border: '#E2E8F0' },
  'Assigned':    { icon: UserCheck,   text: '#5B21B6', bg: '#F5F3FF', bgDark: 'rgba(91,33,182,0.12)',  border: '#DDD6FE' },
  'Unassigned':  { icon: CircleDashed,text: '#7C3AED', bg: '#F5F3FF', bgDark: 'rgba(124,58,237,0.12)', border: '#DDD6FE' },
}

// Normalize status: if DB says "Assigned" but no technician, show "Unassigned"
function normalizeStatus(statusName: string, technicianName: string | null | undefined): string {
  if (statusName === 'Assigned' && !technicianName) return 'Unassigned'
  return statusName
}

const PRIORITY_CONFIG: Record<string, { color: string; label: string }> = {
  'High': { color: '#EF4444', label: 'High' },
  '1. High': { color: '#EF4444', label: 'High' },
  'Medium': { color: '#F59E0B', label: 'Med' },
  '2. Medium': { color: '#F59E0B', label: 'Med' },
  'Normal': { color: '#22C55E', label: 'Norm' },
  '3. Normal': { color: '#22C55E', label: 'Norm' },
  'Low': { color: '#6B7280', label: 'Low' },
  '4. Low': { color: '#6B7280', label: 'Low' },
}

function cleanPriority(name: string) { return name?.replace(/^\d+\.\s*/, '') || name }

// Always render in Asia/Dubai (GST). Centralized helper handles the +04:00
// offset for backend strings without TZ markers (GETDATE() values).
function formatDate(date: string) {
  return fmtDate(date) || ''
}

const OPEN_STATUSES = ['In Progress', 'On Hold', 'Onhold', 'Assigned', 'Unassigned']

function isTicketOverdue(t: WorkOrderListItem): boolean {
  return t.isOverdue && OPEN_STATUSES.includes(t.statusName)
}

function dueLabel(dueDate: string | undefined, statusName: string, isOverdue: boolean) {
  if (!dueDate) return null
  const now = new Date()
  const due = new Date(dueDate)
  const diffDays = Math.ceil((due.getTime() - now.getTime()) / (1000 * 60 * 60 * 24))
  // Only show "Overdue" for open tickets
  if (isOverdue && OPEN_STATUSES.includes(statusName)) return { text: `Overdue ${Math.abs(diffDays)}d`, color: '#EF4444', urgent: true }
  if (diffDays <= 2 && diffDays >= 0 && OPEN_STATUSES.includes(statusName)) return { text: `Due in ${diffDays}d`, color: '#F59E0B', urgent: true }
  return { text: formatDate(dueDate), color: undefined, urgent: false }
}

// Build dynamic status tabs from loaded data

export function TicketListPage({ unassignedOnly = false }: { unassignedOnly?: boolean }) {
  const navigate = useNavigate()
  const [searchParams] = useSearchParams()
  const toast = useToast()
  const { lookups } = useAuth()
  const [tickets, setTickets] = useState<WorkOrderListItem[]>([])
  const [totalCount, setTotalCount] = useState(0)
  const [loading, setLoading] = useState(true)
  const [page, setPage] = useState(1)
  const [pageSize, setPageSize] = useState(20)
  const [search, setSearch] = useState('')
  // Debounced copy of `search` — the API call only refires after the user
  // stops typing for 300ms.
  const [debouncedSearch, setDebouncedSearch] = useState('')
  useEffect(() => {
    const id = setTimeout(() => { setDebouncedSearch(search); setPage(1) }, 300)
    return () => clearTimeout(id)
  }, [search])
  // Default status = "In Progress" for the bare /tickets visit. If the user
  // came in via a drilldown URL (Dashboard card click, email deep link, etc.),
  // respect that intent and show All so the numbers match what they clicked.
  const [activeTab, setActiveTab] = useState<string>(() => {
    if (unassignedOnly) return 'All'
    const p = new URLSearchParams(window.location.search)
    const hasDrilldown = p.has('createdDateFrom') || p.has('createdDateTo')
      || p.has('overdue') || p.has('pendingOnly') || p.has('statusId')
      || p.has('priorityId') || p.has('categoryId') || p.has('technicianId')
      || p.has('slaBreached') || p.has('unassignedOnly')
    return hasDrilldown ? 'All' : 'In Progress'
  })
  const [activeCard, setActiveCard] = useState<string | null>(() => {
    const params = new URLSearchParams(window.location.search)
    if (params.get('overdue') === 'true' && !params.get('priorityId')) return 'overdue'
    if (params.get('pendingOnly') === 'true' && !params.get('priorityId') && !params.get('statusId')) return 'open'
    if (params.get('statusId') === '2' && !params.get('priorityId')) return 'onHold'
    if (params.get('unassignedOnly') === 'true') return 'unassigned'
    return null
  })
  const [showFilters, setShowFilters] = useState<boolean>(false)
  const [hoveredRow, setHoveredRow] = useState<number | null>(null)
  const [activePriority, setActivePriority] = useState<string>('')
  const [activeCategory, setActiveCategory] = useState<string>('')
  const [activeAssignee, setActiveAssignee] = useState<string>('')
  // Default From = Jan 1 of the current year so the first paint is scoped to
  // this year only — matches the Dashboard KPI year window AND keeps the
  // Unassigned page's list and KPI cards in sync (both year-scoped, no
  // mismatch between "Total Unassigned 3" card and a 15-row table).
  // Drilldown URLs override this via the useEffect that reads URL params.
  const [dateFrom, setDateFrom] = useState<string>(() => {
    const p = new URLSearchParams(window.location.search)
    if (p.get('createdDateFrom')) return ''
    return `${new Date().getFullYear()}-01-01`
  })
  const [dateTo, setDateTo] = useState<string>('')
  const [sortField, setSortField] = useState<string>('')
  const [sortDir, setSortDir] = useState<'asc' | 'desc'>('asc')

  // Assign modal state
  const [assignTicket, setAssignTicket] = useState<WorkOrderListItem | null>(null)
  const [assignToId, setAssignToId] = useState<string>('')
  const [assigning, setAssigning] = useState(false)
  const [technicianOptions, setTechnicianOptions] = useState<{ technicianId: number; name: string }[]>([])
  useBodyScrollLock(!!assignTicket)

  useEffect(() => {
    if (unassignedOnly) {
      api.get<any>('/lookup/technicians').then(res => {
        const list = res.data || res || []
        setTechnicianOptions(Array.isArray(list) ? list.map((t: any) => ({ technicianId: t.technicianId, name: t.name || t.technicianName })) : [])
      }).catch(() => {})
    }
  }, [unassignedOnly])

  const refreshList = () => {
    setLoading(true)
    ticketService.list({ page, pageSize, unassignedOnly: unassignedOnly || urlUnassignedOnly === 'true' || undefined })
      .then(res => { if (res.data) { setTickets(res.data.items.map((t: any) => ({ ...t, statusName: normalizeStatus(t.statusName, t.technicianName) }))); setTotalCount(res.data.totalCount) } })
      .finally(() => setLoading(false))
  }

  const handleAssign = async () => {
    if (!assignTicket || !assignToId) return
    const selectedName = technicianOptions.find(t => String(t.technicianId) === assignToId)?.name || 'consultant'
    setAssigning(true)
    try {
      await fetch(apiUrl(`/workorders/${assignTicket.workOrderId}/assign`), {
        method: 'POST',
        headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${localStorage.getItem('token')}` },
        body: JSON.stringify({ technicianId: Number(assignToId) }),
      })
      toast.success(`Ticket #${assignTicket.workOrderId} assigned to ${selectedName}`)
      setAssignTicket(null)
      setAssignToId('')
      refreshList()
    } catch {
      toast.error('Failed to assign ticket. Please try again.')
    } finally {
      setAssigning(false)
    }
  }

  const handleSort = (field: string) => {
    if (sortField === field) setSortDir(d => d === 'asc' ? 'desc' : 'asc')
    else { setSortField(field); setSortDir('asc') }
  }

  const handleExport = () => {
    const headers = ['#', 'Ticket ID', 'Title', 'Requester', 'Status', 'Priority', 'Category', 'Assigned To', 'Created', 'Due Date']
    const rows = filteredTickets.map((t, i) => [
      i + 1, t.workOrderId, t.title, t.requesterName, t.statusName,
      cleanPriority(t.priorityName), t.categoryName, t.technicianName || 'Unassigned',
      formatDate(t.createdDate), t.dueDate ? formatDate(t.dueDate) : ''
    ])
    const csv = [headers, ...rows].map(r => r.map(c => `"${String(c).replace(/"/g, '""')}"`).join(',')).join('\n')
    const blob = new Blob([csv], { type: 'text/csv' })
    const url = URL.createObjectURL(blob)
    const a = document.createElement('a')
    a.href = url; a.download = `tickets_${new Date().toISOString().split('T')[0]}.csv`
    a.click(); URL.revokeObjectURL(url)
  }

  // Read drill-down params from URL
  const urlStatusId = searchParams.get('statusId')
  const urlPriorityId = searchParams.get('priorityId')
  const urlCategoryId = searchParams.get('categoryId')
  const urlCategoryName = searchParams.get('categoryName')
  const urlTechnicianId = searchParams.get('technicianId')
  const urlTechnicianName = searchParams.get('technicianName')
  const urlOverdue = searchParams.get('overdue')
  const urlSlaBreached = searchParams.get('slaBreached')
  const urlPendingOnly = searchParams.get('pendingOnly')
  const urlUnassignedOnly = searchParams.get('unassignedOnly')
  const urlCreatedDateFrom = searchParams.get('createdDateFrom')
  const urlCreatedDateTo = searchParams.get('createdDateTo')

  const isDark = useDarkMode()

  // Map activeTab string → STATUSID. Single source of truth so we never embed
  // status IDs in JSX. Backend SP filters before pagination, so @TotalCount
  // reflects the picked status (no more "20 / 3269" when user wants In Progress).
  const STATUS_NAME_TO_ID: Record<string, number> = {
    'In Progress': 1, 'Onhold': 2, 'On Hold': 2, 'Completed': 3,
    'Resolved': 4, 'Assigned': 301, 'Cancelled': 602,
  }
  const tabStatusId = activeTab !== 'All' ? STATUS_NAME_TO_ID[activeTab] : undefined

  // Effective filters — merge URL drilldowns (single-shot) with local
  // dropdown / date / card state. Resolve dropdown name selections to IDs
  // from the cached master lookups so the backend SP filters server-side.
  const dropdownPriorityId   = activePriority ? lookups?.priorities.find(p => p.name === activePriority)?.id : undefined
  const dropdownCategoryId   = activeCategory ? lookups?.categories.find(c => c.name === activeCategory)?.id : undefined
  const dropdownTechnicianId = activeAssignee ? lookups?.technicians.find(t => t.name === activeAssignee)?.id : undefined

  const effectiveStatusId   = urlStatusId ? Number(urlStatusId) : tabStatusId
  const effectivePriorityId = urlPriorityId ? Number(urlPriorityId)
                            : dropdownPriorityId
                            ?? (activeCard === 'highPriority' ? 1 : undefined)
  const effectiveCategoryId   = urlCategoryId ? Number(urlCategoryId) : dropdownCategoryId
  const effectiveTechnicianId = urlTechnicianId ? Number(urlTechnicianId) : dropdownTechnicianId
  const effectiveOverdue      = urlOverdue === 'true' || activeCard === 'overdue' || undefined
  const effectivePendingOnly  = urlPendingOnly === 'true' || activeCard === 'open' || undefined
  const effectiveDateFrom     = urlCreatedDateFrom || dateFrom || undefined
  const effectiveDateTo       = urlCreatedDateTo   || dateTo   || undefined

  useEffect(() => {
    setLoading(true)
    ticketService.list({
      page, pageSize,
      unassignedOnly: unassignedOnly || urlUnassignedOnly === 'true' || undefined,
      searchTerm: debouncedSearch || undefined,
      statusId: effectiveStatusId,
      priorityId: effectivePriorityId,
      categoryId: effectiveCategoryId,
      technicianId: effectiveTechnicianId,
      overdue: effectiveOverdue,
      slaBreached: urlSlaBreached === 'true' || undefined,
      pendingOnly: effectivePendingOnly,
      createdDateFrom: effectiveDateFrom,
      createdDateTo: effectiveDateTo,
    })
      .then(res => {
        if (res.data) {
          setTickets(res.data.items.map((t: any) => ({ ...t, statusName: normalizeStatus(t.statusName, t.technicianName) })))
          setTotalCount(res.data.totalCount)
          // Auto-activate filters from URL by matching actual ticket data
          const params = new URLSearchParams(window.location.search)
          const sid = params.get('statusId')
          if (sid && res.data.items.length > 0) {
            const match = res.data.items.find((t: any) => String(t.statusId) === sid)
            if (match) setActiveTab(match.statusName)
          }
          const pid = params.get('priorityId')
          if (pid && res.data.items.length > 0) {
            const match = res.data.items.find((t: any) => String(t.priorityId) === pid)
            if (match) setActivePriority(match.priorityName)
          }
          const cid = params.get('categoryId')
          if (cid && res.data.items.length > 0) {
            setActiveCategory(res.data.items[0].categoryName)
          }
          const tid = params.get('technicianId')
          if (tid && res.data.items.length > 0) {
            const match = res.data.items.find((t: any) => t.technicianName)
            if (match?.technicianName) setActiveAssignee(match.technicianName)
          }
          if (params.get('createdDateFrom')) setDateFrom(params.get('createdDateFrom')!)
          if (params.get('createdDateTo')) setDateTo(params.get('createdDateTo')!)
        }
      })
      .catch(() => {})
      .finally(() => setLoading(false))
  }, [page, pageSize, debouncedSearch, unassignedOnly, urlUnassignedOnly, urlStatusId, urlPriorityId, urlCategoryId, urlTechnicianId, urlOverdue, urlSlaBreached, urlPendingOnly, urlCreatedDateFrom, urlCreatedDateTo, activeTab, dateFrom, dateTo, activeCard, activePriority, activeCategory, activeAssignee])

  // Client-side filters: tab + card only (URL params are handled by the API)
  let filteredTickets = activeTab === 'All' ? tickets : tickets.filter(t => t.statusName === activeTab)
  // Card filters only apply when NO URL drill-down is active (to avoid double filtering)
  const hasUrlDrilldown = urlOverdue || urlSlaBreached || urlPendingOnly || urlStatusId || urlCategoryName || urlTechnicianName || urlCreatedDateFrom || urlCreatedDateTo
  if (!hasUrlDrilldown) {
    if (activeCard === 'open') filteredTickets = filteredTickets.filter(t => OPEN_STATUSES.includes(t.statusName))
    if (activeCard === 'onHold') filteredTickets = filteredTickets.filter(t => t.statusName === 'On Hold' || t.statusName === 'Onhold')
    if (activeCard === 'onHold') filteredTickets = filteredTickets.filter(t => t.statusName === 'On Hold' || t.statusName === 'Onhold')
    if (activeCard === 'unassigned') filteredTickets = filteredTickets.filter(t => !t.technicianName && OPEN_STATUSES.includes(t.statusName))
    if (activeCard === 'overdue') filteredTickets = filteredTickets.filter(isTicketOverdue)
    if (activeCard === 'highPriority') filteredTickets = filteredTickets.filter(t => t.priorityName === 'High' || t.priorityName === '1. High')
    if (activeCard === 'today') {
      const todayStr = new Date().toISOString().slice(0, 10)
      filteredTickets = filteredTickets.filter(t => t.createdDate?.slice(0, 10) === todayStr)
    }
    if (activeCard === 'thisWeek') {
      const weekAgo = Date.now() - 7 * 24 * 60 * 60 * 1000
      filteredTickets = filteredTickets.filter(t => new Date(t.createdDate).getTime() >= weekAgo)
    }
    if (activeCard === 'olderThan24h') filteredTickets = filteredTickets.filter(t => Date.now() - new Date(t.createdDate).getTime() > 24 * 60 * 60 * 1000)
  }

  // KPI counts come from /dashboard/summary SP — single source of truth.
  // Filters (date range, technician) flow through to the SP so cards reflect
  // exactly what the table shows. Unassigned-mode also pulls the SP so its
  // KPI cards (High Priority, New Today, This Week, Waiting > 24h) come from
  // the dedicated Unassigned* fields, not frontend math.
  const [summaryData, setSummaryData] = useState<any>(null)
  useEffect(() => {
    const params = new URLSearchParams()
    if (effectiveDateFrom) params.append('createdDateFrom', effectiveDateFrom)
    if (effectiveDateTo)   params.append('createdDateTo',   effectiveDateTo)
    if (effectiveTechnicianId) params.append('technicianId', String(effectiveTechnicianId))
    api.get<any>(`/dashboard/summary?${params.toString()}`)
      .then(res => { if (res.data?.summary) setSummaryData(res.data.summary) })
      .catch(() => {})
  }, [effectiveDateFrom, effectiveDateTo, effectiveTechnicianId])

  // KPI counts are STRICTLY SP-driven (single source of truth, year-scoped).
  // They depend only on the SP fetch — never on `totalCount` from the list
  // endpoint, otherwise clicking a card (which filters the list) would silently
  // change the card it's sitting on top of. Each card stays independent: a
  // click only affects which rows render below.
  const counts = {
    total:        unassignedOnly
                    ? (summaryData?.unassignedTickets ?? 0)
                    : (summaryData?.totalTickets ?? 0),
    open:         summaryData?.openTickets        ?? 0,
    inProgress:   summaryData?.inProgressTickets  ?? 0,
    onHold:       summaryData?.onHoldTickets      ?? 0,
    unassigned:   summaryData?.unassignedTickets  ?? 0,
    overdue:      summaryData?.overdueTickets     ?? 0,
    highPriority: unassignedOnly
                    ? (summaryData?.unassignedHighPriorityTickets ?? 0)
                    : (summaryData?.highPriorityTickets ?? 0),
    today:        summaryData?.unassignedNewToday      ?? 0,
    thisWeek:     summaryData?.unassignedThisWeek      ?? 0,
    olderThan24h: summaryData?.unassignedOlderThan24h  ?? 0,
  }

  const monthNames = ['', 'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec']

  const totalPages = Math.ceil(totalCount / pageSize) || 1

  // Dropdown options come from the master-table lookups cached in AuthContext
  // (single /api/lookup/all call on bootstrap). Falls back to deriving from the
  // current page until the lookups arrive, so dropdowns never appear empty.
  const isStr = (s: string | null | undefined): s is string => !!s
  // Status dropdown — drawn from master lookups, plus 'Unassigned' which is a
  // TicketingSystem-only derived view (mapped to unassignedOnly flag, not a
  // real STATUSID). De-duped so it doesn't appear twice if the master table
  // ever adds it for real.
  const baseStatuses = lookups?.statuses?.length
    ? lookups.statuses.filter(s => s.isActive).map(s => s.name)
    : Array.from(new Set(tickets.map(t => t.statusName).filter(s => s && s !== 'Assigned'))).sort()
  const statusTabs = ['All', ...baseStatuses.filter(n => n !== 'Unassigned'), 'Unassigned']
  const priorityOptions = lookups?.priorities?.length
    ? lookups.priorities.filter(p => p.isActive).map(p => p.name)
    : Array.from(new Set(tickets.map(t => t.priorityName).filter(Boolean))).sort()
  const categoryOptions: string[] = lookups?.categories?.length
    ? lookups.categories.filter(c => c.isActive).map(c => c.name).filter(isStr)
    : Array.from(new Set(tickets.map(t => t.categoryName).filter(isStr))).sort()
  const assigneeOptions: string[] = lookups?.technicians?.length
    ? lookups.technicians.map(t => t.name).filter(isStr)
    : Array.from(new Set(tickets.map(t => t.technicianName).filter(isStr))).sort()

  // Priority / category / assignee / date filters now flow into the backend
  // SP via the effective* refs above, so we don't re-filter here. Only sort
  // remains client-side (operating on the page already returned by the SP).

  // Apply sorting
  if (sortField) {
    filteredTickets = [...filteredTickets].sort((a, b) => {
      const av = (a as any)[sortField] ?? ''
      const bv = (b as any)[sortField] ?? ''
      const cmp = typeof av === 'number' ? av - bv : String(av).localeCompare(String(bv))
      return sortDir === 'asc' ? cmp : -cmp
    })
  }

  return (
    <div className="space-y-5">
      {/* Header */}
      <div className="flex items-center justify-between flex-wrap gap-3">
        <div>
          <h1 className="text-[18px] sm:text-[22px] font-semibold text-foreground tracking-tight">
            {unassignedOnly ? 'Unassigned Tickets' : 'All Tickets'}
          </h1>
          <p className="text-[13px] text-muted-foreground mt-0.5">{unassignedOnly ? 'Tickets pending technician assignment' : 'Manage and track all finance tickets'}</p>
        </div>
        <Button
          onClick={() => navigate('/tickets/create')}
          className="gap-2 transition-all duration-200 hover:-translate-y-0.5 hover:shadow-lg"
          style={{ background: 'linear-gradient(135deg, #B8962E 0%, #D4AF5A 100%)', color: '#0C1524' }}
        >
          <Plus className="h-4 w-4" /> New Ticket
        </Button>
      </div>

      {/* Summary Cards — manager view shows 6 cards. Unassigned KPI hidden
          for Finance (auto-assignment matrix routes tickets directly to the
          right team; an Unassigned bucket isn't a primary workflow here).
          Unassigned-mode page keeps its own 5-card set. */}
      <div className={cn('grid gap-2 sm:gap-3', unassignedOnly ? 'grid-cols-3 sm:grid-cols-5' : 'grid-cols-3 sm:grid-cols-6')}>
        {(unassignedOnly ? [
          // Icons chosen to read at a glance: UserPlus=pending assignment,
          // Flag=priority, Sunrise=fresh today, CalendarRange=7-day window,
          // Timer=elapsed wait time.
          { key: null,           label: 'Total Unassigned', value: counts.total,        accent: '#475569', accentDark: '#94A3B8', icon: UserPlus },
          { key: 'highPriority', label: 'High Priority',    value: counts.highPriority, accent: '#9F1239', accentDark: '#FDA4AF', icon: Flag },
          { key: 'today',        label: 'New Today',        value: counts.today,        accent: '#0F766E', accentDark: '#5EEAD4', icon: Sunrise },
          { key: 'thisWeek',     label: 'This Week',        value: (counts as any).thisWeek ?? 0, accent: '#1E3A8A', accentDark: '#93C5FD', icon: CalendarRange },
          { key: 'olderThan24h', label: 'Waiting > 24h',    value: counts.olderThan24h, accent: '#92400E', accentDark: '#FCD34D', icon: Timer },
        ] : [
          { key: 'inProgress',   label: 'In Progress',   value: counts.inProgress,   accent: '#0F766E', accentDark: '#5EEAD4', icon: Activity },
          { key: 'open',         label: 'Open',          value: counts.open,         accent: '#1E3A8A', accentDark: '#93C5FD', icon: CircleDashed },
          { key: 'onHold',       label: 'On Hold',       value: counts.onHold,       accent: '#92400E', accentDark: '#FCD34D', icon: PauseCircle },
          { key: 'overdue',      label: 'Overdue',       value: counts.overdue,      accent: '#9F1239', accentDark: '#FDA4AF', icon: AlarmClock },
          { key: 'highPriority', label: 'High Priority', value: counts.highPriority, accent: '#5B21B6', accentDark: '#C4B5FD', icon: Flag },
          { key: null,           label: 'Total',         value: counts.total,        accent: '#475569', accentDark: '#94A3B8', icon: Inbox },
        ]).map(card => {
          // Mutex highlight: derived from the actual filter state so the
          // active card always reflects what the backend is filtering on.
          // 'unassigned' card and 'Unassigned' dropdown both flip the same flag,
          // so they're mutually-reflective.
          const isActive =
            unassignedOnly
              ? (card.key === null ? !activeCard : activeCard === card.key)
              : card.key === null         ? (activeTab === 'All' && !activeCard)
              : card.key === 'onHold'     ? (activeTab === 'Onhold' || activeTab === 'On Hold')
              : card.key === 'inProgress' ? (activeTab === 'In Progress')
              : card.key === 'unassigned' ? (activeTab === 'Unassigned' || activeCard === 'unassigned')
                                          : activeCard === card.key
          const Icon = card.icon
          return (
            <button
              key={card.label}
              onClick={() => {
                // Mutex: clear both pieces of filter state, then set only what
                // this card owns. Guarantees a single highlighted card at a time.
                if (isActive) { setActiveCard(null); if (!unassignedOnly) setActiveTab('All'); return }
                setActiveCard(null)
                if (!unassignedOnly) setActiveTab('All')
                if (card.key === null)               return
                if (card.key === 'onHold')           { setActiveTab('Onhold'); return }
                if (card.key === 'inProgress')       { setActiveTab('In Progress'); return }
                if (card.key === 'unassigned')       { setActiveTab('Unassigned'); return }
                setActiveCard(card.key)
              }}
              className="text-left rounded-lg px-2.5 py-2 sm:px-3 sm:py-2.5 transition-all duration-200 cursor-pointer bg-card min-w-0"
              style={{
                border: `1px solid ${isActive ? (isDark ? card.accentDark : card.accent) : 'var(--border)'}`,
                boxShadow: isActive
                  ? `0 0 0 1px ${isDark ? card.accentDark : card.accent}25, 0 6px 14px ${isDark ? card.accentDark : card.accent}15`
                  : '0 1px 2px rgba(0,0,0,0.03)',
                transform: isActive ? 'translateY(-2px)' : undefined,
              }}
            >
              <div className="flex items-center justify-between mb-1 gap-1">
                <span className="text-[9px] sm:text-[10px] font-semibold text-muted-foreground uppercase tracking-wider truncate">{card.label}</span>
                <Icon className="h-3.5 w-3.5 shrink-0" style={{ color: isDark ? card.accentDark : card.accent, opacity: 0.85 }} />
              </div>
              <span
                className="text-[18px] sm:text-[22px] font-semibold tabular-nums leading-none block"
                style={{ color: isActive ? (isDark ? card.accentDark : card.accent) : 'var(--foreground)' }}
              >
                <AnimatedNumber value={card.value as number} />
              </span>
            </button>
          )
        })}
      </div>

      {/* Filters — collapsible advanced row keeps the toolbar lean by default */}
      <Card className="px-3 py-3 sm:px-5 sm:py-4" style={{ boxShadow: '0 1px 3px rgba(0,0,0,0.04), 0 4px 12px rgba(0,0,0,0.03)' }}>
        <div className="flex items-center gap-2 sm:gap-3">
          <div className="relative flex-[7] min-w-0">
            <Search className="absolute left-3.5 top-1/2 -translate-y-1/2 h-4 w-4 text-muted-foreground/40" />
            <Input placeholder="Search by ID or title..." value={search} onChange={e => setSearch(e.target.value)}
              className="pl-10 h-9 text-[13px] rounded-lg shadow-sm" />
          </div>
          <Button
            variant="outline" size="sm"
            className="h-9 text-[13px] gap-2 shadow-sm shrink-0"
            onClick={() => setShowFilters(v => !v)}
            aria-expanded={showFilters}
          >
            <SlidersHorizontal className="h-3.5 w-3.5" />
            <span className="hidden sm:inline">Filters</span>
            <ChevronDown className={cn('h-3.5 w-3.5 transition-transform', showFilters && 'rotate-180')} />
          </Button>
          <Button variant="outline" size="sm" className="h-9 text-[13px] gap-2 shadow-sm shrink-0" onClick={handleExport} disabled={loading || filteredTickets.length === 0}>
            <Download className="h-3.5 w-3.5" /> Export
          </Button>
        </div>

        {showFilters && (
          <>
            <div className="flex items-center gap-2 sm:gap-3 flex-wrap mt-3">
              <select value={activeTab} onChange={e => { setActiveTab(e.target.value); setActiveCard(null) }}
                className="h-9 rounded-lg border border-input bg-card px-3 text-[13px] text-foreground cursor-pointer focus:outline-none focus:ring-2 focus:ring-gold/20 focus:border-gold shadow-sm transition-all hover:border-muted-foreground/30">
                <option value="All">All Statuses</option>
                {statusTabs.filter(t => t !== 'All').map(t => <option key={t} value={t}>{t}</option>)}
              </select>
              <select value={activePriority} onChange={e => setActivePriority(e.target.value)}
                className="h-9 rounded-lg border border-input bg-card px-3 text-[13px] text-foreground cursor-pointer focus:outline-none focus:ring-2 focus:ring-gold/20 focus:border-gold shadow-sm transition-all hover:border-muted-foreground/30">
                <option value="">All Priorities</option>
                {priorityOptions.map(p => <option key={p} value={p}>{cleanPriority(p)}</option>)}
              </select>
              <select value={activeCategory} onChange={e => setActiveCategory(e.target.value)}
                className="h-9 rounded-lg border border-input bg-card px-3 text-[13px] text-foreground cursor-pointer focus:outline-none focus:ring-2 focus:ring-gold/20 focus:border-gold shadow-sm transition-all hover:border-muted-foreground/30 max-w-[240px]">
                <option value="">All Categories</option>
                {categoryOptions.map(c => <option key={c} value={c}>{c}</option>)}
              </select>
              <select value={activeAssignee} onChange={e => setActiveAssignee(e.target.value)}
                className="h-9 rounded-lg border border-input bg-card px-3 text-[13px] text-foreground cursor-pointer focus:outline-none focus:ring-2 focus:ring-gold/20 focus:border-gold shadow-sm transition-all hover:border-muted-foreground/30">
                <option value="">All Assignees</option>
                {assigneeOptions.map(a => <option key={a} value={a}>{a}</option>)}
              </select>
            </div>
            <div className="flex items-center gap-3 mt-3 flex-wrap">
              <div className="flex items-center gap-2">
                <input type="date" value={dateFrom} onChange={e => setDateFrom(e.target.value)}
                  className="h-9 rounded-lg border border-input bg-card px-3 text-[13px] text-foreground cursor-pointer focus:outline-none focus:ring-2 focus:ring-gold/20 focus:border-gold shadow-sm transition-all hover:border-muted-foreground/30" />
                <span className="text-[12px] text-muted-foreground/50">&rarr;</span>
                <input type="date" value={dateTo} onChange={e => setDateTo(e.target.value)}
                  className="h-9 rounded-lg border border-input bg-card px-3 text-[13px] text-foreground cursor-pointer focus:outline-none focus:ring-2 focus:ring-gold/20 focus:border-gold shadow-sm transition-all hover:border-muted-foreground/30" />
              </div>
              <Button variant="outline" size="sm" className="h-9 text-[13px] gap-2 shadow-sm" onClick={() => { setPage(1) }}>
                <RefreshCw className="h-3.5 w-3.5" /> Refresh
              </Button>
              <Button variant="outline" size="sm" className="h-9 text-[13px] shadow-sm"
                onClick={() => {
                  // Reset to the page's default scope. Manager mode → "In Progress"
                  // status. Unassigned mode → no status filter (it's the entire
                  // point of the page). Both reset to Jan 1 of current year so
                  // KPI cards and the table stay in sync.
                  setActiveTab(unassignedOnly ? 'All' : 'In Progress'); setActivePriority(''); setActiveCategory(''); setActiveAssignee('');
                  setDateFrom(`${new Date().getFullYear()}-01-01`); setDateTo(''); setSearch(''); setActiveCard(null);
                  navigate(unassignedOnly ? '/tickets/unassigned' : '/tickets')
                }}>
                Clear
              </Button>
            </div>
          </>
        )}
      </Card>

      {/* Active filter pills - deduplicated */}
      {(() => {
        const pills: { label: string; onClear: () => void; color: string }[] = []
        if (activeTab !== 'All') pills.push({ label: `Status: ${activeTab}`, onClear: () => setActiveTab('All'), color: 'info' })
        if (activePriority) pills.push({ label: `Priority: ${cleanPriority(activePriority)}`, onClear: () => setActivePriority(''), color: 'warning' })
        if (activeCategory) pills.push({ label: `Category: ${activeCategory}`, onClear: () => { setActiveCategory(''); navigate(unassignedOnly ? '/tickets/unassigned' : '/tickets') }, color: 'info' })
        if (activeAssignee) pills.push({ label: `Assigned: ${activeAssignee}`, onClear: () => setActiveAssignee(''), color: 'info' })
        if (dateFrom || dateTo) pills.push({ label: `Date: ${dateFrom || '...'} - ${dateTo || '...'}`, onClear: () => { setDateFrom(''); setDateTo('') }, color: 'muted' })
        if (activeCard && activeCard !== 'highPriority') pills.push({ label: activeCard === 'open' ? 'Open' : activeCard === 'overdue' ? 'Overdue' : activeCard === 'onHold' ? 'On Hold' : activeCard === 'unassigned' ? 'Unassigned' : activeCard === 'today' ? 'New Today' : activeCard === 'thisWeek' ? 'This Week' : activeCard === 'olderThan24h' ? 'Waiting > 24h' : activeCard, onClear: () => setActiveCard(null), color: 'muted' })
        // Only show card pill for highPriority if no activePriority set (avoid duplicate)
        if (activeCard === 'highPriority' && !activePriority) pills.push({ label: 'High Priority', onClear: () => setActiveCard(null), color: 'warning' })
        // URL drilldown pills - only show for params NOT already reflected in dropdowns
        const drilldownPills = [
          urlOverdue === 'true' && 'Overdue only',
          urlSlaBreached === 'true' && 'SLA Breached',
          urlPendingOnly === 'true' && !activeTab.match(/progress/i) && 'Open (Pending)',
          urlStatusId && activeTab === 'All' && `Status: ${urlStatusId === '2' ? 'On Hold' : urlStatusId === '1' ? 'In Progress' : urlStatusId === '3' ? 'Completed' : urlStatusId === '4' ? 'Resolved' : urlStatusId}`,
          urlCreatedDateFrom && urlCreatedDateTo && !dateFrom && `Created: ${monthNames[Number(urlCreatedDateFrom.split('-')[1])]} ${urlCreatedDateFrom.split('-')[0]}`,
        ].filter(Boolean).join(' · ')
        if (drilldownPills) pills.push({ label: drilldownPills, onClear: () => { setActiveTab('All'); setActivePriority(''); setActiveCategory(''); setActiveAssignee(''); setActiveCard(null); setDateFrom(''); setDateTo(''); navigate(unassignedOnly ? '/tickets/unassigned' : '/tickets') }, color: 'info' })
        if (pills.length === 0) return null
        const colors: Record<string, string> = { info: 'bg-info/10 border-info/20 text-info', warning: 'bg-warning/10 border-warning/20 text-warning', muted: 'bg-muted border-border text-muted-foreground' }
        return (
          <div className="flex items-center gap-2 flex-wrap">
            {pills.map((p, i) => (
              <span key={i} className={`inline-flex items-center gap-1 rounded-full border px-2.5 py-0.5 text-[11px] font-medium ${colors[p.color] || colors.muted}`}>
                {p.label}
                <button onClick={p.onClear} className="ml-0.5 hover:text-foreground cursor-pointer text-[13px]">&times;</button>
              </span>
            ))}
            <button onClick={() => { setActiveTab('All'); setActivePriority(''); setActiveCategory(''); setActiveAssignee(''); setActiveCard(null); setDateFrom(''); setDateTo(''); navigate(unassignedOnly ? '/tickets/unassigned' : '/tickets') }}
              className="text-[11px] text-destructive hover:underline cursor-pointer ml-1">
              Reset All
            </button>
          </div>
        )
      })()}

      {/* Table */}
      <Card className="overflow-hidden" style={{ boxShadow: '0 1px 2px rgba(0,0,0,0.04), 0 3px 10px rgba(0,0,0,0.05)' }}>
        <div className="overflow-x-auto">
          <table className="w-full min-w-[850px]">
            <thead>
              <tr style={{ borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0'}` }}>
                {[
                  { label: '#', field: '' },
                  { label: 'Ticket', field: 'title' },
                  { label: '', field: '' },
                  { label: 'Status', field: 'statusName' },
                  { label: 'Priority', field: 'priorityName' },
                  ...(unassignedOnly ? [] : [{ label: 'Assigned To', field: 'technicianName' }]),
                  // Unassigned tickets aren't actionable on a Due Date yet
                  // (no consultant accountable), so we surface Created Date
                  // instead — answers "how long has this been waiting?".
                  unassignedOnly ? { label: 'Created', field: 'createdDate' } : { label: 'Due Date', field: 'dueDate' },
                  ...(unassignedOnly ? [{ label: 'Action', field: '' }] : []),
                ].map(col => (
                  <th key={col.label || 'spacer'}
                    className={cn(
                      'text-left py-2.5 px-4 text-[10px] font-semibold uppercase text-muted-foreground tracking-wider',
                      col.label === 'Ticket' && 'pl-5 w-[45%]',
                      col.label === '' && 'w-0',
                      col.field && 'cursor-pointer hover:text-foreground select-none',
                    )}
                    onClick={() => col.field && handleSort(col.field)}>
                    {col.label}
                    {col.field && sortField === col.field && <span className="ml-1">{sortDir === 'asc' ? '↑' : '↓'}</span>}
                  </th>
                ))}
              </tr>
            </thead>
            <tbody>
              {loading ? (
                Array.from({ length: 5 }).map((_, i) => (
                  <tr key={i} style={{ borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.03)' : '#F1F5F9'}` }}>
                    <td className="py-4 px-5" colSpan={6}>
                      <div className="flex items-center gap-3">
                        <div className="h-4 w-16 bg-muted rounded animate-pulse" />
                        <div className="h-4 w-48 bg-muted rounded animate-pulse" />
                      </div>
                    </td>
                  </tr>
                ))
              ) : filteredTickets.length === 0 ? (
                <tr>
                  <td colSpan={6} className="py-20 text-center">
                    {tickets.length === 0 ? (<>
                      <Ticket className="h-10 w-10 text-muted-foreground/15 mx-auto mb-3" />
                      <p className="text-[15px] font-semibold text-foreground/80">{unassignedOnly ? 'No unassigned tickets' : 'No tickets yet'}</p>
                      <p className="text-[13px] text-muted-foreground/60 mt-1.5 max-w-[280px] mx-auto">
                        {unassignedOnly ? 'All tickets are currently assigned to consultants.' : 'Create your first ticket to get started with tracking and managing requests.'}
                      </p>
                      {!unassignedOnly && (
                        <Button variant="outline" size="sm" className="mt-4" onClick={() => navigate('/tickets/create')}>
                          <Plus className="h-3.5 w-3.5 mr-1.5" /> Create Ticket
                        </Button>
                      )}
                    </>) : (<>
                      <Search className="h-8 w-8 text-muted-foreground/15 mx-auto mb-3" />
                      <p className="text-[14px] font-medium text-muted-foreground">No matching tickets</p>
                      <p className="text-[12px] text-muted-foreground/60 mt-1">Try adjusting your search or filters</p>
                    </>)}
                  </td>
                </tr>
              ) : (
                filteredTickets.map((t, i) => {
                  const sc = STATUS_CONFIG[t.statusName] || STATUS_CONFIG['Cancelled']
                  const StatusIcon = sc.icon
                  const pc = PRIORITY_CONFIG[t.priorityName] || { color: '#6B7280', label: t.priorityName }
                  const due = dueLabel(t.dueDate, t.statusName, t.isOverdue)
                  const isHovered = hoveredRow === t.workOrderId

                  return (
                    <tr
                      key={t.workOrderId}
                      className={cn('cursor-pointer transition-all duration-150', isTicketOverdue(t) && 'overdue-row')}
                      style={{
                        borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.04)' : '#F0F1F3'}`,
                        borderLeft: `3px solid ${pc.color}`,
                        backgroundColor: isHovered
                          ? (isDark ? 'rgba(255,255,255,0.05)' : '#F0F4FF')
                          : (i % 2 === 1 ? (isDark ? 'rgba(255,255,255,0.015)' : '#FAFBFC') : 'transparent'),
                        boxShadow: isHovered ? '0 1px 4px rgba(0,0,0,0.04)' : 'none',
                      }}
                      onMouseEnter={() => setHoveredRow(t.workOrderId)}
                      onMouseLeave={() => setHoveredRow(null)}
                      onClick={() => navigate(`/tickets/${t.workOrderId}`)}
                    >
                      {/* Serial # */}
                      <td className="py-3.5 px-2 pl-4 text-[11px] tabular-nums text-muted-foreground/40 w-8">{(page - 1) * pageSize + i + 1}</td>
                      {/* Ticket: ID + Title + Meta */}
                      <td className="py-3.5 px-4">
                        <div className="flex flex-col gap-1">
                          <div className="flex items-center gap-2">
                            <span className="text-[10px] tabular-nums font-mono text-muted-foreground/50">#{t.workOrderId}</span>
                            <span className="text-[13px] font-semibold text-foreground line-clamp-1 leading-tight">{t.title}</span>
                          </div>
                          <div className="flex items-center gap-2 text-[11px] text-muted-foreground/45">
                            <span>{t.requesterName}</span>
                            <span>&middot;</span>
                            <span>{t.categoryName}</span>
                            <span>&middot;</span>
                            <span>{formatDate(t.createdDate)}</span>
                          </div>
                        </div>
                      </td>

                      {/* Hover actions */}
                      <td className="py-3 px-1 w-10">
                        {isHovered && (
                          <div className="flex items-center gap-0.5 animate-fade-in-up" style={{ animationDuration: '100ms' }}>
                            <button className="p-1 rounded hover:bg-accent/20 text-muted-foreground/50 hover:text-foreground transition-colors" title="View" onClick={e => { e.stopPropagation(); navigate(`/tickets/${t.workOrderId}`) }}>
                              <Eye className="h-3.5 w-3.5" />
                            </button>
                          </div>
                        )}
                      </td>

                      {/* Status */}
                      <td className="py-3 px-4">
                        <span className="inline-flex items-center gap-1.5 rounded-full px-2.5 py-1 text-[11px] font-medium"
                          style={{ backgroundColor: isDark ? sc.bgDark : sc.bg, color: sc.text }}
                        >
                          <StatusIcon className="h-3 w-3" />
                          {t.statusName}
                        </span>
                      </td>

                      {/* Priority */}
                      <td className="py-3 px-4">
                        <div className="flex items-center gap-1.5">
                          <div className="h-2 w-2 rounded-full" style={{ backgroundColor: pc.color, boxShadow: `0 0 4px ${pc.color}40` }} />
                          <span className="text-[12px] font-medium" style={{ color: pc.color }}>{pc.label}</span>
                        </div>
                      </td>

                      {/* Assigned To */}
                      {!unassignedOnly && (
                        <td className="py-3 px-4">
                          {t.technicianName ? (
                            <div className="flex items-center gap-2">
                              <Avatar name={t.technicianName} size="sm" className="h-6 w-6 text-[9px]" />
                              <span className="text-[12px] text-foreground">{t.technicianName}</span>
                            </div>
                          ) : (
                            <span className="text-[11px] text-muted-foreground/40 italic">Unassigned</span>
                          )}
                        </td>
                      )}

                      {/* Due Date in manager mode · Created Date in unassigned mode.
                          Unassigned tickets don't have a consultant accountable for
                          the SLA clock yet, so "how long has this been waiting?" is
                          the more useful answer there. */}
                      <td className="py-3 px-4 pr-5">
                        {unassignedOnly ? (
                          <span className="text-[12px] tabular-nums text-foreground">
                            {formatDate(t.createdDate)}
                          </span>
                        ) : due ? (
                          <div className="flex items-center gap-1.5">
                            {due.urgent && <CalendarClock className="h-3.5 w-3.5" style={{ color: due.color }} />}
                            <span className={cn('text-[12px] tabular-nums', due.urgent && 'font-semibold')} style={{ color: due.color }}>
                              {due.text}
                            </span>
                          </div>
                        ) : (
                          <span className="text-[11px] text-muted-foreground/30">--</span>
                        )}
                      </td>
                      {unassignedOnly && (
                        <td className="py-3 px-4" onClick={e => e.stopPropagation()}>
                          <Button
                            size="sm"
                            className="gap-1.5 text-[11px] h-7 px-3 font-semibold transition-all duration-200 hover:-translate-y-0.5 hover:shadow-md"
                            style={{ background: 'linear-gradient(135deg, #B8962E 0%, #D4AF5A 100%)', color: '#0C1524' }}
                            onClick={e => { e.stopPropagation(); setAssignTicket(t) }}
                          >
                            <UserPlus className="h-3 w-3" /> Assign
                          </Button>
                        </td>
                      )}
                    </tr>
                  )
                })
              )}
            </tbody>
          </table>
        </div>

        {/* Assign Modal */}
        {assignTicket && (
          <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/50" onClick={() => setAssignTicket(null)}>
            <div className="bg-card border border-border rounded-xl shadow-xl w-full max-w-md mx-4 p-6" onClick={e => e.stopPropagation()}>
              <div className="flex items-center justify-between mb-4">
                <h3 className="text-[16px] font-semibold text-foreground">Assign Ticket #{assignTicket.workOrderId}</h3>
                <button onClick={() => setAssignTicket(null)} className="text-muted-foreground hover:text-foreground cursor-pointer"><X className="h-4 w-4" /></button>
              </div>
              <p className="text-[13px] text-muted-foreground mb-4 truncate">{assignTicket.title}</p>
              <label className="text-[12px] font-medium text-foreground mb-1.5 block">Select Assignee</label>
              <select
                value={assignToId}
                onChange={e => setAssignToId(e.target.value)}
                className="w-full rounded-lg border border-border bg-background px-3 py-2 text-[13px] text-foreground mb-4 focus:outline-none focus:ring-1 focus:ring-info"
              >
                <option value="">Choose a consultant...</option>
                {technicianOptions.map(t => (
                  <option key={t.technicianId} value={t.technicianId}>{t.name}</option>
                ))}
              </select>
              <div className="flex justify-end gap-2">
                <Button variant="outline" size="sm" onClick={() => setAssignTicket(null)}>Cancel</Button>
                <Button size="sm" disabled={!assignToId || assigning} onClick={handleAssign}
                  style={{ background: 'linear-gradient(135deg, #B8962E 0%, #D4AF5A 100%)', color: '#0C1524' }}>
                  {assigning ? <Loader2 className="h-3.5 w-3.5 animate-spin" /> : <UserPlus className="h-3.5 w-3.5" />}
                  <span className="ml-1.5">{assigning ? 'Assigning...' : 'Assign'}</span>
                </Button>
              </div>
            </div>
          </div>
        )}

        {/* Pagination */}
        {filteredTickets.length > 0 && (
          <div className="flex flex-col sm:flex-row items-start sm:items-center justify-between gap-2 px-4 sm:px-5 py-3" style={{ borderTop: `1px solid ${isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0'}` }}>
            <span className="text-[12px] text-muted-foreground">
              {filteredTickets.length} ticket{filteredTickets.length !== 1 ? 's' : ''}
            </span>
            <div className="flex items-center gap-3">
              <div className="flex items-center gap-1.5">
                <span className="text-[11px] text-muted-foreground">Show</span>
                <select
                  value={pageSize}
                  onChange={e => { setPageSize(Number(e.target.value)); setPage(1) }}
                  className="h-7 rounded border border-input bg-card px-1.5 text-[11px] text-foreground cursor-pointer focus:outline-none"
                >
                  {[10, 20, 50, 100].map(n => <option key={n} value={n}>{n}</option>)}
                </select>
              </div>
              <div className="flex items-center gap-1">
                <button
                  onClick={() => setPage(p => Math.max(1, p - 1))}
                  disabled={page === 1}
                  className="rounded-lg p-1.5 text-muted-foreground hover:bg-accent/10 disabled:opacity-30 disabled:cursor-not-allowed transition-colors cursor-pointer"
                >
                  <ChevronLeft className="h-4 w-4" />
                </button>
                <span className="text-[12px] text-muted-foreground px-2 tabular-nums">
                  {page} / {totalPages}
                </span>
                <button
                  onClick={() => setPage(p => Math.min(totalPages, p + 1))}
                  disabled={page === totalPages}
                  className="rounded-lg p-1.5 text-muted-foreground hover:bg-accent/10 disabled:opacity-30 disabled:cursor-not-allowed transition-colors cursor-pointer"
                >
                  <ChevronRight className="h-4 w-4" />
                </button>
              </div>
            </div>
          </div>
        )}
      </Card>
    </div>
  )
}
