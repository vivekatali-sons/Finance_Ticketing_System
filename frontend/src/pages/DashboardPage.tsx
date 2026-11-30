import { useDarkMode } from '@/hooks/useDarkMode'
import { useEffect, useState } from 'react'
import { useNavigate } from 'react-router'
import {
  Ticket,
  AlertCircle,
  Clock,
  PauseCircle,
  Info,
  InboxIcon,
  TrendingUp,
  ArrowUpRight,
  ArrowUp,
  ArrowDown,
  Calculator,
  CheckCircle2,
  X,
} from 'lucide-react'
import { Card } from '@/components/ui/card'
import { Avatar } from '@/components/ui/avatar'
import { Button } from '@/components/ui/button'
import { AnimatedNumber } from '@/components/ui/AnimatedNumber'
import { AsyncSearchableSelect } from '@/components/ui/async-searchable-select'
import { api } from '@/services/api'
import { cn } from '@/lib/utils'
import { useAuth } from '@/context/AuthContext'

// Internal normalized shape used by the dashboard. SLA breach % comes
// straight from the SP — frontend renders, never recomputes.
interface DashboardNormalized {
  summary: {
    totalTickets: number; openTickets: number; overdueTickets: number
    onHoldTickets: number; unassignedTickets: number; slaBreachPercent: number
    inProgressTickets: number; closedTotal: number
  }
  statusDistribution: Array<{ statusName: string; statusId: number; count: number; color: string; link?: string }>
  priorityDistribution: Array<{ priorityName: string; priorityId: number; count: number; color: string }>
  categoryDistribution: Array<{ categoryName: string; categoryId: number; count: number }>
  consultantWorkload: Array<{ technicianId: number; technicianName: string; totalTickets: number; openTickets: number; overdueTickets: number; completedTickets: number; closedTickets: number; targetHours: number; actualHours: number; breachPercent: number; openTasks: number; overdueTasks: number; completedTasks: number; totalTasks: number }>
  monthlyTrend: Array<{ month: string; fullMonth: string; count: number }>
  slaByCategoryData: Array<{ categoryName: string; total: number; breached: number; slaPercent: number }>
}

function cleanPriority(name: string) { return name?.replace(/^\d+\.\s*/, '') || name }

// Corporate palette: one unique, semantically-meaningful hue per state.
// Lifecycle reads blue(active) -> amber(paused) -> emerald(done) -> teal(resolved);
// attention states (assigned/unassigned) use indigo/violet; cancelled is slate.
const STATUS_COLORS: Record<string, string> = {
  'In Progress': '#2563EB',   // blue   - actively being worked
  'Assigned':    '#4F46E5',   // indigo - assigned, not yet started
  'On Hold':     '#D97706',   // amber  - paused / waiting
  'Onhold':      '#D97706',
  'Completed':   '#059669',   // emerald- work finished
  'Resolved':    '#0D9488',   // teal   - resolved (distinct from completed)
  'Unassigned':  '#7C3AED',   // violet - needs attention
  'Cancelled':   '#64748B',   // slate  - inactive
}
// Severity ramp (no grey): High=red (urgent) -> Medium=amber (caution)
// -> Normal=blue (standard) -> Low=green (low urgency). Each distinct + meaningful.
const PRIORITY_COLORS: Record<string, string> = {
  '1. High': '#DC2626', 'High': '#DC2626',
  '2. Medium': '#F59E0B', 'Medium': '#F59E0B',
  '3. Normal': '#2563EB', 'Normal': '#2563EB',
  '4. Low': '#16A34A', 'Low': '#16A34A',
}

function normalizeApiData(raw: any): DashboardNormalized {
  const s = raw.summary || {}
  const totalAll = s.totalTickets || 0
  // SLA Breach % — live measure: overdue (open AND past due) / total tickets.
  // Matches lgl_usp_Dashboard_Summary's formula. Frontend renders, never
  // recomputes once the SP returns SlaBreachPercent. Falls back to deriving
  // from overdueTickets/totalTickets if the SP hasn't been migrated yet.
  const fallbackBreach = totalAll > 0
    ? Math.round(((s.overdueTickets || 0) / totalAll) * 100)
    : 0
  const slaBreach = Math.round(s.slaBreachPercent ?? fallbackBreach)

  // Build status distribution covering every status. Assigned count comes
  // direct from the SP; if the SP hasn't been migrated yet, fall back to
  // total minus the known buckets.
  const knownNonAssigned = (s.inProgressTickets || 0) + (s.closedTickets || 0)
                         + (s.onHoldTickets || 0) + (s.resolvedTickets || 0)
                         + (s.cancelledTickets || 0)
  const assignedCount = (s.assignedTickets ?? Math.max(0, totalAll - knownNonAssigned - (s.unassignedTickets || 0)))
  const statusDist = [
    { statusName: 'Assigned',    statusId: 301, count: assignedCount,                link: '/tickets?statusId=301' },
    { statusName: 'In Progress', statusId: 1,   count: s.inProgressTickets || 0,     link: '/tickets?statusId=1' },
    { statusName: 'On Hold',     statusId: 2,   count: s.onHoldTickets || 0,         link: '/tickets?statusId=2' },
    { statusName: 'Completed',   statusId: 3,   count: s.closedTickets || 0,         link: '/tickets?statusId=3' },
    { statusName: 'Resolved',    statusId: 4,   count: s.resolvedTickets || 0,       link: '/tickets?statusId=4' },
    { statusName: 'Cancelled',   statusId: 602, count: s.cancelledTickets || 0,      link: '/tickets?statusId=602' },
    // NOTE: 'Unassigned' is an ASSIGNMENT state, not a status — those tickets are
    // already counted within their real status above. Including it here would
    // double-count (donut sum != Total Tickets), so it's intentionally excluded.
  ].filter(x => x.count > 0).map(x => ({ ...x, color: STATUS_COLORS[x.statusName] || '#6B7280' }))

  const prioArr = (raw.priorityBreakdown || []).map((p: any) => ({
    priorityName: p.priorityName, priorityId: p.priorityId || 0, count: p.ticketCount || 0,
    color: PRIORITY_COLORS[p.priorityName] || '#6B7280',
  }))

  const catArr = (raw.categoryBreakdown || []).map((c: any) => ({
    categoryName: c.categoryName, categoryId: c.categoryId || 0, count: c.ticketCount || 0,
  }))

  // Consultant workload — same live breach formula as the headline KPI:
  //   breach % = overdue / total × 100
  // The SP's SlaCompliancePercent returns 100% when a consultant has no
  // closed tickets yet (the WHEN clause divides-by-zero), which made
  // `100 - compliance` = 0% even when every open ticket is overdue. Deriving
  // straight from overdueTickets / totalAssigned matches what the user sees
  // in the row's other columns and the dashboard headline.
  const workArr = (raw.technicianWorkload || []).map((t: any) => {
    const total = t.totalAssigned || 0
    const overdue = t.overdueTickets || 0
    const fallback = total > 0 ? Math.round((overdue / total) * 100) : 0
    const breach = t.slaBreachPercent ?? fallback
    return {
      technicianId: t.technicianId || 0, technicianName: t.technicianName, totalTickets: total,
      openTickets: t.openTickets || 0, overdueTickets: overdue,
      completedTickets: t.completedTickets || 0, closedTickets: t.closedTickets || 0, targetHours: t.avgTargetHours || 0,
      actualHours: t.avgActualHours || 0, breachPercent: breach,
      openTasks: t.openTasks || 0, overdueTasks: t.overdueTasks || 0,
      completedTasks: t.completedTasks || 0, totalTasks: t.totalTasks || 0,
    }
  })

  // Monthly trend — convert "yyyy-MM" → short month label so the axis is readable.
  const MONTH_NAMES = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec']
  const trendArr = (raw.monthlyTrend || []).map((m: any) => {
    const rawM = m.month || ''
    const mm = parseInt(rawM.substring(5), 10)
    const label = mm >= 1 && mm <= 12 ? MONTH_NAMES[mm - 1] : rawM
    return { month: label, fullMonth: rawM, count: m.created || m.count || 0 }
  })

  // SLA by category — slaPercent here is breach % (matches LegalDesk semantics).
  // Backwards-compat: if SP returns compliance %, invert it.
  const slaCatArr = (raw.categorySlaBreakdown || []).map((c: any) => {
    const total = c.totalTickets || 0
    const breached = c.breachedTickets || 0
    const breachPct = total > 0 ? Math.round((breached / total) * 100) : 0
    return {
      categoryName: c.categoryName, categoryId: c.categoryId || 0, total,
      breached, slaPercent: breachPct,
    }
  })

  return {
    summary: {
      totalTickets: totalAll, openTickets: s.openTickets || 0,
      overdueTickets: s.overdueTickets || 0, onHoldTickets: s.onHoldTickets || 0,
      unassignedTickets: s.unassignedTickets || 0, slaBreachPercent: slaBreach,
      inProgressTickets: s.inProgressTickets || 0, closedTotal: (s.resolvedTickets || 0) + (s.closedTickets || 0),
    },
    statusDistribution: statusDist,
    priorityDistribution: prioArr,
    categoryDistribution: catArr,
    consultantWorkload: workArr,
    monthlyTrend: trendArr,
    slaByCategoryData: slaCatArr,
  }
}

// Each KPI a distinct, meaningful hue: total=indigo(brand), SLA=rose(critical),
// overdue=orange(warning), open=blue(active), on-hold=amber(paused).
// KPI cards as a clean, NON-overlapping status partition that tallies exactly:
// In Progress + On Hold + Closed = Total. (Closed = Completed(4) + Closed(3) done tickets.)
// Overdue + SLA% are health metrics (subsets/derived, not part of the partition sum).
const kpiCards = [
  { key: 'totalTickets' as const, label: 'Total Tickets', icon: Ticket, color: '#4F46E5', tintL: '#EEF2FF', tintD: 'rgba(79,70,229,0.12)', trend: '+12%' as string | undefined, suffix: undefined as string | undefined, link: '/tickets' },
  { key: 'inProgressTickets' as const, label: 'In Progress', icon: AlertCircle, color: '#2563EB', tintL: '#EFF6FF', tintD: 'rgba(37,99,235,0.10)', trend: undefined as string | undefined, suffix: undefined as string | undefined, link: '/tickets?statusId=1' },
  { key: 'onHoldTickets' as const, label: 'On Hold', icon: PauseCircle, color: '#D97706', tintL: '#FFFBEB', tintD: 'rgba(217,119,6,0.10)', trend: undefined as string | undefined, suffix: undefined as string | undefined, link: '/tickets?statusId=2' },
  { key: 'closedTotal' as const, label: 'Closed', icon: CheckCircle2, color: '#16A34A', tintL: '#ECFDF5', tintD: 'rgba(22,163,74,0.12)', trend: undefined as string | undefined, suffix: undefined as string | undefined, link: '/tickets?statusId=4' },
  { key: 'overdueTickets' as const, label: 'Overdue', icon: Clock, color: '#EA580C', tintL: '#FFF7ED', tintD: 'rgba(234,88,12,0.12)', trend: undefined as string | undefined, suffix: undefined as string | undefined, link: '/tickets?overdue=true' },
  { key: 'slaBreachPercent' as const, label: 'SLA Breach %', icon: AlertCircle, color: '#E11D48', tintL: '#FFF1F2', tintD: 'rgba(225,29,72,0.12)', trend: undefined as string | undefined, suffix: '%' as string | undefined, link: '' },
]

export function DashboardPage() {
  const [data, setData] = useState<DashboardNormalized | null>(null)
  const [loading, setLoading] = useState(true)
  const [selectedYear, setSelectedYear] = useState(new Date().getFullYear())
  const [selectedTechnicianId, setSelectedTechnicianId] = useState('')
  const [selectedTechnicianName, setSelectedTechnicianName] = useState('')
  // Drives the chart grow/enter animation: flips false->true shortly after each
  // data load so bars/rings transition from 0 to their value (re-runs on filter change).
  const [chartsReady, setChartsReady] = useState(false)
  const [wlSort, setWlSort] = useState<{ key: string; dir: 'asc' | 'desc' }>({ key: 'totalTickets', dir: 'desc' })
  const [formulaOpen, setFormulaOpen] = useState(false)
  // Universal drill-down modal — accurate (new-system) tickets behind ANY clickable
  // dashboard element (KPI card, status, section, BU, assignee), paged + bifurcated + searchable.
  const [dd, setDd] = useState<{ open: boolean; title: string; statuses?: string; overdue?: boolean; sectionId?: number; businessUnitId?: number; technicianId?: number; search: string; page: number }>({ open: false, title: '', search: '', page: 1 })
  const [ddData, setDdData] = useState<{ bySection: { sectionCode: string; count: number }[]; total: number; tickets: any[]; page: number; pageSize: number } | null>(null)
  const [ddLoading, setDdLoading] = useState(false)
  // Open tickets by Business Unit (new-system tickets only) — full-width chart.
  const [buData, setBuData] = useState<{ businessUnitName: string; businessUnitCode?: string; count: number }[]>([])
  // Dynamic status breakdown (every status present) — drives the donut.
  const [statusBreakdown, setStatusBreakdown] = useState<{ statusName: string; statusId: number; count: number; color: string; link: string }[]>([])
  // Section -> Category grouped breakdown (categories nested under each section).
  const [sectionCats, setSectionCats] = useState<{ sectionCode: string; sectionId: number; categoryName: string; count: number }[]>([])
  const navigate = useNavigate()
  const { user } = useAuth()

  const isAdminOrManager = user?.role === 'Admin' || user?.role === 'Manager'

  // Build a /tickets link that always carries the dashboard's current scope
  // (selected year + selected technician). Without this, any dashboard
  // drill-down would land on the unscoped All Tickets list and the numbers
  // would diverge from what the user just saw on the dashboard.
  //
  // To-date is left open-ended for the current year (effectively "up to now"),
  // so searches on /tickets aren't capped at a hardcoded Dec 31. Only past
  // years get an explicit upper bound.
  const buildTicketsLink = (base: string) => {
    const [path, qs = ''] = base.split('?')
    const params = new URLSearchParams(qs)
    if (!params.has('createdDateFrom')) params.set('createdDateFrom', `${selectedYear}-01-01`)
    const currentYear = new Date().getFullYear()
    if (!params.has('createdDateTo') && selectedYear < currentYear) {
      params.set('createdDateTo', `${selectedYear}-12-31`)
    }
    if (selectedTechnicianId && !params.has('technicianId')) params.set('technicianId', selectedTechnicianId)
    return `${path}?${params.toString()}`
  }

  // Assignee options are fetched on demand (server-side search, ~10 at a time)
  // by the AsyncSearchableSelect below — never the full list up front.
  const fetchAssignees = (search: string) =>
    api.get<any>(`/lookup/technicians?take=10${search ? `&search=${encodeURIComponent(search)}` : ''}`)
      .then(res => {
        const list = res.data || res
        return Array.isArray(list)
          ? list.map((t: any) => ({ value: t.technicianId || t.id, label: t.technicianName || t.name }))
          : []
      })
      .catch(() => [])

  useEffect(() => {
    setLoading(true)
    let url = `/dashboard/summary?year=${selectedYear}`
    if (selectedTechnicianId) url += `&technicianId=${selectedTechnicianId}`
    api.get<any>(url)
      .then(res => { if (res.data) setData(normalizeApiData(res.data)) })
      .catch(() => {})
      .finally(() => setLoading(false))
  }, [selectedYear, selectedTechnicianId])

  // BU-wise open tickets (current snapshot, new-system only) — fetched once.
  useEffect(() => {
    api.get<{ data?: { businessUnitName: string; businessUnitCode?: string; count: number }[] }>('/dashboard/tickets-by-bu')
      .then(res => { if (Array.isArray(res.data)) setBuData(res.data) })
      .catch(() => { /* best-effort */ })
  }, [])

  // Dynamic status breakdown (every status present), year-scoped — drives the donut.
  useEffect(() => {
    const norm = (n: string) => (/^on\s*hold$/i.test(n) ? 'On Hold' : n)
    api.get<{ data?: { statusName: string; statusId: number; count: number }[] }>(`/dashboard/tickets-by-status?year=${selectedYear}`)
      .then(res => {
        if (Array.isArray(res.data)) setStatusBreakdown(res.data.map(s => {
          const name = norm(s.statusName)
          return { statusName: name, statusId: s.statusId, count: s.count, color: STATUS_COLORS[name] || '#6B7280', link: `/tickets?statusId=${s.statusId}` }
        }))
      })
      .catch(() => { /* best-effort */ })
    api.get<{ data?: { sectionCode: string; sectionId: number; categoryName: string; count: number }[] }>(`/dashboard/section-category?year=${selectedYear}`)
      .then(res => { if (Array.isArray(res.data)) setSectionCats(res.data) })
      .catch(() => { /* best-effort */ })
  }, [selectedYear])

  // Fetch the drill-down page whenever the modal opens or its params/page/search change.
  // Debounced (250ms) so typing in the search box is server-side without hammering.
  useEffect(() => {
    if (!dd.open) return
    const t = setTimeout(() => {
      setDdLoading(true)
      const p = new URLSearchParams({ year: String(selectedYear), page: String(dd.page), pageSize: '10' })
      if (dd.statuses) p.set('statuses', dd.statuses)
      if (dd.overdue) p.set('overdue', 'true')
      if (dd.sectionId != null) p.set('sectionId', String(dd.sectionId))
      if (dd.businessUnitId != null) p.set('businessUnitId', String(dd.businessUnitId))
      if (dd.technicianId != null) p.set('technicianId', String(dd.technicianId))
      if (dd.search.trim()) p.set('search', dd.search.trim())
      api.get<{ data?: { bySection: { sectionCode: string; count: number }[]; total: number; tickets: unknown[]; page: number; pageSize: number } }>(`/dashboard/drilldown?${p.toString()}`)
        .then(res => { if (res.data) setDdData(res.data as any) })
        .catch(() => setDdData(null))
        .finally(() => setDdLoading(false))
    }, 250)
    return () => clearTimeout(t)
  }, [dd.open, dd.statuses, dd.overdue, dd.sectionId, dd.businessUnitId, dd.technicianId, dd.search, dd.page, selectedYear])

  // Lock the page (background) scroll while the drill-down modal is open.
  useEffect(() => {
    if (!dd.open) return
    const prev = document.body.style.overflow
    document.body.style.overflow = 'hidden'
    return () => { document.body.style.overflow = prev }
  }, [dd.open])

  // Open the drill-down for ANY dashboard element. Resets search + page.
  const openDrilldown = (title: string, filters: { statuses?: string; overdue?: boolean; sectionId?: number; businessUnitId?: number; technicianId?: number }) => {
    setDdData(null)
    setDd({ open: true, title, search: '', page: 1, ...filters })
  }
  const openCardDrilldown = (key: string, label: string) => {
    const map: Record<string, { statuses?: string; overdue?: boolean }> = {
      totalTickets: {},
      inProgressTickets: { statuses: '1' },
      onHoldTickets: { statuses: '2' },
      closedTotal: { statuses: '3,4' },
      overdueTickets: { overdue: true },
    }
    if (map[key]) openDrilldown(label, map[key])
  }

  // Replay the chart enter/grow animation whenever the data set changes.
  useEffect(() => {
    if (!data) return
    setChartsReady(false)
    const t = setTimeout(() => setChartsReady(true), 80)
    return () => clearTimeout(t)
  }, [data])

  const isDark = useDarkMode()

  if (loading) {
    return (
      <div className="space-y-6">
        <div className="grid grid-cols-1 lg:grid-cols-3 gap-4">
          {Array.from({ length: 3 }).map((_, i) => (
            <div key={i} className="animate-pulse rounded-xl border bg-card px-5 py-5">
              <div className="h-3 w-20 bg-muted rounded mb-4" />
              <div className="h-8 w-20 bg-muted rounded mb-2" />
              <div className="h-3 w-28 bg-muted rounded" />
            </div>
          ))}
        </div>
      </div>
    )
  }

  if (!data) return null

  const s = data.summary
  // Sortable assignee workload. Sorted client-side: it's a small set already
  // loaded with the dashboard, so re-running the full summary SP per click would
  // be wasteful. (The tickets list is server-side because it's 120K + paginated.)
  const sortedWorkload = [...(data.consultantWorkload || [])].sort((a, b) => {
    const k = wlSort.key as keyof typeof a
    const av = a[k] as number | string, bv = b[k] as number | string
    const cmp = typeof av === 'number' && typeof bv === 'number'
      ? av - bv
      : String(av ?? '').localeCompare(String(bv ?? ''))
    return wlSort.dir === 'asc' ? cmp : -cmp
  })

  return (
    <div className="space-y-6">
      {/* Header */}
      <div className="flex items-start justify-between gap-4 flex-wrap">
        <div className="min-w-0 flex-1">
          <h1 className="text-[18px] sm:text-[22px] font-semibold text-foreground tracking-tight">Dashboard</h1>
          <p className="text-[13px] text-muted-foreground mt-1">
            Welcome back, {user?.fullName?.split(' ')[0] || 'User'}. Here's the finance ticketing overview.
          </p>
        </div>
        <div className="flex items-center gap-3 shrink-0">
          {isAdminOrManager && (
            <AsyncSearchableSelect
              className="w-[200px]"
              value={selectedTechnicianId}
              selectedLabel={selectedTechnicianName}
              allLabel="All Assignees"
              fetchOptions={fetchAssignees}
              onChange={(v, label) => { setSelectedTechnicianId(v); setSelectedTechnicianName(v ? label : '') }}
            />
          )}
          <select
            value={selectedYear}
            onChange={e => setSelectedYear(Number(e.target.value))}
            className="rounded-lg border border-border bg-card px-3 py-1.5 text-[13px] font-medium text-foreground cursor-pointer focus:outline-none focus:ring-1 focus:ring-info"
          >
            {Array.from({ length: 5 }, (_, i) => new Date().getFullYear() - i).map(y => (
              <option key={y} value={y}>{y}</option>
            ))}
          </select>
        </div>
      </div>

      {/* KPI Cards — 6 cards, clean status partition (Total · In Progress · On Hold ·
          Closed · Overdue · SLA Breach %). In Progress + On Hold + Closed = Total.
          Responsive: 2-up mobile, 3-up laptop, all 6 in one row on wide screens. */}
      <div className="grid grid-cols-2 lg:grid-cols-3 xl:grid-cols-6 gap-3">
        {kpiCards.map(c => ({ ...c, value: s[c.key] })).map((card, idx) => (
          <div
            key={card.label}
            className="group relative rounded-xl border border-border bg-card cursor-pointer overflow-hidden transition-all duration-200 hover:-translate-y-0.5 animate-fade-in-up"
            style={{
              boxShadow: '0 1px 2px rgba(0,0,0,0.04), 0 2px 8px rgba(0,0,0,0.04)',
              animationDelay: `${idx * 60}ms`,
            }}
            onMouseEnter={e => { e.currentTarget.style.boxShadow = `0 6px 18px ${card.color}22` }}
            onMouseLeave={e => { e.currentTarget.style.boxShadow = '0 1px 2px rgba(0,0,0,0.04), 0 2px 8px rgba(0,0,0,0.04)' }}
            onClick={() => {
              if (card.key === 'slaBreachPercent') { setFormulaOpen(true); return }
              openCardDrilldown(card.key, card.label)
            }}
          >
            {/* colored top accent */}
            <div className="absolute inset-x-0 top-0 h-1" style={{ background: `linear-gradient(90deg, ${card.color}, ${card.color}99)` }} />
            <div className="px-4 pt-4 pb-3.5">
              <div className="flex items-start justify-between gap-2">
                <div className="flex items-center gap-2.5 min-w-0">
                  <div className="rounded-lg p-2 shrink-0 transition-transform duration-200 group-hover:scale-110"
                    style={{ backgroundColor: isDark ? `${card.color}24` : `${card.color}14` }}>
                    <card.icon className="h-4 w-4" style={{ color: card.color }} />
                  </div>
                  <span className="text-[10px] font-semibold text-muted-foreground uppercase tracking-wider leading-tight">{card.label}</span>
                </div>
                <Info className="h-3.5 w-3.5 text-muted-foreground/30 shrink-0" />
              </div>
              <p className="mt-3 text-[24px] sm:text-[26px] font-bold tabular-nums tracking-tight leading-none" style={{ color: isDark ? '#FFFFFF' : 'var(--color-foreground)' }}>
                {card.suffix && s.totalTickets === 0
                  ? '-'
                  : <AnimatedNumber value={card.value as number} suffix={card.suffix} />}
              </p>
            </div>
          </div>
        ))}
      </div>

      {/* Open Tickets by Business Unit — full-width, top of the breakdown sequence (BU -> Section -> Category) */}
      <Card style={{ boxShadow: '0 1px 2px rgba(0,0,0,0.04), 0 3px 10px rgba(0,0,0,0.05)' }}>
        <div className="px-5 pt-5 pb-2 flex items-center justify-between">
          <span className="text-[15px] font-semibold text-foreground">Open Tickets by Business Unit</span>
          <span className="text-[11px] text-muted-foreground">{buData.reduce((a, b) => a + b.count, 0)} open · {buData.length} BUs</span>
        </div>
        <div className="px-5 pb-5 pt-2">
          {buData.length ? (
            <div className="grid grid-cols-1 md:grid-cols-2 gap-x-8 gap-y-3">
              {buData.map(item => {
                const maxBu = Math.max(...buData.map(i => i.count), 1)
                return (
                  <div key={item.businessUnitName} className={item.count === 0 ? 'opacity-45' : ''}>
                    <div className="flex items-center justify-between gap-2 mb-1.5">
                      <span className="flex items-center gap-2 min-w-0">
                        {item.businessUnitCode && (
                          <span className="shrink-0 rounded px-1.5 py-0.5 text-[10px] font-semibold tracking-wide"
                            style={{ backgroundColor: isDark ? 'rgba(96,165,250,0.16)' : '#EEF2FF', color: isDark ? '#93C5FD' : '#3730A3' }}>{item.businessUnitCode}</span>
                        )}
                        <span className="text-[12px] font-medium text-foreground truncate" title={item.businessUnitName}>{item.businessUnitName}</span>
                      </span>
                      <span className="text-[12px] tabular-nums font-bold text-foreground shrink-0"><AnimatedNumber value={item.count} /></span>
                    </div>
                    <div className="h-2 w-full rounded-full overflow-hidden" style={{ backgroundColor: isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0' }}>
                      <div className="h-full rounded-full transition-all duration-700 ease-out"
                        style={{ width: chartsReady ? `${(item.count / maxBu) * 100}%` : '0%', background: `linear-gradient(90deg, ${isDark ? '#3B82F6' : '#0F2B5B'} 0%, ${isDark ? '#60A5FA' : '#1E4D8C'} 100%)` }} />
                    </div>
                  </div>
                )
              })}
            </div>
          ) : (
            <div className="flex flex-col items-center justify-center py-8 text-muted-foreground">
              <InboxIcon className="h-8 w-8 mb-2 opacity-30" />
              <span className="text-[13px]">No business-unit tickets yet</span>
            </div>
          )}
        </div>
      </Card>

      {/* Status stacked over Ticket Trend (left) | By Section & Category (right) */}
      <div className="grid grid-cols-1 lg:grid-cols-2 gap-4 items-start">
        {/* Left column: Status + Ticket Trend stacked */}
        <div className="flex flex-col gap-4">
        {/* Status */}
        <Card style={{ boxShadow: '0 1px 2px rgba(0,0,0,0.04), 0 3px 10px rgba(0,0,0,0.05)' }}>
          <div className="px-5 pt-5 pb-2 flex items-center justify-between">
            <span className="text-[15px] font-semibold text-foreground">Status Breakdown</span>
            <button onClick={() => navigate(buildTicketsLink('/tickets'))} className="text-[12px] text-muted-foreground hover:text-info transition-colors flex items-center gap-1">
              View all <ArrowUpRight className="h-3 w-3" />
            </button>
          </div>
          <div className="px-4 sm:px-5 pb-5 pt-2 flex flex-col sm:flex-row items-center gap-4 sm:gap-6">
            {statusBreakdown.length ? (<>
            {/* Donut */}
            {(() => {
              const items = statusBreakdown
              const total = items.reduce((sum, i) => sum + i.count, 0) || 1
              let cumulative = 0
              const size = 140
              const stroke = 20
              const radius = (size - stroke) / 2
              const circumference = 2 * Math.PI * radius
              return (
                <div className="relative shrink-0" style={{ width: size, height: size }}>
                  <svg width={size} height={size} viewBox={`0 0 ${size} ${size}`} style={{ transform: 'rotate(-90deg)' }}>
                    {items.map(item => {
                      const pct = item.count / total
                      const offset = cumulative * circumference
                      cumulative += pct
                      return (
                        <circle key={item.statusName} cx={size/2} cy={size/2} r={radius} fill="none"
                          stroke={item.color} strokeWidth={stroke}
                          strokeDasharray={`${pct * circumference} ${circumference}`}
                          strokeDashoffset={-offset}
                          className="cursor-pointer transition-opacity duration-150 hover:opacity-75"
                          onClick={() => openDrilldown(item.statusName, { statuses: String(item.statusId) })} />
                      )
                    })}
                  </svg>
                  <div className="absolute inset-0 flex flex-col items-center justify-center">
                    <span className="text-[18px] font-bold tabular-nums" style={{ color: isDark ? '#FFFFFF' : 'var(--color-foreground)' }}><AnimatedNumber value={total} /></span>
                    <span className="text-[9px] text-muted-foreground uppercase tracking-wider">Tickets</span>
                  </div>
                </div>
              )
            })()}
            {/* Legend */}
            <div className="flex-1 space-y-1.5">
              {statusBreakdown.map(item => {
                const total = statusBreakdown.reduce((s, i) => s + i.count, 0) || 1
                const pct = Math.round((item.count / total) * 100)
                return (
                  <div key={item.statusName} className="flex items-center gap-2.5 rounded-md px-2.5 py-1.5 cursor-pointer transition-colors hover:bg-accent/20" onClick={() => openDrilldown(item.statusName, { statuses: String(item.statusId) })}>
                    <div className="h-2.5 w-2.5 rounded-full shrink-0" style={{ backgroundColor: item.color }} />
                    <span className="text-[12px] font-medium text-foreground flex-1">{item.statusName}</span>
                    <span className="text-[12px] font-bold tabular-nums" style={{ color: isDark ? '#FFFFFF' : 'var(--color-foreground)' }}><AnimatedNumber value={item.count} /></span>
                    <span className="text-[10px] text-muted-foreground w-7 text-right tabular-nums"><AnimatedNumber value={pct} suffix="%" /></span>
                  </div>
                )
              })}
            </div>
            </>) : (
              <div className="flex-1 flex flex-col items-center justify-center py-8 text-muted-foreground">
                <InboxIcon className="h-8 w-8 mb-2 opacity-30" />
                <span className="text-[13px]">No tickets yet</span>
              </div>
            )}
          </div>
        </Card>

        {/* Priority Overview — hidden per request (all tickets Normal for now) */}
        {false && (<Card className="flex flex-col" style={{ boxShadow: '0 1px 2px rgba(0,0,0,0.04), 0 3px 10px rgba(0,0,0,0.05)' }}>
          <div className="px-5 pt-5 pb-2 flex items-center justify-between">
            <span className="text-[15px] font-semibold text-foreground">Priority Overview</span>
            <button onClick={() => navigate(buildTicketsLink('/tickets'))} className="text-[12px] text-muted-foreground hover:text-info transition-colors flex items-center gap-1">
              View all <ArrowUpRight className="h-3 w-3" />
            </button>
          </div>
          <div className="px-5 pb-5 pt-2">
            {data?.priorityDistribution?.length ? (() => {
              const items = data?.priorityDistribution ?? []
              const total = items.reduce((sum, i) => sum + i.count, 0) || 1
              return (
                <div>
                  <div className="flex rounded-xl overflow-hidden h-9 mb-5 cursor-pointer" style={{ boxShadow: '0 2px 8px rgba(0,0,0,0.08)' }}>
                    {items.map((item, idx) => (
                      <div
                        key={cleanPriority(item.priorityName)}
                        className="transition-all duration-200 hover:brightness-110 relative group/seg"
                        style={{
                          width: `${(item.count / total) * 100}%`,
                          background: `linear-gradient(180deg, ${item.color} 0%, ${item.color}cc 100%)`,
                          marginLeft: idx > 0 ? 1 : 0,
                        }}
                        onClick={() => navigate(buildTicketsLink(`/tickets?priorityId=${item.priorityId}&pendingOnly=true`))}
                      >
                        {/* Always show the count inside the segment when it's wide enough
                            to fit; narrow segments are covered by the legend below. */}
                        {(item.count / total) * 100 >= 6 && (
                          <div className="absolute inset-0 flex items-center justify-center">
                            <span className="text-[11px] font-bold text-white drop-shadow-md whitespace-nowrap"><AnimatedNumber value={item.count} /></span>
                          </div>
                        )}
                      </div>
                    ))}
                  </div>
                  <div className="grid grid-cols-2 gap-x-4 gap-y-3">
                    {items.map(item => {
                      const pct = Math.round((item.count / total) * 100)
                      return (
                        <div key={cleanPriority(item.priorityName)} className="flex items-center gap-2.5 cursor-pointer hover:bg-accent/20 rounded-md px-2 py-1.5 transition-colors" onClick={() => navigate(buildTicketsLink(`/tickets?priorityId=${item.priorityId}&pendingOnly=true`))}>
                          <div className="h-3 w-3 rounded shrink-0" style={{ backgroundColor: item.color }} />
                          <span className="text-[12px] text-foreground font-medium flex-1">{cleanPriority(item.priorityName)}</span>
                          <span className="text-[13px] font-bold tabular-nums" style={{ color: isDark ? '#FFFFFF' : 'var(--color-foreground)' }}><AnimatedNumber value={item.count} /></span>
                          <span className="text-[10px] text-muted-foreground tabular-nums"><AnimatedNumber value={pct} suffix="%" /></span>
                        </div>
                      )
                    })}
                  </div>
                </div>
              )
            })() : (
              <div className="flex flex-col items-center justify-center py-8 text-muted-foreground">
                <InboxIcon className="h-8 w-8 mb-2 opacity-30" />
                <span className="text-[13px]">No tickets yet</span>
              </div>
            )}
          </div>
        </Card>)}

        {/* Ticket Trend — stacked under Status to fill the column */}
        <Card style={{ boxShadow: '0 1px 2px rgba(0,0,0,0.04), 0 3px 10px rgba(0,0,0,0.05)' }}>
          <div className="px-5 pt-5 pb-2">
            <span className="text-[15px] font-semibold text-foreground">Ticket Trend - {selectedYear}</span>
          </div>
          <div className="px-5 pb-5 pt-2">
            {data.monthlyTrend?.length ? (() => {
              const trend = data.monthlyTrend
              const maxVal = Math.max(...trend.map(t => t.count), 1)
              const chartH = 140
              return (
                <div>
                  <div className="flex items-end gap-1.5" style={{ height: chartH }}>
                    {trend.map((t) => {
                      const h = (t.count / maxVal) * chartH
                      return (
                        <div key={t.month} className="flex-1 flex flex-col items-center gap-1 group/bar cursor-pointer" onClick={() => {
                          const [y, m] = (t.fullMonth || '').split('-')
                          const from = `${y}-${m}-01`
                          const last = new Date(Number(y), Number(m), 0).getDate()
                          const to = `${y}-${m}-${String(last).padStart(2, '0')}`
                          navigate(buildTicketsLink(`/tickets?createdDateFrom=${from}&createdDateTo=${to}`))
                        }}>
                          <span className="text-[11px] font-bold tabular-nums text-foreground/80"><AnimatedNumber value={t.count} /></span>
                          <div className="w-full rounded-t-md transition-all duration-700 ease-out group-hover/bar:opacity-80"
                            style={{
                              height: chartsReady ? h : 0,
                              background: `linear-gradient(180deg, ${isDark ? '#60A5FA' : '#3B82F6'} 0%, ${isDark ? '#3B82F6' : '#1D4ED8'} 100%)`,
                              boxShadow: '0 -2px 6px rgba(59,130,246,0.15)',
                            }}
                          />
                        </div>
                      )
                    })}
                  </div>
                  <div className="flex gap-1.5 mt-2 border-t pt-2" style={{ borderColor: isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0' }}>
                    {trend.map(t => (
                      <div key={t.month} className="flex-1 text-center">
                        <span className="text-[10px] text-muted-foreground">{t.month}</span>
                      </div>
                    ))}
                  </div>
                </div>
              )
            })() : (
              <div className="flex flex-col items-center justify-center py-8 text-muted-foreground">
                <TrendingUp className="h-8 w-8 mb-2 opacity-30" />
                <span className="text-[13px]">No trend data available</span>
              </div>
            )}
          </div>
        </Card>
        </div>{/* end left column */}

        {/* By Section -> Category (categories nested under each section) */}
        <Card style={{ boxShadow: '0 1px 2px rgba(0,0,0,0.04), 0 3px 10px rgba(0,0,0,0.05)' }}>
          <div className="px-5 pt-5 pb-2 flex items-center justify-between">
            <span className="text-[15px] font-semibold text-foreground">By Section &amp; Category</span>
            <span className="text-[11px] text-muted-foreground">{sectionCats.reduce((a, b) => a + b.count, 0)} tickets</span>
          </div>
          <div className="px-5 pb-5 pt-1 space-y-4">
            {sectionCats.length ? (() => {
              const maxCat = Math.max(...sectionCats.map(i => i.count), 1)
              // Preserve SP order (section, then count desc): group consecutively by section.
              const groups: { code: string; sectionId: number; items: typeof sectionCats }[] = []
              sectionCats.forEach(row => {
                let g = groups.find(x => x.code === row.sectionCode)
                if (!g) { g = { code: row.sectionCode, sectionId: row.sectionId, items: [] }; groups.push(g) }
                g.items.push(row)
              })
              return groups.map(g => {
                const subtotal = g.items.reduce((a, b) => a + b.count, 0)
                return (
                  <div key={g.code}>
                    <div className="flex items-center justify-between mb-2 cursor-pointer" onClick={() => openDrilldown(g.code, { sectionId: g.sectionId })}>
                      <span className="rounded px-1.5 py-0.5 text-[11px] font-bold tracking-wide" style={{ backgroundColor: isDark ? 'rgba(96,165,250,0.16)' : '#EEF2FF', color: isDark ? '#93C5FD' : '#3730A3' }}>{g.code}</span>
                      <span className="text-[12px] tabular-nums font-bold text-foreground"><AnimatedNumber value={subtotal} /></span>
                    </div>
                    <div className="space-y-2 pl-1">
                      {g.items.map(item => (
                        <div key={item.categoryName}>
                          <div className="flex items-center justify-between mb-1">
                            <span className="text-[12px] text-foreground truncate max-w-[75%]" title={item.categoryName}>{item.categoryName}</span>
                            <span className="text-[12px] tabular-nums font-semibold text-foreground"><AnimatedNumber value={item.count} /></span>
                          </div>
                          <div className="h-1.5 w-full rounded-full overflow-hidden" style={{ backgroundColor: isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0' }}>
                            <div className="h-full rounded-full transition-all duration-700 ease-out"
                              style={{ width: chartsReady ? `${(item.count / maxCat) * 100}%` : '0%', background: `linear-gradient(90deg, ${isDark ? '#3B82F6' : '#0F2B5B'} 0%, ${isDark ? '#60A5FA' : '#1E4D8C'} 100%)` }} />
                          </div>
                        </div>
                      ))}
                    </div>
                  </div>
                )
              })
            })() : (
              <div className="flex flex-col items-center justify-center py-8 text-muted-foreground">
                <InboxIcon className="h-8 w-8 mb-2 opacity-30" />
                <span className="text-[13px]">No categories to display</span>
              </div>
            )}
          </div>
        </Card>
      </div>

      {/* SLA Breach Rate by Section (AP / AR / BRS / FA) */}
      <Card style={{ boxShadow: '0 1px 2px rgba(0,0,0,0.04), 0 3px 10px rgba(0,0,0,0.05)' }}>
        <div className="px-5 pt-5 pb-3">
          <span className="text-[15px] font-semibold text-foreground">SLA Breach Rate by Section</span>
        </div>
        <div className="overflow-x-auto overflow-y-auto max-h-[70vh]">
          <table className="w-full min-w-[500px]">
            <thead className="sticky top-0 z-10 [&_th]:bg-card">
              <tr style={{ borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0'}` }}>
                <th className="text-left py-2.5 px-5 text-[11px] font-semibold uppercase text-muted-foreground tracking-wider">Section</th>
                <th className="text-center py-2.5 px-3 text-[11px] font-semibold uppercase text-muted-foreground tracking-wider">Total</th>
                <th className="text-center py-2.5 px-3 text-[11px] font-semibold uppercase text-muted-foreground tracking-wider">Breached</th>
                <th className="text-center py-2.5 px-5 text-[11px] font-semibold uppercase text-muted-foreground tracking-wider">Breach %</th>
              </tr>
            </thead>
            <tbody>
              {data.slaByCategoryData?.length ? data.slaByCategoryData.map((row: any, i: number) => (
                <tr key={row.categoryName} className="cursor-pointer hover:bg-accent/20 transition-colors" onClick={() => openDrilldown(row.categoryName, { sectionId: row.categoryId })}
                  style={{ borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.03)' : '#F1F5F9'}`, backgroundColor: i % 2 === 1 ? (isDark ? 'rgba(255,255,255,0.01)' : '#FAFBFD') : 'transparent' }}>
                  <td className="py-2.5 px-5 text-[13px] font-medium text-foreground">{row.categoryName}</td>
                  <td className="py-2.5 px-3 text-center"><span className="text-[13px] tabular-nums font-semibold text-info hover:underline hover:bg-info/10 rounded px-1.5 py-0.5 cursor-pointer transition-colors" onClick={e => { e.stopPropagation(); openDrilldown(row.categoryName, { sectionId: row.categoryId }) }}><AnimatedNumber value={row.total} /></span></td>
                  <td className="py-2.5 px-3 text-center">
                    <span className="text-[12px] tabular-nums font-medium hover:underline hover:bg-destructive/10 rounded px-1.5 py-0.5 cursor-pointer transition-colors" style={{ color: row.breached > 0 ? '#EF4444' : '#22C55E' }} onClick={e => { e.stopPropagation(); openDrilldown(`${row.categoryName} · Breached`, { sectionId: row.categoryId, overdue: true }) }}><AnimatedNumber value={row.breached} /></span>
                  </td>
                  <td className="py-2.5 px-5 text-center">
                    <div className="flex items-center justify-center gap-2">
                      {/* Breach rate: 0% = green (good), >= 30% = red (bad), in between = amber. */}
                      <div className="h-1.5 w-16 rounded-full overflow-hidden" style={{ backgroundColor: isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0' }}>
                        <div className="h-full rounded-full" style={{ width: `${row.slaPercent}%`, backgroundColor: row.slaPercent === 0 ? '#22C55E' : row.slaPercent < 30 ? '#F59E0B' : '#EF4444' }} />
                      </div>
                      <span className="text-[12px] tabular-nums font-semibold w-8" style={{ color: row.slaPercent === 0 ? '#22C55E' : row.slaPercent < 30 ? '#F59E0B' : '#EF4444' }}><AnimatedNumber value={row.slaPercent} suffix="%" /></span>
                    </div>
                  </td>
                </tr>
              )) : (
                <tr><td colSpan={4} className="py-8 text-center text-[13px] text-muted-foreground">No SLA data available</td></tr>
              )}
            </tbody>
          </table>
        </div>
      </Card>

      {/* Consultant Workload & Efficiency — by-consultant comparison view.
          Hidden when a single consultant is already filtered, since the whole
          dashboard above is already showing exactly that consultant's data. */}
      {!selectedTechnicianId && (
      <Card style={{ boxShadow: '0 1px 2px rgba(0,0,0,0.04), 0 3px 10px rgba(0,0,0,0.05)' }}>
        <div className="px-5 pt-5 pb-3 flex items-center justify-between">
          <div>
            <span className="text-[15px] font-semibold text-foreground">Assignee Workload & Efficiency</span>
            <span className="text-[12px] text-muted-foreground ml-2">{data.consultantWorkload?.length} active</span>
          </div>
          <button onClick={() => navigate('/users')} className="text-[12px] text-muted-foreground hover:text-info transition-colors flex items-center gap-1">
            Manage <ArrowUpRight className="h-3 w-3" />
          </button>
        </div>
        <div className="overflow-x-auto overflow-y-auto max-h-[70vh]">
          <table className="w-full min-w-[1100px]">
            <thead className="sticky top-0 z-10 [&_th]:bg-card">
              <tr style={{ borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0'}` }}>
                {([
                  { key: 'technicianName', label: 'Assignee', align: 'left' },
                  { key: 'totalTickets', label: 'Total Tickets', align: 'center' },
                  { key: 'openTickets', label: 'Open', align: 'center' },
                  { key: 'overdueTickets', label: 'Overdue', align: 'center' },
                  { key: 'completedTickets', label: 'Completed', align: 'center' },
                  { key: 'closedTickets', label: 'Closed', align: 'center' },
                  { key: 'totalTasks', label: 'Total Tasks', align: 'center' },
                  { key: 'openTasks', label: 'Open Tasks', align: 'center' },
                  { key: 'overdueTasks', label: 'Overdue Tasks', align: 'center' },
                  { key: 'completedTasks', label: 'Completed Tasks', align: 'center' },
                  { key: 'targetHours', label: 'Target (hrs)', align: 'center' },
                  { key: 'actualHours', label: 'Actual (hrs)', align: 'center' },
                  { key: 'breachPercent', label: 'Breach %', align: 'center' },
                ] as const).map(col => (
                  <th key={col.key}
                    onClick={() => setWlSort(s => ({ key: col.key, dir: s.key === col.key && s.dir === 'desc' ? 'asc' : 'desc' }))}
                    className={cn('py-2.5 px-3 first:px-5 text-[11px] font-semibold uppercase text-muted-foreground tracking-wider cursor-pointer select-none hover:text-foreground transition-colors',
                      col.align === 'left' ? 'text-left' : 'text-center')}>
                    <span className={cn('inline-flex items-center gap-1', col.align === 'center' && 'justify-center')}>
                      {col.label}
                      {wlSort.key === col.key && (wlSort.dir === 'desc' ? <ArrowDown className="h-3 w-3 text-info" /> : <ArrowUp className="h-3 w-3 text-info" />)}
                    </span>
                  </th>
                ))}
              </tr>
            </thead>
            <tbody>
              {!data.consultantWorkload?.length ? (
                <tr><td colSpan={13} className="py-8 text-center text-[13px] text-muted-foreground">No consultant data available</td></tr>
              ) : sortedWorkload.map((c, i) => {
                return (
                  <tr
                    key={`${c.technicianName}-${i}`}
                    className="transition-colors duration-150 cursor-pointer"
                    style={{
                      height: 48,
                      borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.04)' : '#F1F5F9'}`,
                      backgroundColor: i % 2 === 1 ? (isDark ? 'rgba(255,255,255,0.015)' : '#FAFBFD') : 'transparent',
                    }}
                    onMouseEnter={e => { e.currentTarget.style.backgroundColor = isDark ? 'rgba(255,255,255,0.03)' : '#F8FAFF' }}
                    onMouseLeave={e => { e.currentTarget.style.backgroundColor = i % 2 === 1 ? (isDark ? 'rgba(255,255,255,0.015)' : '#FAFBFD') : 'transparent' }}
                  >
                    <td className="py-2.5 px-5">
                      <div className="flex items-center gap-2.5">
                        <Avatar name={c.technicianName} size="sm" />
                        <span className="text-[13px] font-medium" style={{ color: isDark ? '#F1F5F9' : 'var(--color-foreground)' }}>{c.technicianName}</span>
                      </div>
                    </td>
                    <td className="text-center py-2.5 px-3">
                      <span className="text-[14px] font-semibold tabular-nums text-info hover:underline hover:bg-info/10 rounded px-1.5 py-0.5 cursor-pointer transition-colors" onClick={e => { e.stopPropagation(); openDrilldown(c.technicianName, { technicianId: c.technicianId }) }}><AnimatedNumber value={c.totalTickets} /></span>
                    </td>
                    <td className="text-center py-2.5 px-3">
                      <span className="inline-flex rounded-full px-2 py-0.5 text-[12px] font-medium tabular-nums hover:brightness-90 cursor-pointer transition-all"
                        style={{ backgroundColor: isDark ? 'rgba(59,130,246,0.12)' : '#EFF6FF', color: '#3B82F6' }}
                        onClick={e => { e.stopPropagation(); openDrilldown(`${c.technicianName} · Open`, { technicianId: c.technicianId, statuses: '1,2' }) }}
                      ><AnimatedNumber value={c.openTickets} /></span>
                    </td>
                    <td className="text-center py-2.5 px-3">
                      <span className="inline-flex rounded-full px-2 py-0.5 text-[12px] font-medium tabular-nums hover:brightness-90 cursor-pointer transition-all"
                        style={{
                          backgroundColor: c.overdueTickets > 0 ? (isDark ? 'rgba(239,68,68,0.12)' : '#FEF2F2') : (isDark ? 'rgba(34,197,94,0.12)' : '#ECFDF5'),
                          color: c.overdueTickets > 0 ? '#EF4444' : '#22C55E',
                        }}
                        onClick={e => { e.stopPropagation(); openDrilldown(`${c.technicianName} · Overdue`, { technicianId: c.technicianId, overdue: true }) }}
                      ><AnimatedNumber value={c.overdueTickets} /></span>
                    </td>
                    <td className="text-center py-2.5 px-3">
                      <span className="inline-flex rounded-full px-2 py-0.5 text-[12px] font-medium tabular-nums hover:brightness-90 cursor-pointer transition-all" style={{ backgroundColor: isDark ? 'rgba(34,197,94,0.12)' : '#ECFDF5', color: '#16A34A' }} onClick={e => { e.stopPropagation(); openDrilldown(`${c.technicianName} · Completed`, { technicianId: c.technicianId, statuses: '4' }) }}><AnimatedNumber value={c.completedTickets || 0} /></span>
                    </td>
                    <td className="text-center py-2.5 px-3">
                      <span className="text-[13px] tabular-nums font-medium text-info hover:underline hover:bg-info/10 rounded px-1.5 py-0.5 cursor-pointer transition-colors" onClick={e => { e.stopPropagation(); openDrilldown(`${c.technicianName} · Closed`, { technicianId: c.technicianId, statuses: '3' }) }}><AnimatedNumber value={c.closedTickets || 0} /></span>
                    </td>
                    <td className="text-center py-2.5 px-3">
                      <span className="inline-flex rounded-full px-2 py-0.5 text-[12px] font-medium tabular-nums" style={{ backgroundColor: isDark ? 'rgba(100,116,139,0.12)' : '#F1F5F9', color: '#64748B' }}><AnimatedNumber value={c.totalTasks || 0} /></span>
                    </td>
                    <td className="text-center py-2.5 px-3">
                      <span className="inline-flex rounded-full px-2 py-0.5 text-[12px] font-medium tabular-nums" style={{ backgroundColor: isDark ? 'rgba(139,92,246,0.12)' : '#F5F3FF', color: '#8B5CF6' }}><AnimatedNumber value={c.openTasks || 0} /></span>
                    </td>
                    <td className="text-center py-2.5 px-3">
                      <span className="inline-flex rounded-full px-2 py-0.5 text-[12px] font-medium tabular-nums" style={{ backgroundColor: c.overdueTasks > 0 ? (isDark ? 'rgba(239,68,68,0.12)' : '#FEF2F2') : (isDark ? 'rgba(34,197,94,0.12)' : '#ECFDF5'), color: c.overdueTasks > 0 ? '#EF4444' : '#22C55E' }}><AnimatedNumber value={c.overdueTasks || 0} /></span>
                    </td>
                    <td className="text-center py-2.5 px-3">
                      <span className="inline-flex rounded-full px-2 py-0.5 text-[12px] font-medium tabular-nums" style={{ backgroundColor: isDark ? 'rgba(34,197,94,0.12)' : '#ECFDF5', color: '#16A34A' }}><AnimatedNumber value={c.completedTasks || 0} /></span>
                    </td>
                    <td className="text-center py-2.5 px-3">
                      <span className="text-[13px] tabular-nums text-muted-foreground">{c.targetHours || '-'}</span>
                    </td>
                    <td className="text-center py-2.5 px-3">
                      <span className="text-[13px] tabular-nums font-medium" style={{ color: c.actualHours > (c.targetHours || 999) ? '#EF4444' : 'var(--color-foreground)' }}>{c.actualHours || '-'}</span>
                    </td>
                    <td className="py-2.5 px-3">
                      <div className="flex items-center justify-center gap-2">
                        {/* Breach rate: 0% = green (good), >= 30% = red (bad), in between = amber. */}
                        <div className="h-1.5 w-14 rounded-full overflow-hidden" style={{ backgroundColor: isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0' }}>
                          <div className="h-full rounded-full" style={{ width: `${c.breachPercent}%`, backgroundColor: c.breachPercent === 0 ? '#22C55E' : c.breachPercent < 30 ? '#F59E0B' : '#EF4444' }} />
                        </div>
                        <span className="text-[11px] tabular-nums font-semibold" style={{ color: c.breachPercent === 0 ? '#22C55E' : c.breachPercent < 30 ? '#F59E0B' : '#EF4444' }}><AnimatedNumber value={c.breachPercent} suffix="%" /></span>
                      </div>
                    </td>
                  </tr>
                )
              })}
            </tbody>
          </table>
        </div>
      </Card>
      )}

      {/* SLA Breach % formula explainer — opens when the headline KPI is
          clicked. Values pulled from `s` so they stay in sync with the live API. */}
      <FormulaModal
        open={formulaOpen}
        onClose={() => setFormulaOpen(false)}
        title="SLA Breach %"
        subtitle="How it's calculated"
        formula="Breach % = (Overdue ÷ Total Tickets) × 100"
        substituted={`= (${s.overdueTickets} ÷ ${s.totalTickets}) × 100`}
        result={`${s.slaBreachPercent}%`}
        notes={[
          '"Overdue" means an open ticket whose Due-By time has passed.',
          '"Open" covers Assigned, In Progress, and On Hold.',
          'Closed tickets (Resolved / Completed / Cancelled) are NOT counted as breaching here, even if they closed late.',
          'Will be moved server-side to usp_Dashboard_Summary.SlaBreachPercent in the next SP migration so every consumer sees the same number.',
        ]}
      />

      {/* KPI card drill-down modal — exact new-system tickets behind a card, paged + section bifurcation */}
      {dd.open && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/50 animate-fade-in" onClick={() => setDd(d => ({ ...d, open: false }))}>
          <div className="bg-card border border-border rounded-xl shadow-xl w-full mx-4 max-w-3xl max-h-[90vh] flex flex-col overflow-hidden" onClick={e => e.stopPropagation()}>
            {/* consistent dark header */}
            <div className="px-6 py-4 shrink-0 bg-slate-800 dark:bg-slate-900">
              <div className="flex items-center justify-between">
                <h3 className="text-[16px] font-semibold text-white truncate">{dd.title}</h3>
                <button onClick={() => setDd(d => ({ ...d, open: false }))} className="text-white/60 hover:text-white cursor-pointer shrink-0 ml-3"><X className="h-4 w-4" /></button>
              </div>
              <p className="text-[13px] text-white/70 mt-1">{ddData?.total ?? 0} tickets · {selectedYear}</p>
            </div>
            {/* search + section bifurcation (fixed, non-scrolling) */}
            <div className="px-5 py-3 border-b border-border shrink-0 space-y-3">
              <div className="relative">
                <input value={dd.search} onChange={e => setDd(d => ({ ...d, search: e.target.value, page: 1 }))} placeholder="Search by title, ID or assignee…"
                  className="w-full rounded-lg border border-border bg-card pl-3 pr-8 py-2 text-[13px] text-foreground focus:outline-none focus:ring-1 focus:ring-info" />
                {dd.search && <button onClick={() => setDd(d => ({ ...d, search: '', page: 1 }))} className="absolute right-2 top-1/2 -translate-y-1/2 text-muted-foreground hover:text-foreground"><X className="h-3.5 w-3.5" /></button>}
              </div>
              {ddData?.bySection?.length ? (
                <div className="flex flex-wrap gap-2">
                  {ddData.bySection.map(sec => (
                    <span key={sec.sectionCode} className="rounded-full px-2.5 py-1 text-[11px] font-semibold" style={{ backgroundColor: isDark ? 'rgba(96,165,250,0.14)' : '#EEF2FF', color: isDark ? '#93C5FD' : '#3730A3' }}>{sec.sectionCode} · {sec.count}</span>
                  ))}
                </div>
              ) : null}
            </div>
            <div className="overflow-y-auto flex-1 min-h-[140px]">
              {ddLoading ? (
                <div className="py-12 text-center text-[13px] text-muted-foreground">Loading…</div>
              ) : !ddData?.tickets?.length ? (
                <div className="flex flex-col items-center justify-center py-12 text-muted-foreground"><InboxIcon className="h-8 w-8 mb-2 opacity-30" /><span className="text-[13px]">No tickets</span></div>
              ) : (
                <table className="w-full text-[12px]">
                  <thead className="sticky top-0 bg-card z-10"><tr className="text-[10px] uppercase tracking-wider text-muted-foreground" style={{ borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0'}` }}>
                    <th className="text-left px-5 py-2.5">ID</th><th className="text-left py-2.5">Title</th><th className="py-2.5">Sec</th><th className="py-2.5">BU</th><th className="py-2.5">Status</th><th className="text-left py-2.5 pr-5">Assignee</th>
                  </tr></thead>
                  <tbody>
                    {(ddData.tickets as any[]).map((t, i) => (
                      <tr key={t.workOrderId} className="cursor-pointer hover:bg-accent/20 transition-colors" style={{ borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.03)' : '#F1F5F9'}`, backgroundColor: i % 2 === 1 ? (isDark ? 'rgba(255,255,255,0.01)' : '#FAFBFD') : 'transparent' }} onClick={() => navigate(`/tickets/${t.workOrderId}`)}>
                        <td className="px-5 py-2 tabular-nums font-medium text-info whitespace-nowrap">{t.workOrderId}</td>
                        <td className="py-2 max-w-[260px] truncate text-foreground" title={t.title}>{t.title}</td>
                        <td className="py-2 text-center text-muted-foreground">{t.sectionCode}</td>
                        <td className="py-2 text-center text-muted-foreground">{t.businessUnit}</td>
                        <td className="py-2 text-center"><span className="text-[11px]">{t.statusName}</span></td>
                        <td className="py-2 pr-5 truncate max-w-[160px] text-foreground" title={t.assignee}>{t.assignee}</td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              )}
            </div>
            <div className="flex items-center justify-between gap-3 px-5 py-3 border-t border-border shrink-0 text-[12px]">
              <span className="text-muted-foreground">{ddData ? `Page ${dd.page} of ${Math.max(1, Math.ceil(ddData.total / ddData.pageSize))} · ${ddData.total} total` : ''}</span>
              <div className="flex gap-2">
                <button disabled={dd.page <= 1} onClick={() => setDd(d => ({ ...d, page: d.page - 1 }))} className="px-3 py-1 rounded-md border border-border disabled:opacity-40 hover:bg-accent transition-colors">Prev</button>
                <button disabled={!ddData || dd.page >= Math.ceil(ddData.total / ddData.pageSize)} onClick={() => setDd(d => ({ ...d, page: d.page + 1 }))} className="px-3 py-1 rounded-md border border-border disabled:opacity-40 hover:bg-accent transition-colors">Next</button>
              </div>
            </div>
          </div>
        </div>
      )}
    </div>
  )
}

// Formula explainer modal. Lightweight "why this number" popup. Reusable
// for any KPI that benefits from a one-click formula view. Backend values
// are passed in pre-computed so the modal never does math itself.
function FormulaModal({ open, onClose, title, subtitle, formula, substituted, result, notes }: {
  open: boolean; onClose: () => void; title: string; subtitle?: string;
  formula: string; substituted?: string; result?: string; notes?: string[];
}) {
  if (!open) return null
  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center" style={{ background: 'rgba(0,0,0,0.5)' }} onClick={onClose}>
      <div className="bg-card rounded-xl w-full max-w-[480px] overflow-hidden shadow-2xl mx-4" onClick={e => e.stopPropagation()}>
        <div className="flex items-center justify-between px-5 py-3.5" style={{ background: '#0F2B5B' }}>
          <div className="flex items-center gap-2.5">
            <Calculator className="h-4 w-4 text-white/70" />
            <div>
              <p className="text-[15px] font-semibold text-white leading-tight">{title}</p>
              {subtitle && <p className="text-[11px] text-white/55 leading-tight mt-0.5">{subtitle}</p>}
            </div>
          </div>
          <button onClick={onClose} className="rounded-md p-1.5 text-white/60 hover:text-white hover:bg-white/10 cursor-pointer">
            <X className="h-4 w-4" />
          </button>
        </div>
        <div className="p-5 space-y-3">
          <div className="rounded-lg bg-muted/40 px-4 py-3 font-mono text-[13px]">{formula}</div>
          {substituted && <div className="rounded-lg bg-muted/40 px-4 py-3 font-mono text-[13px]">{substituted}</div>}
          {result && (
            <div className="flex items-center justify-end gap-2 pt-1">
              <span className="text-[12px] text-muted-foreground">Current:</span>
              <span className="text-[20px] font-bold text-foreground tabular-nums">{result}</span>
            </div>
          )}
          {notes && notes.length > 0 && (
            <ul className="text-[12px] text-muted-foreground space-y-1.5 pt-2 list-disc pl-5">
              {notes.map((n, i) => <li key={i}>{n}</li>)}
            </ul>
          )}
        </div>
        <div className="flex justify-end px-5 py-3 border-t border-border">
          <Button variant="outline" size="sm" onClick={onClose}>Close</Button>
        </div>
      </div>
    </div>
  )
}
