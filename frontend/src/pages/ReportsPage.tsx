import { useState, useEffect, useRef } from 'react'
import { useNavigate } from 'react-router'
import { Search, Download, RefreshCw, FileText, Clock, PauseCircle, CheckCircle2, AlertTriangle, SlidersHorizontal, ChevronDown, ChevronLeft, ChevronRight, Loader2, CalendarRange } from 'lucide-react'
import { Button } from '@/components/ui/button'
import { Input } from '@/components/ui/input'
import { Card } from '@/components/ui/card'
import { Badge } from '@/components/ui/badge'
import { MultiSelect } from '@/components/ui/multi-select'
import { cn, formatTicketId } from '@/lib/utils'
import { useDarkMode } from '@/hooks/useDarkMode'
import { api } from '@/services/api'
import { useAuth } from '@/context/AuthContext'
import { formatDateTime } from '@/lib/datetime'
import { taskService, type FinanceTask, type AssignableUser } from '@/services/taskService'

// Local-date ISO (yyyy-mm-dd) n days ago (0 = today), timezone-safe.
const isoDaysAgo = (n: number) => { const d = new Date(); d.setDate(d.getDate() - n); const o = new Date(d.getTime() - d.getTimezoneOffset() * 60000); return o.toISOString().slice(0, 10) }
// Persisted report date range. Default = last 30 days (rolling) until the user picks one.
const REPORTS_RANGE_KEY = 'reports_date_range'
const loadSavedRange = () => { try { const s = JSON.parse(localStorage.getItem(REPORTS_RANGE_KEY) || 'null'); if (s && typeof s.from === 'string' && typeof s.to === 'string') return s } catch { /* ignore */ } return null }
// Quick date-range presets shown as pills so the active window is always visible.
const DATE_PRESETS: { key: string; label: string; range: () => { from: string; to: string } }[] = [
  { key: '7', label: 'Last 7 days', range: () => ({ from: isoDaysAgo(7), to: isoDaysAgo(0) }) },
  { key: '30', label: 'Last 30 days', range: () => ({ from: isoDaysAgo(30), to: isoDaysAgo(0) }) },
  { key: '90', label: 'Last 90 days', range: () => ({ from: isoDaysAgo(90), to: isoDaysAgo(0) }) },
  { key: 'ytd', label: 'This year', range: () => ({ from: `${new Date().getFullYear()}-01-01`, to: isoDaysAgo(0) }) },
  { key: 'all', label: 'All time', range: () => ({ from: '', to: '' }) },
]

const TASK_STATUSES = ['Pending', 'In Progress', 'Awaiting Approval', 'Completed', 'Cancelled']
const DECISION_STATUSES = ['Approved', 'Rejected']
type ReportView = 'tickets' | 'tasks' | 'approvals'

interface ReportItem {
  workOrderId: number; title: string; requesterName: string | null
  dueDate: string | null; ticketStatus: string; createdDate: string; category: string; subCategory?: string | null
  priority: string | null
  technicianName: string | null; firstActionDate: string | null
  responseTimeDays: number | null; lastActionDate: string | null
  dateClosed: string | null; resolutionTimeDays: number | null
  internalNotes: string | null; reviewComments: string | null; isOverdue: boolean
}

// Report dates carry the timestamp (date + time) — used by the on-screen table
// and the CSV/xlsx exports so every date column shows exactly when it happened.
function formatDate(d: string | null) {
  return formatDateTime(d) || ''
}

function ageBucket(createdDate: string, closedDate: string | null): string {
  const start = new Date(createdDate)
  const end = closedDate ? new Date(closedDate) : new Date()
  const days = Math.floor((end.getTime() - start.getTime()) / (1000 * 60 * 60 * 24))
  if (days <= 3) return '0-3d'
  if (days <= 7) return '4-7d'
  if (days <= 14) return '8-14d'
  if (days <= 30) return '15-30d'
  return '30d+'
}

export function ReportsPage() {
  const navigate = useNavigate()
  const isDark = useDarkMode()
  const { lookups } = useAuth()
  const [data, setData] = useState<ReportItem[]>([])
  const [loading, setLoading] = useState(true)
  const [exporting, setExporting] = useState(false)
  const [search, setSearch] = useState('')
  const [techFilter, setTechFilter] = useState('')
  const [statusFilters, setStatusFilters] = useState<string[]>([])
  const [activeCategories, setActiveCategories] = useState<string[]>([])
  const [activeSubCategories, setActiveSubCategories] = useState<string[]>([])
  // Default to the last 30 days (through today) so Reports loads a bounded window
  // server-side; the user can widen From/To manually and that choice persists.
  const [dateFrom, setDateFrom] = useState(() => loadSavedRange()?.from ?? isoDaysAgo(30))
  const [dateTo, setDateTo] = useState(() => loadSavedRange()?.to ?? isoDaysAgo(0))
  const [showFilters, setShowFilters] = useState<boolean>(false)
  const [page, setPage] = useState(1)
  const [totalCount, setTotalCount] = useState(0)
  const [kpi, setKpi] = useState({ inProgress: 0, onHold: 0, resolved: 0, overdue: 0 })
  const pageSize = 50

  // Tickets vs Tasks report view. Tasks view is one row per task (task id +
  // who solved it + approval). Switching views resets the filters since the
  // assignee/status id-spaces differ (technicians vs users; ticket vs task statuses).
  const [view, setView] = useState<ReportView>('tickets')
  const [taskData, setTaskData] = useState<FinanceTask[]>([])
  const [users, setUsers] = useState<AssignableUser[]>([])
  const usersFetched = useRef(false)
  const switchView = (v: ReportView) => { if (v === view) return; setView(v); setTechFilter(''); setStatusFilters([]); setActiveCategories([]); setActiveSubCategories([]); setSearch(''); setPage(1) }

  // Persist the date range once the user changes it (skip the initial rolling default,
  // so a fresh session always starts on the last 30 days until they pick a window).
  const rangeMounted = useRef(false)
  useEffect(() => {
    if (!rangeMounted.current) { rangeMounted.current = true; return }
    try { localStorage.setItem(REPORTS_RANGE_KEY, JSON.stringify({ from: dateFrom, to: dateTo })) } catch { /* ignore */ }
  }, [dateFrom, dateTo])
  const isTaskShaped = view === 'tasks' || view === 'approvals'

  // The assignable-users list only feeds the (collapsed) Filters dropdown on the
  // tasks/approvals views. Fetch it lazily the first time the user is on a
  // task-shaped view with Filters open; the ref guard keeps it one-shot.
  useEffect(() => {
    if (!isTaskShaped || !showFilters || usersFetched.current) return
    usersFetched.current = true
    taskService.assignableUsers().then(r => setUsers(r.data || [])).catch(() => { usersFetched.current = false })
  }, [isTaskShaped, showFilters])

  const buildParams = (p: number, forExport = false) => {
    const params = new URLSearchParams()
    if (techFilter) params.append('technicianId', techFilter)
    if (search) params.append('searchTerm', search)
    if (statusFilters.length) params.append('status', statusFilters.join(','))
    if (activeCategories.length) params.append('categoryNames', activeCategories.join(','))
    if (activeSubCategories.length) params.append('subCategoryNames', activeSubCategories.join(','))
    if (dateFrom) params.append('createdDateFrom', dateFrom)
    if (dateTo) params.append('createdDateTo', dateTo)
    params.append('page', forExport ? '1' : String(p))
    params.append('pageSize', forExport ? '100000' : String(pageSize))
    return params
  }

  const loadData = (p = page) => {
    setLoading(true)
    if (view === 'approvals') {
      taskService.approvalHistory({
        approverUserId: techFilter ? Number(techFilter) : undefined,
        decision: statusFilters.length ? statusFilters.join(',') : undefined, search: search || undefined,
        createdDateFrom: dateFrom || undefined, createdDateTo: dateTo || undefined,
        page: p, pageSize,
      }).then(res => {
        setTaskData(res.data?.items || [])
        setTotalCount(res.data?.totalCount || 0)
      }).catch(() => {}).finally(() => setLoading(false))
      return
    }
    if (view === 'tasks') {
      taskService.report({
        assigneeUserId: techFilter ? Number(techFilter) : undefined,
        status: statusFilters.length ? statusFilters.join(',') : undefined, search: search || undefined,
        categoryNames: activeCategories.length ? activeCategories.join(',') : undefined, subCategoryNames: activeSubCategories.length ? activeSubCategories.join(',') : undefined,
        createdDateFrom: dateFrom || undefined, createdDateTo: dateTo || undefined,
        page: p, pageSize,
      }).then(res => {
        setTaskData(res.data?.items || [])
        setTotalCount(res.data?.totalCount || 0)
      }).catch(() => {}).finally(() => setLoading(false))
      return
    }
    api.get<any>(`/workorders/contract-tracking?${buildParams(p).toString()}`)
      .then(res => {
        const d = res.data || {}
        setData(d.items || [])
        setTotalCount(d.totalCount || 0)
        setKpi({ inProgress: d.inProgress || 0, onHold: d.onHold || 0, resolved: d.resolved || 0, overdue: d.overdue || 0 })
      })
      .catch(() => {})
      .finally(() => setLoading(false))
  }

  // All filtering is server-side; changing a filter (or the view) resets to page 1.
  useEffect(() => { loadData(page) }, [view, page, techFilter, statusFilters, activeCategories, activeSubCategories, dateFrom, dateTo])
  const applyFilters = () => { if (page !== 1) setPage(1); else loadData(1) }

  // Master technician + status lookups come from AuthContext (cached single
  // /api/lookup/all roundtrip on bootstrap). Keeps Reports dropdowns in sync
  // with All Tickets / Unassigned and avoids deriving options from visible rows.
  const technicians = (lookups?.technicians ?? []).map(t => ({ technicianId: t.id, technicianName: t.name }))
  const statusOptions = lookups?.statuses?.length
    ? lookups.statuses.filter(s => s.isActive).map(s => s.name)
    : Array.from(new Set(data.map(d => d.ticketStatus).filter(Boolean))).sort((a, b) => a.localeCompare(b))
  // Category + Sub-Category options come from the loaded rows for the active view
  // (tickets vs tasks id-spaces differ). Server filters by NAME, matching the report columns.
  const categoryOptions = Array.from(new Set(
    (view === 'tickets' ? data.map(d => d.category) : taskData.map(t => (t as any).categoryName)).filter(Boolean) as string[]
  )).sort((a, b) => a.localeCompare(b))
  const subCategoryOptions = Array.from(new Set(
    (view === 'tickets' ? data.map(d => (d as any).subCategory) : taskData.map(t => (t as any).subCategoryName)).filter(Boolean) as string[]
  )).sort((a, b) => a.localeCompare(b))

  // `data` is the current server page; the KPI counts + total come from the
  // server (computed over the whole filtered set, not just this page).
  const filtered = data
  const total = totalCount
  const inProgress = kpi.inProgress
  const onHold = kpi.onHold
  const resolved = kpi.resolved
  const overdue = kpi.overdue
  const totalPages = Math.max(1, Math.ceil(totalCount / pageSize))

  const handleExport = async () => {
    setExporting(true)
    try {
    // Export the WHOLE filtered set (not just the visible page), bounded by the date scope.
    let rows: Record<string, unknown>[] = []
    let base = 'Report'
    if (view === 'approvals') {
      const res = await taskService.approvalHistory({
        approverUserId: techFilter ? Number(techFilter) : undefined,
        decision: statusFilters.length ? statusFilters.join(',') : undefined, search: search || undefined,
        createdDateFrom: dateFrom || undefined, createdDateTo: dateTo || undefined,
        page: 1, pageSize: 100000,
      })
      const all = res.data?.items || []
      if (all.length === 0) return
      rows = all.map(t => ({
        'Task ID': t.taskId,
        'Ticket': formatTicketId(t.parentWorkOrderId),
        'Task': t.title,
        'Solver': t.assignedToName || '',
        'Approver': t.approverName || '',
        'Decision': t.approvalStatus || '',
        'Reworked': t.wasReworked ? (t.reworkCount ? `Yes (${t.reworkCount})` : 'Yes') : 'No',
        'Decided On': t.approvalDate ? new Date(t.approvalDate) : '',
        'Remarks': t.approvalRemarks || '',
      }))
      base = 'Approval_History'
    } else if (view === 'tasks') {
      const res = await taskService.report({
        assigneeUserId: techFilter ? Number(techFilter) : undefined,
        status: statusFilters.length ? statusFilters.join(',') : undefined, search: search || undefined,
        categoryNames: activeCategories.length ? activeCategories.join(',') : undefined, subCategoryNames: activeSubCategories.length ? activeSubCategories.join(',') : undefined,
        createdDateFrom: dateFrom || undefined, createdDateTo: dateTo || undefined,
        page: 1, pageSize: 100000,
      })
      const all = res.data?.items || []
      if (all.length === 0) return
      rows = all.map(t => ({
        'Task ID': t.taskId,
        'Ticket': formatTicketId(t.parentWorkOrderId),
        'Ticket Title': t.parentTicketTitle || '',
        'Task': t.title,
        'Solver': t.assignedToName || '',
        'Status': t.status,
        'Created': new Date(t.createdDate),
        'Completed': t.completedDate ? new Date(t.completedDate) : '',
        'Approver': t.approverName || '',
        'Approval': t.approvalStatus || '',
        'Reworked': t.wasReworked ? (t.reworkCount ? `Yes (${t.reworkCount})` : 'Yes') : 'No',
      }))
      base = 'Tasks_Report'
    } else {
      // Tickets view => a real .xlsx AUDIT TIMELINE. One row per timeline event (ticket
      // lifecycle + task actions: added/completed/approved/rejected/on-hold) with who did
      // what, when. The ticket-context columns are VERTICALLY MERGED across that ticket's
      // events, so the Ticket ID (and its details) appear ONCE per ticket — no duplication.
      const res = await api.get<any>(`/workorders/contract-tracking?${buildParams(1, true).toString()}`)
      const all: ReportItem[] = res.data?.items || []
      if (all.length === 0) return
      const NA = 'N/A'
      const ids = all.map(d => d.workOrderId).join(',')
      let events: any[] = []
      try { const hb = await api.post<any>('/workorders/history-batch', { ids }); events = (hb as any).data ?? hb ?? [] } catch { events = [] }
      const byWo: Record<number, any[]> = {}
      for (const e of events) (byWo[e.workOrderId] ||= []).push(e)

      const ExcelJS = (await import('exceljs')).default
      const wb = new ExcelJS.Workbook()
      const ws = wb.addWorksheet('Ticket Timeline', { views: [{ state: 'frozen', ySplit: 1 }] })
      ws.columns = [
        { header: 'Ticket ID', key: 'ticketId', width: 15 },
        { header: 'Subject', key: 'subject', width: 32 },
        { header: 'Section', key: 'section', width: 9 },
        { header: 'Business Unit', key: 'bu', width: 16 },
        { header: 'Category', key: 'category', width: 20 },
        { header: 'Sub-Category', key: 'subCategory', width: 24 },
        { header: 'Requester', key: 'requester', width: 20 },
        { header: 'Assignee', key: 'assignee', width: 20 },
        { header: 'Priority', key: 'priority', width: 10 },
        { header: 'Status', key: 'status', width: 14 },
        { header: 'Created', key: 'created', width: 18 },
        { header: 'Due By', key: 'dueBy', width: 18 },
        { header: 'Closed', key: 'closed', width: 18 },
        { header: 'Overdue', key: 'overdue', width: 8 },
        { header: '#', key: 'seq', width: 5 },
        { header: 'Action', key: 'action', width: 20 },
        { header: 'Details', key: 'details', width: 55 },
        { header: 'Done By', key: 'doneBy', width: 22 },
        { header: 'Role', key: 'role', width: 12 },
        { header: 'Done On', key: 'doneOn', width: 18 },
      ]
      const hr = ws.getRow(1); hr.height = 22
      hr.font = { bold: true, color: { argb: 'FFFFFFFF' } }
      hr.alignment = { vertical: 'middle', wrapText: true }
      hr.eachCell(c => { c.fill = { type: 'pattern', pattern: 'solid', fgColor: { argb: 'FF0F2B5B' } } })
      const CTX = 14 // ticket-context columns A..N are merged per ticket
      for (const d of all) {
        const evs = byWo[d.workOrderId]?.length ? byWo[d.workOrderId] : [null]
        const start = ws.rowCount + 1
        for (const e of evs) {
          ws.addRow({
            ticketId: formatTicketId(d.workOrderId),
            subject: d.title || NA, section: (d as any).section || NA, bu: (d as any).businessUnit || NA,
            category: d.category || NA, subCategory: (d as any).subCategory || NA,
            requester: d.requesterName || NA, assignee: d.technicianName || 'Unassigned',
            priority: d.priority || NA, status: d.ticketStatus || NA,
            created: formatDateTime(d.createdDate) || NA, dueBy: formatDateTime(d.dueDate) || NA, closed: formatDateTime(d.dateClosed) || NA,
            overdue: d.isOverdue ? 'YES' : 'NO',
            seq: e ? e.eventSeq : 1,
            action: e ? (e.eventType || NA) : 'No timeline history',
            details: e ? (e.details || e.eventDescription || NA) : NA,
            doneBy: e ? (e.doneBy || NA) : NA,
            role: e ? (e.doneByRole || NA) : NA,
            doneOn: e ? (formatDateTime(e.doneOn) || NA) : NA,
          })
        }
        const end = ws.rowCount
        if (end > start) for (let ci = 1; ci <= CTX; ci++) ws.mergeCells(start, ci, end, ci)
      }
      ws.eachRow((row, i) => {
        if (i === 1) return
        row.alignment = { vertical: 'top', wrapText: true }
        row.eachCell(c => { c.border = { bottom: { style: 'hair', color: { argb: 'FFE2E8F0' } } } })
      })
      const consultant = technicians.find(t => String(t.technicianId) === techFilter)
      const fnbase = 'Ticket_Timeline' + (consultant ? '_' + consultant.technicianName.replace(/\s+/g, '_') : '')
      const today = new Date().toISOString().slice(0, 10)
      const dateSuffix = dateFrom || dateTo ? `_${dateFrom || 'start'}_to_${dateTo || 'today'}` : ''
      const buf = await wb.xlsx.writeBuffer()
      const blob = new Blob([buf], { type: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet' })
      const url = URL.createObjectURL(blob)
      const a = document.createElement('a'); a.href = url; a.download = `${fnbase}${dateSuffix}_${today}.xlsx`; a.click(); URL.revokeObjectURL(url)
      return
    }
    const headers = Object.keys(rows[0] || {})
    const escape = (v: unknown) => `"${String(v ?? '').replace(/"/g, '""')}"`
    const csvLines = [
      headers.map(escape).join(','),
      ...rows.map(r => headers.map(h => {
        const v = (r as any)[h]
        return escape(v instanceof Date ? formatDate(v.toISOString()) : v)
      }).join(',')),
    ]
    const csv = '﻿' + csvLines.join('\r\n')
    const blob = new Blob([csv], { type: 'text/csv;charset=utf-8' })
    const url = URL.createObjectURL(blob)
    const a = document.createElement('a'); a.href = url
    const today = new Date().toISOString().slice(0, 10)
    const dateSuffix = dateFrom || dateTo ? `_${dateFrom || 'start'}_to_${dateTo || 'today'}` : ''
    a.download = `${base}${dateSuffix}_${today}.csv`
    a.click(); URL.revokeObjectURL(url)
    } finally { setExporting(false) }
  }

  return (
    <div className="flex flex-col gap-5 min-h-0 h-[calc(100vh-6rem)] sm:h-[calc(100vh-7rem)]">
      {/* Header */}
      <div className="shrink-0 flex items-center justify-between flex-wrap gap-3">
        <div>
          <h1 className="text-[22px] font-semibold text-foreground tracking-tight">Reports</h1>
          <p className="text-[13px] text-muted-foreground mt-0.5">Ticket metrics and tracking by team member</p>
        </div>
        <div className="flex items-center gap-2">
          <div className="inline-flex rounded-lg border border-input bg-card p-0.5 shadow-sm">
            {(['tickets', 'tasks', 'approvals'] as const).map(v => (
              <button key={v} onClick={() => switchView(v)}
                className={cn('px-3.5 h-8 text-[12px] font-medium rounded-md transition-colors capitalize cursor-pointer',
                  view === v ? 'bg-gold/15 text-foreground' : 'text-muted-foreground hover:text-foreground')}>
                {v}
              </button>
            ))}
          </div>
          <Button variant="outline" className="gap-2 shadow-sm" onClick={handleExport} disabled={exporting || (isTaskShaped ? taskData.length : data.length) === 0}>
            {exporting ? <><Loader2 className="h-4 w-4 animate-spin" /> Generating…</> : <><Download className="h-4 w-4" /> Download Report</>}
          </Button>
        </div>
      </div>

      {/* Summary Cards (ticket KPIs only) */}
      {view === 'tickets' && (
      <div className="shrink-0 grid grid-cols-2 sm:grid-cols-3 lg:grid-cols-5 gap-3">
        {[
          { label: 'Total', value: total, icon: FileText, color: '#0F2B5B', bg: '#F0F4FA', border: '#D0DAEA' },
          { label: 'In Progress', value: inProgress, icon: Clock, color: '#2563EB', bg: '#EFF6FF', border: '#BFDBFE' },
          { label: 'On Hold', value: onHold, icon: PauseCircle, color: '#D97706', bg: '#FFFBEB', border: '#FDE68A' },
          { label: 'Resolved', value: resolved, icon: CheckCircle2, color: '#16A34A', bg: '#ECFDF5', border: '#A7F3D0' },
          { label: 'Overdue', value: overdue, icon: AlertTriangle, color: '#DC2626', bg: '#FEF2F2', border: '#FECACA' },
        ].map(s => (
          <div key={s.label} className="rounded-xl px-4 py-3" style={{ background: isDark ? `${s.color}10` : s.bg, border: `1px solid ${isDark ? `${s.color}20` : s.border}` }}>
            <div className="flex items-center justify-between mb-1">
              <span className="text-[10px] font-semibold text-muted-foreground uppercase tracking-wider">{s.label}</span>
              <s.icon className="h-3.5 w-3.5" style={{ color: s.color, opacity: 0.6 }} />
            </div>
            <span className="text-[22px] font-bold tabular-nums" style={{ color: isDark ? '#FFF' : s.color }}>{s.value}</span>
          </div>
        ))}
      </div>
      )}

      {/* Filters — same collapsible pattern as All Tickets / Unassigned: lean
          toolbar by default (search + Filters toggle + Apply), advanced row
          (consultant, status, date range, Clear) tucked behind a chevron. */}
      <Card className="shrink-0 px-3 py-3 sm:px-5 sm:py-4" style={{ boxShadow: '0 1px 3px rgba(0,0,0,0.04), 0 4px 12px rgba(0,0,0,0.03)' }}>
        <div className="flex items-center gap-2 sm:gap-3">
          <div className="relative flex-[7] min-w-0">
            <Search className="absolute left-3.5 top-1/2 -translate-y-1/2 h-4 w-4 text-muted-foreground/40" />
            <Input placeholder="Search by ID or title..." value={search}
              onChange={e => setSearch(e.target.value)}
              onKeyDown={e => e.key === 'Enter' && applyFilters()}
              className="pl-10 h-9 text-[13px] rounded-lg shadow-sm" />
          </div>
          {/* Always-visible active reporting period (click to change) */}
          {(() => {
            const active = DATE_PRESETS.find(pr => { const r = pr.range(); return r.from === dateFrom && r.to === dateTo })
            const label = active ? active.label : `${dateFrom || 'Start'} → ${dateTo || 'Today'}`
            return (
              <button onClick={() => setShowFilters(true)} title="Change reporting period"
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
          <Button variant="outline" size="sm" className="h-9 text-[13px] gap-2 shadow-sm shrink-0" onClick={applyFilters}>
            <RefreshCw className="h-3.5 w-3.5" /> Apply
          </Button>
        </div>

        {showFilters && (
          <>
            <div className="flex items-center gap-2 sm:gap-3 flex-wrap mt-3">
              <select value={techFilter} onChange={e => { setTechFilter(e.target.value); setPage(1) }}
                className="h-9 rounded-lg border border-input bg-card px-3 text-[13px] text-foreground cursor-pointer focus:outline-none focus:ring-2 focus:ring-gold/20 focus:border-gold shadow-sm transition-all hover:border-muted-foreground/30">
                <option value="">{view === 'approvals' ? 'All Approvers' : 'All Assignees'}</option>
                {view === 'tickets'
                  ? technicians.map(t => <option key={t.technicianId} value={t.technicianId}>{t.technicianName}</option>)
                  : users.map(u => <option key={u.userId} value={u.userId}>{u.fullName}</option>)}
              </select>
              <MultiSelect
                className="min-w-[160px]"
                placeholder={view === 'approvals' ? 'All Decisions' : 'All Statuses'}
                values={statusFilters}
                onChange={v => { setStatusFilters(v as string[]); setPage(1) }}
                options={(view === 'tickets' ? statusOptions : view === 'approvals' ? DECISION_STATUSES : TASK_STATUSES).map(s => ({ value: s, label: s }))}
              />
              {view !== 'approvals' && (
                <MultiSelect
                  className="min-w-[160px] max-w-[240px]"
                  placeholder="All Categories"
                  searchable
                  values={activeCategories}
                  onChange={v => { setActiveCategories(v as string[]); setPage(1) }}
                  options={categoryOptions.map(c => ({ value: c, label: c }))}
                />
              )}
              {view !== 'approvals' && (
                <MultiSelect
                  className="min-w-[160px] max-w-[240px]"
                  placeholder="All Sub-Categories"
                  searchable
                  values={activeSubCategories}
                  onChange={v => { setActiveSubCategories(v as string[]); setPage(1) }}
                  options={subCategoryOptions.map(c => ({ value: c, label: c }))}
                />
              )}
            </div>
            <div className="flex items-center gap-1.5 mt-3 flex-wrap">
              <span className="text-[11px] text-muted-foreground mr-1">Period:</span>
              {DATE_PRESETS.map(p => {
                const r = p.range(); const active = r.from === dateFrom && r.to === dateTo
                return <button key={p.key} onClick={() => { setDateFrom(r.from); setDateTo(r.to); setPage(1) }}
                  className={cn('px-2.5 py-1 rounded-full text-[11px] font-medium transition-all cursor-pointer', active ? 'bg-foreground text-background' : 'bg-muted text-muted-foreground hover:text-foreground')}>{p.label}</button>
              })}
              {!DATE_PRESETS.some(p => { const r = p.range(); return r.from === dateFrom && r.to === dateTo }) &&
                <span className="px-2.5 py-1 rounded-full text-[11px] font-medium bg-gold/20 text-gold-foreground border border-gold/30">Custom</span>}
            </div>
            <div className="flex items-center gap-3 mt-3 flex-wrap">
              <div className="flex items-center gap-2">
                <input type="date" value={dateFrom} onChange={e => { setDateFrom(e.target.value); setPage(1) }} max={dateTo || undefined}
                  className="h-9 rounded-lg border border-input bg-card px-3 text-[13px] text-foreground cursor-pointer focus:outline-none focus:ring-2 focus:ring-gold/20 focus:border-gold shadow-sm transition-all hover:border-muted-foreground/30" />
                <span className="text-[12px] text-muted-foreground/50">&rarr;</span>
                <input type="date" value={dateTo} onChange={e => { setDateTo(e.target.value); setPage(1) }} min={dateFrom || undefined}
                  className="h-9 rounded-lg border border-input bg-card px-3 text-[13px] text-foreground cursor-pointer focus:outline-none focus:ring-2 focus:ring-gold/20 focus:border-gold shadow-sm transition-all hover:border-muted-foreground/30" />
              </div>
              <Button variant="outline" size="sm" className="h-9 text-[13px] gap-2 shadow-sm" onClick={applyFilters}>
                <RefreshCw className="h-3.5 w-3.5" /> Refresh
              </Button>
              <Button variant="outline" size="sm" className="h-9 text-[13px] shadow-sm"
                onClick={() => {
                  setTechFilter(''); setStatusFilters([]); setActiveCategories([]); setActiveSubCategories([]);
                  setDateFrom(isoDaysAgo(30)); setDateTo(isoDaysAgo(0)); setSearch(''); setPage(1)
                }}>
                Clear
              </Button>
            </div>
          </>
        )}
      </Card>

      {/* Table */}
      <Card className="flex-1 min-h-0 flex flex-col overflow-hidden" style={{ boxShadow: '0 1px 3px rgba(0,0,0,0.04), 0 4px 12px rgba(0,0,0,0.03)' }}>
        <div className="flex-1 min-h-0 overflow-auto">
          {view === 'tickets' && (
          <table className="w-full min-w-[1200px]">
            <thead className="sticky top-0 z-10 [&_th]:bg-card">
              <tr style={{ borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0'}` }}>
                {['#', 'Ticket ID', 'Subject', 'Requester', 'Priority', 'Status', 'Assignee', 'Category', 'Created', 'Due By', 'Closed', 'Res. (Days)', 'Overdue', 'Age'].map(h => (
                  <th key={h} className="text-left py-2.5 px-3 text-[10px] font-semibold uppercase text-muted-foreground tracking-wider first:pl-5 whitespace-nowrap">{h}</th>
                ))}
              </tr>
            </thead>
            <tbody>
              {loading ? Array.from({ length: 8 }).map((_, i) => (
                <tr key={i} style={{ borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.03)' : '#F1F5F9'}` }}>
                  <td colSpan={14} className="py-3 px-5"><div className="h-4 w-48 bg-muted rounded animate-pulse" /></td>
                </tr>
              )) : filtered.length === 0 ? (
                <tr><td colSpan={14} className="py-16 text-center text-muted-foreground text-[14px]">No data found</td></tr>
              ) : filtered.map((d, i) => (
                <tr key={d.workOrderId}
                  className={cn('transition-colors duration-100 cursor-pointer hover:bg-accent/20', d.isOverdue && 'overdue-row')}
                  style={{ borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.03)' : '#F1F5F9'}`, backgroundColor: i % 2 === 1 ? (isDark ? 'rgba(255,255,255,0.015)' : '#FAFBFC') : 'transparent' }}
                  onClick={() => navigate(`/tickets/${d.workOrderId}`)}
                >
                  <td className="py-2.5 px-3 pl-5 text-[11px] text-muted-foreground/40 tabular-nums">{(page - 1) * pageSize + i + 1}</td>
                  <td className="py-2.5 px-3 text-[12px] font-semibold text-info tabular-nums">#{d.workOrderId}</td>
                  <td className="py-2.5 px-3 text-[12px] font-medium text-foreground max-w-[220px] truncate">{d.title}</td>
                  <td className="py-2.5 px-3 text-[11px] text-muted-foreground max-w-[150px] truncate">{d.requesterName || '-'}</td>
                  <td className="py-2.5 px-3 text-[11px] text-muted-foreground">{d.priority || '-'}</td>
                  <td className="py-2.5 px-3"><Badge variant={d.ticketStatus === 'In Progress' ? 'info' : d.ticketStatus === 'Completed' ? 'success' : d.ticketStatus === 'Resolved' ? 'success' : d.ticketStatus === 'On Hold' || d.ticketStatus === 'Onhold' ? 'warning' : 'muted'}>{d.ticketStatus}</Badge></td>
                  <td className="py-2.5 px-3 text-[11px] text-foreground max-w-[160px] truncate">{d.technicianName || <span className="text-muted-foreground/50">Unassigned</span>}</td>
                  <td className="py-2.5 px-3 text-[11px] text-muted-foreground max-w-[140px] truncate">{d.category || '-'}</td>
                  <td className="py-2.5 px-3 text-[11px] text-muted-foreground tabular-nums whitespace-nowrap">{formatDate(d.createdDate)}</td>
                  <td className="py-2.5 px-3 text-[11px] tabular-nums whitespace-nowrap" style={{ color: d.isOverdue ? '#EF4444' : undefined, fontWeight: d.isOverdue ? 600 : undefined }}>{formatDate(d.dueDate) || '-'}</td>
                  <td className="py-2.5 px-3 text-[11px] text-muted-foreground tabular-nums whitespace-nowrap">{formatDate(d.dateClosed) || '-'}</td>
                  <td className="py-2.5 px-3 text-center">
                    {d.resolutionTimeDays != null ? (
                      <span className="text-[11px] tabular-nums font-semibold" style={{ color: d.resolutionTimeDays > 14 ? '#EF4444' : d.resolutionTimeDays > 7 ? '#F59E0B' : '#22C55E' }}>{d.resolutionTimeDays.toFixed(1)}</span>
                    ) : <span className="text-[11px] text-muted-foreground/40">-</span>}
                  </td>
                  <td className="py-2.5 px-3 text-center">{d.isOverdue ? <Badge variant="danger">YES</Badge> : <span className="text-[11px] text-muted-foreground/40">NO</span>}</td>
                  <td className="py-2.5 px-3 text-[11px] text-muted-foreground tabular-nums text-center">{ageBucket(d.createdDate, d.dateClosed)}</td>
                </tr>
              ))}
            </tbody>
          </table>
          )}
          {view === 'tasks' && (
          <table className="w-full min-w-[1050px]">
            <thead className="sticky top-0 z-10 [&_th]:bg-card">
              <tr style={{ borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0'}` }}>
                {['#', 'Task ID', 'Ticket', 'Task', 'Solver', 'Status', 'Reworked', 'Created', 'Completed', 'Approver'].map(h => (
                  <th key={h} className="text-left py-2.5 px-3 text-[10px] font-semibold uppercase text-muted-foreground tracking-wider first:pl-5 whitespace-nowrap">{h}</th>
                ))}
              </tr>
            </thead>
            <tbody>
              {loading ? Array.from({ length: 8 }).map((_, i) => (
                <tr key={i} style={{ borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.03)' : '#F1F5F9'}` }}>
                  <td colSpan={10} className="py-3 px-5"><div className="h-4 w-48 bg-muted rounded animate-pulse" /></td>
                </tr>
              )) : taskData.length === 0 ? (
                <tr><td colSpan={10} className="py-16 text-center text-muted-foreground text-[14px]">No tasks found</td></tr>
              ) : taskData.map((t, i) => (
                <tr key={t.taskId}
                  className="transition-colors duration-100 cursor-pointer hover:bg-accent/20"
                  style={{ borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.03)' : '#F1F5F9'}`, backgroundColor: i % 2 === 1 ? (isDark ? 'rgba(255,255,255,0.015)' : '#FAFBFC') : 'transparent' }}
                  onClick={() => navigate(`/tickets/${t.parentWorkOrderId}`)}
                >
                  <td className="py-2.5 px-3 pl-5 text-[11px] text-muted-foreground/40 tabular-nums">{(page - 1) * pageSize + i + 1}</td>
                  <td className="py-2.5 px-3 text-[12px] font-semibold text-info tabular-nums">#{t.taskId}</td>
                  <td className="py-2.5 px-3 text-[11px] tabular-nums text-muted-foreground whitespace-nowrap">{formatTicketId(t.parentWorkOrderId)}</td>
                  <td className="py-2.5 px-3 text-[12px] font-medium text-foreground max-w-[240px] truncate" title={t.title}>{t.title}</td>
                  <td className="py-2.5 px-3 text-[11px] text-foreground max-w-[160px] truncate">{t.assignedToName || '-'}</td>
                  <td className="py-2.5 px-3"><Badge variant={t.status === 'Completed' ? 'success' : t.status === 'Cancelled' ? 'danger' : t.status === 'Awaiting Approval' ? 'warning' : 'info'}>{t.status}</Badge></td>
                  <td className="py-2.5 px-3">{t.wasReworked ? <Badge variant="warning">Reworked{t.reworkCount ? ` ×${t.reworkCount}` : ''}</Badge> : <span className="text-[11px] text-muted-foreground/40">-</span>}</td>
                  <td className="py-2.5 px-3 text-[11px] text-muted-foreground tabular-nums whitespace-nowrap">{formatDate(t.createdDate)}</td>
                  <td className="py-2.5 px-3 text-[11px] text-muted-foreground tabular-nums whitespace-nowrap">{formatDate(t.completedDate ?? null) || '-'}</td>
                  <td className="py-2.5 px-3 text-[11px] text-muted-foreground max-w-[170px] truncate">{t.approverName ? `${t.approverName}${t.approvalStatus ? ` (${t.approvalStatus})` : ''}` : '-'}</td>
                </tr>
              ))}
            </tbody>
          </table>
          )}
          {view === 'approvals' && (
          <table className="w-full min-w-[1100px]">
            <thead className="sticky top-0 z-10 [&_th]:bg-card">
              <tr style={{ borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0'}` }}>
                {['#', 'Task ID', 'Ticket', 'Task', 'Solver', 'Approver', 'Decision', 'Reworked', 'Decided On', 'Remarks'].map(h => (
                  <th key={h} className="text-left py-2.5 px-3 text-[10px] font-semibold uppercase text-muted-foreground tracking-wider first:pl-5 whitespace-nowrap">{h}</th>
                ))}
              </tr>
            </thead>
            <tbody>
              {loading ? Array.from({ length: 8 }).map((_, i) => (
                <tr key={i} style={{ borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.03)' : '#F1F5F9'}` }}>
                  <td colSpan={10} className="py-3 px-5"><div className="h-4 w-48 bg-muted rounded animate-pulse" /></td>
                </tr>
              )) : taskData.length === 0 ? (
                <tr><td colSpan={10} className="py-16 text-center text-muted-foreground text-[14px]">No approvals found</td></tr>
              ) : taskData.map((t, i) => (
                <tr key={t.taskId}
                  className="transition-colors duration-100 cursor-pointer hover:bg-accent/20"
                  style={{ borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.03)' : '#F1F5F9'}`, backgroundColor: i % 2 === 1 ? (isDark ? 'rgba(255,255,255,0.015)' : '#FAFBFC') : 'transparent' }}
                  onClick={() => navigate(`/tickets/${t.parentWorkOrderId}`)}
                >
                  <td className="py-2.5 px-3 pl-5 text-[11px] text-muted-foreground/40 tabular-nums">{(page - 1) * pageSize + i + 1}</td>
                  <td className="py-2.5 px-3 text-[12px] font-semibold text-info tabular-nums">#{t.taskId}</td>
                  <td className="py-2.5 px-3 text-[11px] tabular-nums text-muted-foreground whitespace-nowrap">{formatTicketId(t.parentWorkOrderId)}</td>
                  <td className="py-2.5 px-3 text-[12px] font-medium text-foreground max-w-[220px] truncate" title={t.title}>{t.title}</td>
                  <td className="py-2.5 px-3 text-[11px] text-foreground max-w-[150px] truncate">{t.assignedToName || '-'}</td>
                  <td className="py-2.5 px-3 text-[11px] text-foreground max-w-[150px] truncate">{t.approverName || '-'}</td>
                  <td className="py-2.5 px-3"><Badge variant={t.approvalStatus === 'Approved' ? 'success' : t.approvalStatus === 'Rejected' ? 'danger' : 'muted'}>{t.approvalStatus || '-'}</Badge></td>
                  <td className="py-2.5 px-3">{t.wasReworked ? <Badge variant="warning">Reworked{t.reworkCount ? ` ×${t.reworkCount}` : ''}</Badge> : <span className="text-[11px] text-muted-foreground/40">-</span>}</td>
                  <td className="py-2.5 px-3 text-[11px] text-muted-foreground tabular-nums whitespace-nowrap">{formatDate(t.approvalDate ?? null) || '-'}</td>
                  <td className="py-2.5 px-3 text-[11px] text-muted-foreground max-w-[220px] truncate" title={t.approvalRemarks || ''}>{t.approvalRemarks || '-'}</td>
                </tr>
              ))}
            </tbody>
          </table>
          )}
        </div>
        <div className="shrink-0 flex items-center justify-between gap-2 px-5 py-3" style={{ borderTop: `1px solid ${isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0'}` }}>
          <span className="text-[12px] text-muted-foreground tabular-nums">
            {totalCount === 0 ? `0 ${view}` : `${(page - 1) * pageSize + 1}–${Math.min(page * pageSize, totalCount)} of ${totalCount.toLocaleString()} ${view}`}
          </span>
          <div className="flex items-center gap-1">
            <button onClick={() => setPage(p => Math.max(1, p - 1))} disabled={page <= 1 || loading}
              className="rounded-lg p-1.5 text-muted-foreground hover:bg-accent/10 disabled:opacity-30 disabled:cursor-not-allowed transition-colors cursor-pointer">
              <ChevronLeft className="h-4 w-4" />
            </button>
            <span className="text-[12px] text-muted-foreground px-2 tabular-nums">{page} / {totalPages}</span>
            <button onClick={() => setPage(p => Math.min(totalPages, p + 1))} disabled={page >= totalPages || loading}
              className="rounded-lg p-1.5 text-muted-foreground hover:bg-accent/10 disabled:opacity-30 disabled:cursor-not-allowed transition-colors cursor-pointer">
              <ChevronRight className="h-4 w-4" />
            </button>
          </div>
        </div>
      </Card>
    </div>
  )
}
