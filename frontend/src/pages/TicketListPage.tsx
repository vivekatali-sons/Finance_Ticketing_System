import { useDarkMode } from '@/hooks/useDarkMode'
import { useBodyScrollLock } from '@/hooks/useBodyScrollLock'
import { useEffect, useState, useRef } from 'react'
import { useNavigate, useSearchParams, Link } from 'react-router'
import {
  Search, Plus, ChevronLeft, ChevronRight, Ticket, UserPlus, X,
  Activity, PauseCircle, CheckCircle2, XCircle, BadgeCheck, UserCheck,
  CircleDashed, AlarmClock, Flag, Inbox, Eye, Download, RefreshCw, ExternalLink,
  SlidersHorizontal, ChevronDown, Loader2, CalendarClock, Sunrise,
  CalendarRange, Timer, Upload, Users,
} from 'lucide-react'
import { BulkReassignModal } from '@/components/BulkReassignModal'
import { BulkCreateModal } from '@/components/BulkCreateModal'

// Local-date ISO (yyyy-mm-dd) n days ago (0 = today), timezone-safe. Default list window.
const isoDaysAgo = (n: number) => { const d = new Date(); d.setDate(d.getDate() - n); const o = new Date(d.getTime() - d.getTimezoneOffset() * 60000); return o.toISOString().slice(0, 10) }
// Quick date-range presets (pills) so the active window is always visible.
const DATE_PRESETS: { key: string; label: string; range: () => { from: string; to: string } }[] = [
  { key: '7', label: 'Last 7 days', range: () => ({ from: isoDaysAgo(7), to: isoDaysAgo(0) }) },
  { key: '30', label: 'Last 30 days', range: () => ({ from: isoDaysAgo(30), to: isoDaysAgo(0) }) },
  { key: '90', label: 'Last 90 days', range: () => ({ from: isoDaysAgo(90), to: isoDaysAgo(0) }) },
  { key: 'ytd', label: 'This year', range: () => ({ from: `${new Date().getFullYear()}-01-01`, to: isoDaysAgo(0) }) },
  { key: 'all', label: 'All time', range: () => ({ from: '', to: '' }) },
]
import { Button } from '@/components/ui/button'
import { Input } from '@/components/ui/input'
import { Card } from '@/components/ui/card'
import { Avatar } from '@/components/ui/avatar'
import { MultiSelect } from '@/components/ui/multi-select'
import { AnimatedNumber } from '@/components/ui/AnimatedNumber'
import { cn, formatTicketId } from '@/lib/utils'
import { ticketService, buildWorkOrderQuery } from '@/services/ticketService'
import { api, apiUrl, downloadAuthenticated } from '@/services/api'
import { useToast } from '@/components/ui/toast'
import { useAuth } from '@/context/AuthContext'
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

// Compact list date + time, identical to the Created column e.g. "01 Jun at 8:41 am".
function fmtCompact(date?: string) {
  return date ? new Date(date).toLocaleString('en-GB', { day: '2-digit', month: 'short', hour: 'numeric', minute: '2-digit', hour12: true }) : ''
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
  return { text: fmtCompact(dueDate), color: undefined, urgent: false }
}

// Build dynamic status tabs from loaded data

// Safety net against any future requester-id collision re-introducing duplicate
// rows: a ticket must appear at most once (unique React key + correct pagination).
function dedupeById<T extends { workOrderId: number }>(items: T[]): T[] {
  const seen = new Set<number>()
  return items.filter(t => (seen.has(t.workOrderId) ? false : (seen.add(t.workOrderId), true)))
}

export function TicketListPage({ unassignedOnly = false }: { unassignedOnly?: boolean }) {
  const navigate = useNavigate()
  const [searchParams] = useSearchParams()
  const toast = useToast()
  const { lookups, user, hasPermission } = useAuth()
  const [bulkOpen, setBulkOpen] = useState(false)
  const [tickets, setTickets] = useState<WorkOrderListItem[]>([])
  // Gate the list fetch until saved filters have been restored, so we fetch ONCE
  // with the correct filters instead of: fetch(defaults) -> restore -> refetch.
  const [ready, setReady] = useState(false)
  const [totalCount, setTotalCount] = useState(0)
  // KPI counts computed server-side by the SAME list query (single source of truth).
  const [listCounts, setListCounts] = useState<{ total: number; inProgress: number; open: number; onHold: number; overdue: number; highPriority: number } | null>(null)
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
  // Search text NEVER persists across navigation: clear it whenever the list
  // context (URL query) changes — e.g. switching All Tickets <-> Assigned to Me,
  // which share one component instance. It also starts empty on every mount.
  const ctxKey = searchParams.toString()
  const firstCtx = useRef(true)
  useEffect(() => {
    if (firstCtx.current) { firstCtx.current = false; return }
    setSearch(''); setDebouncedSearch('')
  }, [ctxKey])
  // Default status = "In Progress" for the bare /tickets visit. If the user
  // came in via a drilldown URL (Dashboard card click, email deep link, etc.),
  // respect that intent and show All so the numbers match what they clicked.
  // Status is multiselect (name array). Empty = All. Default to "In Progress"
  // for the manager view unless a drilldown/unassigned context applies.
  const [activeStatuses, setActiveStatuses] = useState<string[]>(() => {
    if (unassignedOnly) return []
    const p = new URLSearchParams(window.location.search)
    const hasDrilldown = p.has('createdDateFrom') || p.has('createdDateTo')
      || p.has('overdue') || p.has('pendingOnly') || p.has('statusId')
      || p.has('priorityId') || p.has('categoryId') || p.has('technicianId') || p.has('createdById') || p.has('assignedToMe')
      || p.has('slaBreached') || p.has('unassignedOnly')
    return hasDrilldown ? [] : ['In Progress']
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
  // ADMIN-only bulk reassign: multi-select rows, then reassign them to technician(s).
  const isAdmin = user?.role === 'Admin'
  const [selectedTickets, setSelectedTickets] = useState<Set<number>>(new Set())
  const [showBulkReassign, setShowBulkReassign] = useState(false)
  // Bumped after a bulk reassign so the list refetches (the fetch effect keys off it).
  const [reloadNonce, setReloadNonce] = useState(0)
  // Auxiliary filters are multiselect (name arrays). Resolved to id arrays and
  // sent to the SP via priorityIds/categoryIds/technicianIds (server-side).
  const [activePriorities, setActivePriorities] = useState<string[]>([])
  const [activeCategories, setActiveCategories] = useState<string[]>([])
  const [activeAssignees, setActiveAssignees] = useState<string[]>([])
  // Business Unit + Section filters (id-based, server-side). Options fetched once.
  const [activeBuIds, setActiveBuIds] = useState<(string | number)[]>([])
  const [activeSectionIds, setActiveSectionIds] = useState<(string | number)[]>([])
  // Name-based, not id-based: ~70% of new tickets have SUBCATEGORYID = NULL and CREATEDBYID = 'System',
  // so an id filter can never find what the column actually displays.
  const [activeSubCategoryNames, setActiveSubCategoryNames] = useState<(string | number)[]>([])
  const [activeCreatedByNames, setActiveCreatedByNames] = useState<(string | number)[]>([])
  const [filterOptions, setFilterOptions] = useState<{ subCategoryNames: string[]; createdByNames: string[] }>({ subCategoryNames: [], createdByNames: [] })
  // Due-date window (distinct from the created-date range above). Picking a single
  // day shows every ticket due that day — e.g. "due today" to catch same-day SLA.
  const [dueDateFrom, setDueDateFrom] = useState('')
  const [dueDateTo, setDueDateTo] = useState('')
  const [buOptions, setBuOptions] = useState<{ value: number; label: string; keywords?: string }[]>([])
  const [sectionOptions, setSectionOptions] = useState<{ value: number; label: string; keywords?: string }[]>([])
  // Default From = Jan 1 of the current year so the first paint is scoped to
  // this year only — matches the Dashboard KPI year window AND keeps the
  // Unassigned page's list and KPI cards in sync (both year-scoped, no
  // mismatch between "Total Unassigned 3" card and a 15-row table).
  // Drilldown URLs override this via the useEffect that reads URL params.
  const [dateFrom, setDateFrom] = useState<string>(() => {
    const p = new URLSearchParams(window.location.search)
    if (p.get('createdDateFrom')) return ''
    return isoDaysAgo(30)   // default window: last 30 days (through today)
  })
  const [dateTo, setDateTo] = useState<string>(() => {
    const p = new URLSearchParams(window.location.search)
    if (p.get('createdDateFrom')) return ''
    return isoDaysAgo(0)
  })
  const [sortField, setSortField] = useState<string>('')
  const [sortDir, setSortDir] = useState<'asc' | 'desc'>('asc')

  // Assign modal state
  const [assignTicket, setAssignTicket] = useState<WorkOrderListItem | null>(null)
  const [assignToId, setAssignToId] = useState<string>('')
  const [assigning, setAssigning] = useState(false)
  const [technicianOptions, setTechnicianOptions] = useState<{ technicianId: number; name: string }[]>([])
  useBodyScrollLock(!!assignTicket)

  // ── Per-user filter persistence ──────────────────────────────────────────
  // Saved filters survive page reloads / re-visits, keyed by user. A deep-link
  // URL (Dashboard drilldown, email link) takes precedence and is NOT persisted
  // over, so clicking a KPI card always shows that exact slice.
  const filterKey = !unassignedOnly && user?.userId ? `ticketFilters:${user.userId}` : null
  const hasUrlFilters = (() => {
    const p = new URLSearchParams(window.location.search)
    return ['createdDateFrom', 'createdDateTo', 'overdue', 'pendingOnly', 'statusId',
      'priorityId', 'categoryId', 'technicianId', 'slaBreached', 'unassignedOnly'].some(k => p.has(k))
  })()
  const filtersRestored = useRef(false)

  // Restore once on mount (only for a bare /tickets visit with no deep-link).
  useEffect(() => {
    if (filtersRestored.current) return
    if (filterKey && !hasUrlFilters) {
      try {
        const saved = JSON.parse(localStorage.getItem(filterKey) || 'null')
        if (saved) {
          if (Array.isArray(saved.activeStatuses)) setActiveStatuses(saved.activeStatuses)
          if (Array.isArray(saved.activePriorities)) setActivePriorities(saved.activePriorities)
          if (Array.isArray(saved.activeCategories)) setActiveCategories(saved.activeCategories)
          if (Array.isArray(saved.activeAssignees)) setActiveAssignees(saved.activeAssignees)
          if (saved.dateFrom !== undefined) setDateFrom(saved.dateFrom)
          if (saved.dateTo !== undefined) setDateTo(saved.dateTo)
          if (saved.sortField !== undefined) setSortField(saved.sortField)
          if (saved.sortDir !== undefined) setSortDir(saved.sortDir)
          // search text is intentionally NOT restored — filters persist, search does not
        }
      } catch { /* ignore corrupt saved state */ }
    }
    filtersRestored.current = true
    setReady(true)   // only now does the list effect fire — once, with restored filters
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [])

  // Sub-Category + Created By option lists come from the WHOLE dataset, never from the loaded
  // page: this list is server-side paged, so page-derived options could only offer the ~20 values
  // on screen. Fetched once when the Filters panel is first opened (or a filter is already set).
  useEffect(() => {
    const needed = showFilters || activeSubCategoryNames.length > 0 || activeCreatedByNames.length > 0
    if (!needed || filterOptions.subCategoryNames.length > 0 || filterOptions.createdByNames.length > 0) return
    api.get<any>('/lookup/ticket-filters')
      .then(res => { const d = res.data || res; if (d) setFilterOptions({ subCategoryNames: d.subCategoryNames || [], createdByNames: d.createdByNames || [] }) })
      .catch(() => { /* filters degrade to the other dropdowns */ })
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [showFilters, activeSubCategoryNames.length, activeCreatedByNames.length])

  // Lazy: load the BU/Section filter options only when the Filters panel is opened
  // (or when a BU/Section filter is already active via URL/state, so the pills can show
  // labels). Avoids two network calls on every page load for a collapsed panel.
  useEffect(() => {
    const needed = showFilters || activeBuIds.length > 0 || activeSectionIds.length > 0 || activeSubCategoryNames.length > 0 || activeCreatedByNames.length > 0 || new URLSearchParams(window.location.search).has('sectionIds')
    if (!needed || (buOptions.length > 0 && sectionOptions.length > 0)) return
    api.get<any>('/lookup/business-units')
      .then(res => { const l = res.data || res; if (Array.isArray(l)) setBuOptions(l.map((b: any) => {
        const code = b.description || b.buCode || b.code
        const name = b.name ?? b.businessUnitName
        return { value: b.id ?? b.businessUnitId, label: code ? `${code} | ${name}` : name, keywords: code }
      })) })
      .catch(() => {})
    api.get<any>('/lookup/finance/sections')
      .then(res => { const l = res.data || res; if (Array.isArray(l)) setSectionOptions(l.map((s: any) => ({ value: s.sectionId ?? s.id, label: s.code ? `${s.code} | ${s.name}` : s.name, keywords: s.code }))) })
      .catch(() => {})
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [showFilters, activeBuIds.length, activeSectionIds.length, activeSubCategoryNames.length, activeCreatedByNames.length])

  // Save whenever a filter changes (after restore; never while on a deep-link).
  useEffect(() => {
    if (!filtersRestored.current || !filterKey || hasUrlFilters) return
    try {
      localStorage.setItem(filterKey, JSON.stringify({
        activeStatuses, activePriorities, activeCategories, activeAssignees,
        dateFrom, dateTo, sortField, sortDir,
      }))
    } catch { /* quota / disabled storage */ }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [activeStatuses, activePriorities, activeCategories, activeAssignees, dateFrom, dateTo, sortField, sortDir])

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
      .then(res => { if (res.data) { setTickets(dedupeById(res.data.items).map((t: any) => ({ ...t, statusName: normalizeStatus(t.statusName, t.technicianName) }))); setTotalCount(res.data.totalCount) } })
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
    setPage(1)   // sort is server-side across ALL rows — restart at page 1
    if (sortField === field) setSortDir(d => d === 'asc' ? 'desc' : 'asc')
    else { setSortField(field); setSortDir('asc') }
  }

  // Map a table column (frontend item field) → the SP's @SortBy key. Only these
  // columns are sortable; anything else falls back to the SP default (CreatedDate).
  const SORT_KEY: Record<string, string> = {
    title: 'Title', statusName: 'Status', priorityName: 'Priority',
    technicianName: 'Technician', createdDate: 'CreatedDate', dueDate: 'DueDate',
  }

  // Read drill-down params from URL
  const urlStatusId = searchParams.get('statusId')
  const urlPriorityId = searchParams.get('priorityId')
  const urlCategoryId = searchParams.get('categoryId')
  const urlCategoryName = searchParams.get('categoryName')
  const urlTechnicianId = searchParams.get('technicianId')
  const urlTechnicianName = searchParams.get('technicianName')
  const urlCreatedById = searchParams.get('createdById')
  const urlAssignedToMe = searchParams.get('assignedToMe')
  const urlOverdue = searchParams.get('overdue')
  const urlSlaBreached = searchParams.get('slaBreached')
  const urlPendingOnly = searchParams.get('pendingOnly')
  const urlUnassignedOnly = searchParams.get('unassignedOnly')
  const urlCreatedDateFrom = searchParams.get('createdDateFrom')
  const urlCreatedDateTo = searchParams.get('createdDateTo')
  const urlSectionIds = searchParams.get('sectionIds')

  const isDark = useDarkMode()

  // Map activeTab string → STATUSID. Single source of truth so we never embed
  // status IDs in JSX. Backend SP filters before pagination, so @TotalCount
  // reflects the picked status (no more "20 / 3269" when user wants In Progress).
  // Names MUST match dbo.StatusDefinition exactly: 3=Closed, 4=Completed
  // (an earlier map had 'Completed':3, so the Completed filter returned Closed
  //  tickets and 'Closed' had no entry at all — the reported filter mismatch).
  const STATUS_NAME_TO_ID: Record<string, number> = {
    'In Progress': 1, 'Onhold': 2, 'On Hold': 2, 'Closed': 3,
    'Completed': 4, 'Resolved': 4, 'Assigned': 301, 'Cancelled': 602,
  }
  // Selected statuses -> ids (excluding the 'Unassigned' pseudo-status, which
  // maps to the unassignedOnly flag instead of a STATUSID).
  const tabStatusIds = Array.from(new Set(activeStatuses.filter(x => x !== 'Unassigned').map(x => STATUS_NAME_TO_ID[x]).filter((n): n is number => n != null)))
  const statusHasUnassigned = activeStatuses.includes('Unassigned')

  // Effective filters — merge URL drilldowns (single-shot) with local
  // dropdown / date / card state. Resolve dropdown name selections to IDs
  // from the cached master lookups so the backend SP filters server-side.
  const num = (x: number | undefined): x is number => x != null
  const dropdownPriorityIds   = activePriorities.map(n => lookups?.priorities.find(p => p.name === n)?.id).filter(num)
  const dropdownCategoryIds   = activeCategories.map(n => lookups?.categories.find(c => c.name === n)?.id).filter(num)
  const dropdownTechnicianIds = activeAssignees.map(n => lookups?.technicians.find(t => t.name === n)?.id).filter(num)

  const effectiveStatusIds  = urlStatusId ? [Number(urlStatusId)] : tabStatusIds
  const effectivePriorityIds = urlPriorityId ? [Number(urlPriorityId)]
                            : dropdownPriorityIds.length ? dropdownPriorityIds
                            : (activeCard === 'highPriority' ? [1] : [])
  const effectiveCategoryIds   = urlCategoryId ? [Number(urlCategoryId)] : dropdownCategoryIds
  const effectiveTechnicianIds = urlTechnicianId ? [Number(urlTechnicianId)] : dropdownTechnicianIds
  // The dashboard-summary SP takes a single technician; only scope it when
  // exactly one assignee is picked (multiselect → leave KPIs un-narrowed).
  const summaryTechnicianId = effectiveTechnicianIds.length === 1 ? effectiveTechnicianIds[0] : undefined
  const effectiveOverdue      = urlOverdue === 'true' || activeCard === 'overdue' || undefined
  const effectivePendingOnly  = urlPendingOnly === 'true' || activeCard === 'open' || undefined
  const effectiveDateFrom     = urlCreatedDateFrom || dateFrom || undefined
  const effectiveDateTo       = urlCreatedDateTo   || dateTo   || undefined

  // Server-side export: send the SAME filters as the list to /workorders/export, which
  // returns EVERY matching row as CSV (not just the current page). Fixes the 100-row cap.
  const [exporting, setExporting] = useState(false)
  const handleExport = async () => {
    setExporting(true)
    try {
      const query = buildWorkOrderQuery({
        page: 1, pageSize: 100000,
        unassignedOnly: unassignedOnly || urlUnassignedOnly === 'true' || statusHasUnassigned || undefined,
        searchTerm: debouncedSearch || undefined,
        statusIds: effectiveStatusIds.length ? effectiveStatusIds : undefined,
        priorityIds: effectivePriorityIds.length ? effectivePriorityIds : undefined,
        categoryIds: effectiveCategoryIds.length ? effectiveCategoryIds : undefined,
        technicianIds: effectiveTechnicianIds.length ? effectiveTechnicianIds : undefined,
        businessUnitIds: activeBuIds.length ? activeBuIds.map(Number) : undefined,
        sectionIds: activeSectionIds.length ? activeSectionIds.map(Number) : (urlSectionIds ? urlSectionIds.split(',').map(Number) : undefined),
        subCategoryNames: activeSubCategoryNames.length ? activeSubCategoryNames.map(String) : undefined,
        createdByNames: activeCreatedByNames.length ? activeCreatedByNames.map(String) : undefined,
        dueDateFrom: dueDateFrom || undefined,
        dueDateTo: dueDateTo || undefined,
        overdue: effectiveOverdue,
        slaBreached: urlSlaBreached === 'true' || undefined,
        pendingOnly: effectivePendingOnly,
        createdById: urlCreatedById ? Number(urlCreatedById) : undefined,
        assignedToMe: urlAssignedToMe === 'true' || undefined,
        createdDateFrom: effectiveDateFrom,
        createdDateTo: effectiveDateTo,
      })
      await downloadAuthenticated(`/workorders/export?${query}`, `tickets_${new Date().toISOString().split('T')[0]}.csv`)
    } catch { toast.error('Export failed') }
    finally { setExporting(false) }
  }

  useEffect(() => {
    if (!ready) return   // wait for restored filters → one fetch with the right params
    setLoading(true)
    let cancelled = false   // ignore a stale in-flight response if params change again
    ticketService.list({
      page, pageSize,
      unassignedOnly: unassignedOnly || urlUnassignedOnly === 'true' || statusHasUnassigned || undefined,
      searchTerm: debouncedSearch || undefined,
      statusIds: effectiveStatusIds.length ? effectiveStatusIds : undefined,
      priorityIds: effectivePriorityIds.length ? effectivePriorityIds : undefined,
      categoryIds: effectiveCategoryIds.length ? effectiveCategoryIds : undefined,
      technicianIds: effectiveTechnicianIds.length ? effectiveTechnicianIds : undefined,
      businessUnitIds: activeBuIds.length ? activeBuIds.map(Number) : undefined,
      sectionIds: activeSectionIds.length ? activeSectionIds.map(Number) : (urlSectionIds ? urlSectionIds.split(',').map(Number) : undefined),
      subCategoryNames: activeSubCategoryNames.length ? activeSubCategoryNames.map(String) : undefined,
      createdByNames: activeCreatedByNames.length ? activeCreatedByNames.map(String) : undefined,
      dueDateFrom: dueDateFrom || undefined,
      dueDateTo: dueDateTo || undefined,
      overdue: effectiveOverdue,
      slaBreached: urlSlaBreached === 'true' || undefined,
      pendingOnly: effectivePendingOnly,
      createdById: urlCreatedById ? Number(urlCreatedById) : undefined,
      assignedToMe: urlAssignedToMe === 'true' || undefined,
      createdDateFrom: effectiveDateFrom,
      createdDateTo: effectiveDateTo,
      sortBy: sortField ? (SORT_KEY[sortField] || undefined) : undefined,
      sortDirection: sortField ? (sortDir === 'asc' ? 'ASC' : 'DESC') : undefined,
    })
      .then(res => {
        if (cancelled) return
        if (res.data) {
          setTickets(dedupeById(res.data.items).map((t: any) => ({ ...t, statusName: normalizeStatus(t.statusName, t.technicianName) })))
          setTotalCount(res.data.totalCount)
          if (res.data.counts) setListCounts(res.data.counts)  // server-computed KPI counts (single source)
          // Auto-activate filters from URL by matching actual ticket data
          const params = new URLSearchParams(window.location.search)
          const sid = params.get('statusId')
          if (sid && res.data.items.length > 0) {
            const match = res.data.items.find((t: any) => String(t.statusId) === sid)
            if (match && !(activeStatuses.length === 1 && activeStatuses[0] === match.statusName)) setActiveStatuses([match.statusName])
          }
          // Reflect URL drilldowns into the dropdowns, but ONLY when the value
          // actually changed — these are array states in the effect deps, so
          // setting a fresh array unconditionally would refetch -> set -> loop.
          const pid = params.get('priorityId')
          if (pid && res.data.items.length > 0) {
            const match = res.data.items.find((t: any) => String(t.priorityId) === pid)
            if (match && !(activePriorities.length === 1 && activePriorities[0] === match.priorityName)) setActivePriorities([match.priorityName])
          }
          const cid = params.get('categoryId')
          if (cid && res.data.items.length > 0) {
            const cname = res.data.items[0].categoryName
            if (cname && !(activeCategories.length === 1 && activeCategories[0] === cname)) setActiveCategories([cname])
          }
          const tid = params.get('technicianId')
          if (tid && res.data.items.length > 0) {
            const match = res.data.items.find((t: any) => t.technicianName)
            if (match?.technicianName && !(activeAssignees.length === 1 && activeAssignees[0] === match.technicianName)) setActiveAssignees([match.technicianName])
          }
          if (params.get('createdDateFrom')) setDateFrom(params.get('createdDateFrom')!)
          if (params.get('createdDateTo')) setDateTo(params.get('createdDateTo')!)
        }
      })
      .catch(() => {})
      .finally(() => { if (!cancelled) setLoading(false) })
    return () => { cancelled = true }
  }, [ready, page, pageSize, debouncedSearch, unassignedOnly, urlUnassignedOnly, urlStatusId, urlPriorityId, urlCategoryId, urlTechnicianId, urlCreatedById, urlAssignedToMe, urlOverdue, urlSlaBreached, urlPendingOnly, urlCreatedDateFrom, urlCreatedDateTo, urlSectionIds, activeStatuses, dateFrom, dateTo, activeCard, activePriorities, activeCategories, activeAssignees, activeBuIds, activeSectionIds, activeSubCategoryNames, activeCreatedByNames, dueDateFrom, dueDateTo, sortField, sortDir, lookups, reloadNonce])

  // Client-side filters: tab + card only (URL params are handled by the API)
  // Rows come straight from the server (it already applies status/priority/
  // overdue/section/BU/date/search filters). The only client-side cards are the
  // 3 date-relative ones on the Unassigned view, which have no server param yet.
  let filteredTickets = tickets
  const hasUrlDrilldown = urlOverdue || urlSlaBreached || urlPendingOnly || urlStatusId || urlCategoryName || urlTechnicianName || urlCreatedDateFrom || urlCreatedDateTo
  if (!hasUrlDrilldown) {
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
  // Only the Unassigned view needs the dashboard summary (for its New Today /
  // This Week / Waiting > 24h cards). The main list's cards come from listCounts.
  const [summaryData, setSummaryData] = useState<any>(null)
  useEffect(() => {
    if (!unassignedOnly) return
    const params = new URLSearchParams()
    if (effectiveDateFrom) params.append('createdDateFrom', effectiveDateFrom)
    if (effectiveDateTo)   params.append('createdDateTo',   effectiveDateTo)
    if (summaryTechnicianId) params.append('technicianId', String(summaryTechnicianId))
    api.get<any>(`/dashboard/summary?${params.toString()}`)
      .then(res => { if (res.data?.summary) setSummaryData(res.data.summary) })
      .catch(() => {})
  }, [unassignedOnly, effectiveDateFrom, effectiveDateTo, summaryTechnicianId])

  // KPI counts come SERVER-SIDE from the SAME list query (listCounts) — computed
  // over the active filter context (date/section/BU/category/assignee/search),
  // broken down by status/priority/overdue. The frontend only displays them; it
  // never recomputes. This guarantees the cards and the list always agree.
  // (The 3 "unassigned"-only cards — New Today / This Week / Waiting > 24h — still
  // read the dashboard summary, which only loads in unassigned mode below.)
  const counts = {
    total:        listCounts?.total        ?? 0,
    open:         listCounts?.open         ?? 0,
    inProgress:   listCounts?.inProgress   ?? 0,
    onHold:       listCounts?.onHold       ?? 0,
    unassigned:   listCounts?.total        ?? 0,
    overdue:      listCounts?.overdue      ?? 0,
    highPriority: listCounts?.highPriority ?? 0,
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
  // Sub-Category + Created By options come from /lookup/ticket-filters, NOT from the loaded
  // rows. This list is server-side paged, so page-derived options could only ever offer the
  // ~20 values on screen (and were empty whenever page 1 had no sub-category id at all).
  const subCategoryOptions = filterOptions.subCategoryNames.map(n => ({ value: n, label: n }))
  const createdByOptions = filterOptions.createdByNames.map(n => ({ value: n, label: n }))

  // Priority / category / assignee / date filters AND sort now all flow into the
  // backend SP (sortBy/sortDirection above), so rows arrive already ordered across
  // the FULL result set — no client-side re-sort of the current page.

  return (
    <div className="flex flex-col gap-5 min-h-0 h-[calc(100vh-6rem)] sm:h-[calc(100vh-7rem)]">
      {/* Header */}
      <div className="shrink-0 flex items-center justify-between flex-wrap gap-3">
        <div>
          <h1 className="text-[18px] sm:text-[22px] font-semibold text-foreground tracking-tight">
            {unassignedOnly ? 'Unassigned Tickets' : 'All Tickets'}
          </h1>
          <p className="text-[13px] text-muted-foreground mt-0.5">{unassignedOnly ? 'Tickets pending technician assignment' : 'Manage and track all finance tickets'}</p>
        </div>
        <div className="flex items-center gap-2">
          {(user?.role === 'Admin' || hasPermission('tickets.bulk_create')) && (
            <Button variant="outline" onClick={() => setBulkOpen(true)} className="gap-2">
              <Upload className="h-4 w-4" /> Bulk Create
            </Button>
          )}
          <Button
            onClick={() => navigate('/tickets/create')}
            className="gap-2 transition-all duration-200 hover:-translate-y-0.5 hover:shadow-lg"
            style={{ background: 'linear-gradient(135deg, #B8962E 0%, #D4AF5A 100%)', color: '#0C1524' }}
          >
            <Plus className="h-4 w-4" /> New Ticket
          </Button>
        </div>
      </div>
      <BulkCreateModal open={bulkOpen} onClose={() => setBulkOpen(false)} onDone={refreshList} />

      {/* Summary Cards — manager view shows 6 cards. Unassigned KPI hidden
          for Finance (auto-assignment matrix routes tickets directly to the
          right team; an Unassigned bucket isn't a primary workflow here).
          Unassigned-mode page keeps its own 5-card set. */}
      <div className={cn('shrink-0 grid gap-2 sm:gap-3', unassignedOnly ? 'grid-cols-3 sm:grid-cols-5' : 'grid-cols-3 sm:grid-cols-6')}>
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
          // A status card is "active" only when exactly that one status is selected.
          const onlyStatus = activeStatuses.length === 1 ? activeStatuses[0] : null
          const isActive =
            unassignedOnly
              ? (card.key === null ? !activeCard : activeCard === card.key)
              : card.key === null         ? (activeStatuses.length === 0 && !activeCard)
              : card.key === 'onHold'     ? (onlyStatus === 'Onhold' || onlyStatus === 'On Hold')
              : card.key === 'inProgress' ? (onlyStatus === 'In Progress')
              : card.key === 'unassigned' ? (activeStatuses.includes('Unassigned') || activeCard === 'unassigned')
                                          : activeCard === card.key
          const Icon = card.icon
          return (
            <button
              key={card.label}
              onClick={() => {
                // Any card changes the result set, so jump back to page 1 —
                // otherwise a stale page index (from the 23k-row TOTAL view) can
                // land beyond the filtered result and show "no matching tickets".
                setPage(1)
                // Mutex: clear both pieces of filter state, then set only what
                // this card owns. Guarantees a single highlighted card at a time.
                if (isActive) { setActiveCard(null); if (!unassignedOnly) setActiveStatuses([]); return }
                setActiveCard(null)
                if (!unassignedOnly) setActiveStatuses([])
                if (card.key === null)               return
                if (card.key === 'onHold')           { setActiveStatuses(['Onhold']); return }
                if (card.key === 'inProgress')       { setActiveStatuses(['In Progress']); return }
                if (card.key === 'unassigned')       { setActiveStatuses(['Unassigned']); return }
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
      <Card className="shrink-0 px-3 py-3 sm:px-5 sm:py-4" style={{ boxShadow: '0 1px 3px rgba(0,0,0,0.04), 0 4px 12px rgba(0,0,0,0.03)' }}>
        <div className="flex items-center gap-2 sm:gap-3">
          <div className="relative flex-[7] min-w-0">
            <Search className="absolute left-3.5 top-1/2 -translate-y-1/2 h-4 w-4 text-muted-foreground/40" />
            <Input placeholder="Search by ID or title..." value={search} onChange={e => setSearch(e.target.value)}
              className="pl-10 h-9 text-[13px] rounded-lg shadow-sm" />
          </div>
          {/* Always-visible active period (click to change) */}
          {(() => {
            const active = DATE_PRESETS.find(pr => { const r = pr.range(); return r.from === dateFrom && r.to === dateTo })
            const label = active ? active.label : `${dateFrom || 'Start'} → ${dateTo || 'Today'}`
            return (
              <button onClick={() => setShowFilters(true)} title="Change period"
                className="h-9 shrink-0 inline-flex items-center gap-1.5 rounded-lg border border-input bg-card px-3 text-[12px] font-medium text-foreground shadow-sm hover:border-muted-foreground/30 cursor-pointer">
                <CalendarRange className="h-3.5 w-3.5 text-gold" />
                <span className="hidden md:inline text-muted-foreground">Period:</span> {label}
              </button>
            )
          })()}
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
          <Button variant="outline" size="sm" className="h-9 text-[13px] gap-2 shadow-sm shrink-0" onClick={handleExport} disabled={exporting || loading || totalCount === 0}>
            <Download className="h-3.5 w-3.5" /> {exporting ? 'Exporting…' : 'Export'}
          </Button>
        </div>

        {showFilters && (
          <>
            <div className="flex items-center gap-2 sm:gap-3 flex-wrap mt-3">
              <MultiSelect
                className="min-w-[150px]"
                placeholder="All Statuses"
                values={activeStatuses}
                onChange={v => { setActiveStatuses(v as string[]); setActiveCard(null); setPage(1) }}
                options={statusTabs.filter(t => t !== 'All').map(t => ({ value: t, label: t }))}
              />
              <MultiSelect
                className="min-w-[150px]"
                placeholder="All Priorities"
                values={activePriorities}
                onChange={v => setActivePriorities(v as string[])}
                options={priorityOptions.map(p => ({ value: p, label: cleanPriority(p) }))}
              />
              <MultiSelect
                className="min-w-[160px] max-w-[260px]"
                placeholder="All Categories"
                values={activeCategories}
                onChange={v => { setActiveCategories(v as string[]); navigate(unassignedOnly ? '/tickets/unassigned' : '/tickets') }}
                options={categoryOptions.map(c => ({ value: c, label: c }))}
              />
              <MultiSelect
                className="min-w-[160px]"
                placeholder="All Assignees"
                values={activeAssignees}
                onChange={v => setActiveAssignees(v as string[])}
                options={assigneeOptions.map(a => ({ value: a, label: a }))}
              />
              {buOptions.length > 0 && (
                <MultiSelect
                  className="min-w-[160px]"
                  placeholder="All Business Units"
                  values={activeBuIds}
                  onChange={v => { setActiveBuIds(v); setPage(1) }}
                  options={buOptions}
                />
              )}
              {sectionOptions.length > 0 && (
                <MultiSelect
                  className="min-w-[150px]"
                  placeholder="All Sections"
                  values={activeSectionIds}
                  onChange={v => { setActiveSectionIds(v); setPage(1) }}
                  options={sectionOptions}
                />
              )}
              <MultiSelect
                className="min-w-[170px] max-w-[260px]"
                placeholder="All Sub-Categories"
                searchable
                values={activeSubCategoryNames}
                onChange={v => { setActiveSubCategoryNames(v); setPage(1) }}
                options={subCategoryOptions}
              />
              <MultiSelect
                className="min-w-[170px] max-w-[260px]"
                placeholder="All Created By"
                searchable
                values={activeCreatedByNames}
                onChange={v => { setActiveCreatedByNames(v); setPage(1) }}
                options={createdByOptions}
              />
            </div>
            <div className="flex items-center gap-1.5 mt-3 flex-wrap">
              <span className="text-[11px] text-muted-foreground mr-1">Period:</span>
              {DATE_PRESETS.map(pr => {
                const r = pr.range(); const active = r.from === dateFrom && r.to === dateTo
                return <button key={pr.key} onClick={() => { setDateFrom(r.from); setDateTo(r.to); setPage(1) }}
                  className={cn('px-2.5 py-1 rounded-full text-[11px] font-medium transition-all cursor-pointer', active ? 'bg-foreground text-background' : 'bg-muted text-muted-foreground hover:text-foreground')}>{pr.label}</button>
              })}
              {!DATE_PRESETS.some(pr => { const r = pr.range(); return r.from === dateFrom && r.to === dateTo }) &&
                <span className="px-2.5 py-1 rounded-full text-[11px] font-medium bg-gold/20 text-gold border border-gold/30">Custom</span>}
            </div>
            {/* Due-date filter: pick a day (or "Due Today") to see tickets due then — same-day SLA. */}
            <div className="flex items-center gap-2 mt-3 flex-wrap">
              <span className="text-[11px] text-muted-foreground mr-1">Due date:</span>
              <button onClick={() => { const d = isoDaysAgo(0); setDueDateFrom(d); setDueDateTo(d); setPage(1) }}
                className={cn('px-2.5 py-1 rounded-full text-[11px] font-medium transition-all cursor-pointer border',
                  dueDateFrom === isoDaysAgo(0) && dueDateTo === isoDaysAgo(0) ? 'bg-gold text-white border-gold' : 'bg-gold/15 text-gold border-gold/30 hover:bg-gold/25')}>Due Today</button>
              <input type="date" value={dueDateFrom} onChange={e => { setDueDateFrom(e.target.value); setPage(1) }}
                className="h-9 rounded-lg border border-input bg-card px-3 text-[13px] text-foreground cursor-pointer focus:outline-none focus:ring-2 focus:ring-gold/20 focus:border-gold shadow-sm transition-all hover:border-muted-foreground/30" />
              <span className="text-[12px] text-muted-foreground/50">&rarr;</span>
              <input type="date" value={dueDateTo} onChange={e => { setDueDateTo(e.target.value); setPage(1) }}
                className="h-9 rounded-lg border border-input bg-card px-3 text-[13px] text-foreground cursor-pointer focus:outline-none focus:ring-2 focus:ring-gold/20 focus:border-gold shadow-sm transition-all hover:border-muted-foreground/30" />
              {(dueDateFrom || dueDateTo) && <button onClick={() => { setDueDateFrom(''); setDueDateTo(''); setPage(1) }} className="text-[11px] text-muted-foreground hover:text-destructive cursor-pointer">clear</button>}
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
                  // point of the page). Date resets to the last-30-days default window.
                  setActiveStatuses(unassignedOnly ? [] : ['In Progress']); setActivePriorities([]); setActiveCategories([]); setActiveAssignees([]); setActiveBuIds([]); setActiveSectionIds([]);
                  setActiveSubCategoryNames([]); setActiveCreatedByNames([]); setDueDateFrom(''); setDueDateTo('');
                  setDateFrom(isoDaysAgo(30)); setDateTo(isoDaysAgo(0)); setSearch(''); setActiveCard(null);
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
        if (activeStatuses.length) pills.push({ label: `Status: ${activeStatuses.join(', ')}`, onClear: () => setActiveStatuses([]), color: 'info' })
        if (activePriorities.length) pills.push({ label: `Priority: ${activePriorities.map(cleanPriority).join(', ')}`, onClear: () => setActivePriorities([]), color: 'warning' })
        if (activeCategories.length) pills.push({ label: `Category: ${activeCategories.join(', ')}`, onClear: () => { setActiveCategories([]); navigate(unassignedOnly ? '/tickets/unassigned' : '/tickets') }, color: 'info' })
        if (activeAssignees.length) pills.push({ label: `Assigned: ${activeAssignees.join(', ')}`, onClear: () => setActiveAssignees([]), color: 'info' })
        if (activeBuIds.length) pills.push({ label: `BU: ${activeBuIds.map(id => buOptions.find(o => String(o.value) === String(id))?.label || id).join(', ')}`, onClear: () => setActiveBuIds([]), color: 'info' })
        if (activeSectionIds.length) pills.push({ label: `Section: ${activeSectionIds.map(id => sectionOptions.find(o => String(o.value) === String(id))?.label || id).join(', ')}`, onClear: () => setActiveSectionIds([]), color: 'info' })
        if (dateFrom || dateTo) { const preset = DATE_PRESETS.find(pr => { const r = pr.range(); return r.from === dateFrom && r.to === dateTo }); pills.push({ label: `Period: ${preset ? preset.label : `${dateFrom || '...'} - ${dateTo || '...'}`}`, onClear: () => { setDateFrom(''); setDateTo('') }, color: 'muted' }) }
        if (activeCard && activeCard !== 'highPriority') pills.push({ label: activeCard === 'open' ? 'Open' : activeCard === 'overdue' ? 'Overdue' : activeCard === 'onHold' ? 'On Hold' : activeCard === 'unassigned' ? 'Unassigned' : activeCard === 'today' ? 'New Today' : activeCard === 'thisWeek' ? 'This Week' : activeCard === 'olderThan24h' ? 'Waiting > 24h' : activeCard, onClear: () => setActiveCard(null), color: 'muted' })
        // Only show card pill for highPriority if no priority filter set (avoid duplicate)
        if (activeCard === 'highPriority' && !activePriorities.length) pills.push({ label: 'High Priority', onClear: () => setActiveCard(null), color: 'warning' })
        // URL drilldown pills - only show for params NOT already reflected in dropdowns
        const drilldownPills = [
          urlOverdue === 'true' && 'Overdue only',
          urlSlaBreached === 'true' && 'SLA Breached',
          urlPendingOnly === 'true' && !activeStatuses.some(st => /progress/i.test(st)) && 'Open (Pending)',
          urlStatusId && activeStatuses.length === 0 && `Status: ${urlStatusId === '2' ? 'On Hold' : urlStatusId === '1' ? 'In Progress' : urlStatusId === '3' ? 'Completed' : urlStatusId === '4' ? 'Resolved' : urlStatusId}`,
          urlCreatedDateFrom && urlCreatedDateTo && !dateFrom && `Created: ${monthNames[Number(urlCreatedDateFrom.split('-')[1])]} ${urlCreatedDateFrom.split('-')[0]}`,
        ].filter(Boolean).join(' · ')
        if (drilldownPills) pills.push({ label: drilldownPills, onClear: () => { setActiveStatuses([]); setActivePriorities([]); setActiveCategories([]); setActiveAssignees([]); setActiveBuIds([]); setActiveSectionIds([]); setActiveCard(null); setDateFrom(''); setDateTo(''); navigate(unassignedOnly ? '/tickets/unassigned' : '/tickets') }, color: 'info' })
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
            <button onClick={() => { setActiveStatuses([]); setActivePriorities([]); setActiveCategories([]); setActiveAssignees([]); setActiveBuIds([]); setActiveSectionIds([]); setActiveCard(null); setDateFrom(''); setDateTo(''); navigate(unassignedOnly ? '/tickets/unassigned' : '/tickets') }}
              className="text-[11px] text-destructive hover:underline cursor-pointer ml-1">
              Reset All
            </button>
          </div>
        )
      })()}

      {/* Table */}
      <Card className="flex-1 min-h-0 flex flex-col overflow-hidden" style={{ boxShadow: '0 1px 2px rgba(0,0,0,0.04), 0 3px 10px rgba(0,0,0,0.05)' }}>
        <div className="flex-1 min-h-0 overflow-auto">
          <table className="w-full min-w-[1560px]">
            <thead className="sticky top-0 z-10 [&_th]:bg-card">
              <tr style={{ borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0'}` }}>
                {isAdmin && !unassignedOnly && (
                  <th className="py-2.5 px-2 pl-4 w-8">
                    <input type="checkbox" aria-label="Select all on page" className="cursor-pointer"
                      checked={filteredTickets.length > 0 && filteredTickets.every(t => selectedTickets.has(t.workOrderId))}
                      onChange={e => setSelectedTickets(e.target.checked ? new Set(filteredTickets.map(t => t.workOrderId)) : new Set())} />
                  </th>
                )}
                {[
                  { label: '#', field: '' },
                  { label: 'ID', field: '' },
                  { label: 'Section', field: '' },
                  { label: 'Category', field: '' },
                  { label: 'Sub-Category', field: '' },
                  { label: 'Subject', field: 'title' },
                  { label: '', field: '' },
                  { label: 'Status', field: 'statusName' },
                  { label: 'Priority', field: 'priorityName' },
                  { label: 'Business Unit', field: '' },
                  ...(unassignedOnly ? [] : [{ label: 'Assigned To', field: 'technicianName' }]),
                  ...(unassignedOnly ? [] : [{ label: 'Created By', field: '' }, { label: 'Created', field: 'createdDate' }]),
                  // Unassigned tickets aren't actionable on a Due Date yet
                  // (no consultant accountable), so we surface Created Date
                  // instead — answers "how long has this been waiting?".
                  unassignedOnly ? { label: 'Created', field: 'createdDate' } : { label: 'Due Date', field: 'dueDate' },
                  ...(unassignedOnly ? [{ label: 'Action', field: '' }] : []),
                ].map(col => (
                  <th key={col.label || 'spacer'}
                    className={cn(
                      'text-left py-2.5 px-4 text-[10px] font-semibold uppercase text-muted-foreground tracking-wider',
                      col.label === 'Subject' && 'pl-5 w-[38%]',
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
                    <td className="py-4 px-5" colSpan={14}>
                      <div className="flex items-center gap-3">
                        <div className="h-4 w-16 bg-muted rounded animate-pulse" />
                        <div className="h-4 w-48 bg-muted rounded animate-pulse" />
                      </div>
                    </td>
                  </tr>
                ))
              ) : filteredTickets.length === 0 ? (
                <tr>
                  <td colSpan={14} className="py-20 text-center">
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
                      onClick={e => (e.metaKey || e.ctrlKey) ? window.open(`/tickets/${t.workOrderId}`, '_blank', 'noopener') : navigate(`/tickets/${t.workOrderId}`)}
                    >
                      {isAdmin && !unassignedOnly && (
                        <td className="py-3.5 px-2 pl-4 w-8" onClick={e => e.stopPropagation()}>
                          <input type="checkbox" className="cursor-pointer" aria-label={`Select ticket ${t.workOrderId}`}
                            checked={selectedTickets.has(t.workOrderId)}
                            onChange={() => setSelectedTickets(prev => { const n = new Set(prev); n.has(t.workOrderId) ? n.delete(t.workOrderId) : n.add(t.workOrderId); return n })} />
                        </td>
                      )}
                      {/* Serial # */}
                      <td className="py-3.5 px-2 pl-4 text-[11px] tabular-nums text-muted-foreground/40 w-8">{(page - 1) * pageSize + i + 1}</td>
                      {/* Ticket ID */}
                      <td className="py-3.5 px-4 whitespace-nowrap">
                        <Link to={`/tickets/${t.workOrderId}`} onClick={e => e.stopPropagation()} className="text-[12px] tabular-nums font-mono font-semibold text-gold hover:underline">{formatTicketId(t.workOrderId)}</Link>
                      </td>
                      {/* Section (AP / AR) */}
                      <td className="py-3.5 px-4 text-[12px] font-medium text-foreground whitespace-nowrap" title={t.sectionName || ''}>{t.sectionCode || t.sectionName || '-'}</td>
                      {/* Category / Sub-Category (from finance taxonomy) */}
                      <td className="py-3.5 px-4 text-[12px] text-muted-foreground max-w-[180px] truncate" title={t.categoryName || ''}>{t.categoryName || '-'}</td>
                      <td className="py-3.5 px-4 text-[12px] text-muted-foreground max-w-[180px] truncate" title={t.subCategoryName || ''}>{t.subCategoryName || '-'}</td>
                      {/* Subject */}
                      <td className="py-3.5 px-4">
                        <Link to={`/tickets/${t.workOrderId}`} onClick={e => e.stopPropagation()} className="text-[13px] font-semibold text-foreground line-clamp-2 leading-tight hover:underline hover:text-gold">{t.title}</Link>
                      </td>

                      {/* Hover actions */}
                      <td className="py-3 px-1 w-10">
                        {isHovered && (
                          <div className="flex items-center gap-0.5 animate-fade-in-up" style={{ animationDuration: '100ms' }}>
                            <button className="p-1 rounded hover:bg-accent/20 text-muted-foreground/50 hover:text-foreground transition-colors" title="View" onClick={e => { e.stopPropagation(); navigate(`/tickets/${t.workOrderId}`) }}>
                              <Eye className="h-3.5 w-3.5" />
                            </button>
                            <button className="p-1 rounded hover:bg-accent/20 text-muted-foreground/50 hover:text-foreground transition-colors" title="Open in new tab" onClick={e => { e.stopPropagation(); window.open(`/tickets/${t.workOrderId}`, '_blank', 'noopener') }}>
                              <ExternalLink className="h-3.5 w-3.5" />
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

                      {/* Business Unit */}
                      <td className="py-3 px-4 text-[12px] text-foreground whitespace-nowrap" title={t.businessUnitName || ''}>{t.buCode || t.businessUnitName || '-'}</td>

                      {/* Assigned To */}
                      {!unassignedOnly && (
                        <td className="py-3 px-4">
                          {t.technicianName ? (
                            <div className="flex items-center gap-2 min-w-0">
                              <Avatar name={t.technicianName} size="sm" className="h-6 w-6 shrink-0 text-[9px]" />
                              <span className="text-[12px] text-foreground leading-tight">{t.technicianName}</span>
                            </div>
                          ) : (
                            <span className="text-[11px] text-muted-foreground/40 italic">Unassigned</span>
                          )}
                        </td>
                      )}

                      {/* Created By + Created (timestamp) */}
                      {!unassignedOnly && (
                        <td className="py-3 px-4 text-[12px] text-foreground whitespace-nowrap">{t.createdByName || '-'}</td>
                      )}
                      {!unassignedOnly && (
                        <td className="py-3 px-4 text-[12px] text-muted-foreground tabular-nums whitespace-nowrap">
                          {fmtCompact(t.createdDate)}
                        </td>
                      )}

                      {/* Due Date in manager mode · Created Date in unassigned mode.
                          Unassigned tickets don't have a consultant accountable for
                          the SLA clock yet, so "how long has this been waiting?" is
                          the more useful answer there. */}
                      <td className="py-3 px-4 pr-5 whitespace-nowrap">
                        {unassignedOnly ? (
                          <span className="text-[12px] tabular-nums text-foreground">
                            {fmtCompact(t.createdDate)}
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
          <div className="shrink-0 flex flex-col sm:flex-row items-start sm:items-center justify-between gap-2 px-4 sm:px-5 py-3" style={{ borderTop: `1px solid ${isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0'}` }}>
            <span className="text-[12px] text-muted-foreground tabular-nums">
              {filteredTickets.length} / {totalCount.toLocaleString()} ticket{totalCount !== 1 ? 's' : ''}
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

      {/* ADMIN: floating bulk-reassign bar (mirrors the Unassigned queue's bulk-assign UX) */}
      {isAdmin && !unassignedOnly && selectedTickets.size > 0 && (
        <div className="fixed bottom-6 left-1/2 -translate-x-1/2 z-40 flex items-center gap-3 rounded-xl border bg-card px-4 py-2.5 shadow-xl">
          <span className="text-[12px] font-medium text-foreground tabular-nums">{selectedTickets.size} selected</span>
          <button onClick={() => setSelectedTickets(new Set())} className="text-[12px] text-muted-foreground hover:text-foreground flex items-center gap-1"><X className="h-3.5 w-3.5" /> Clear</button>
          <Button size="sm" onClick={() => setShowBulkReassign(true)} className="gap-1.5 h-8 text-[12px]"><Users className="h-3.5 w-3.5" /> Bulk reassign {selectedTickets.size}</Button>
        </div>
      )}

      {showBulkReassign && (
        <BulkReassignModal
          mode="ticket"
          ids={Array.from(selectedTickets)}
          onClose={() => setShowBulkReassign(false)}
          onDone={() => { setShowBulkReassign(false); setSelectedTickets(new Set()); setReloadNonce(n => n + 1) }}
        />
      )}
    </div>
  )
}
