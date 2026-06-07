import { useDarkMode } from '@/hooks/useDarkMode'
import { useEffect, useState } from 'react'
import { useNavigate } from 'react-router'
import {
  Ticket,
  AlertCircle,
  Clock,
  PauseCircle,
  InboxIcon,
  TrendingUp,
  ArrowUpRight,
  Calculator,
  X,
} from 'lucide-react'
import { Card } from '@/components/ui/card'
import { Avatar } from '@/components/ui/avatar'
import { Button } from '@/components/ui/button'
import { AnimatedNumber } from '@/components/ui/AnimatedNumber'
import { api } from '@/services/api'
import { useAuth } from '@/context/AuthContext'

// Internal normalized shape used by the dashboard. SLA breach % comes
// straight from the SP — frontend renders, never recomputes.
interface DashboardNormalized {
  summary: {
    totalTickets: number; openTickets: number; overdueTickets: number
    onHoldTickets: number; unassignedTickets: number; slaBreachPercent: number
  }
  statusDistribution: Array<{ statusName: string; statusId: number; count: number; color: string; link?: string }>
  priorityDistribution: Array<{ priorityName: string; priorityId: number; count: number; color: string }>
  categoryDistribution: Array<{ categoryName: string; categoryId: number; count: number }>
  consultantWorkload: Array<{ technicianId: number; technicianName: string; totalTickets: number; openTickets: number; overdueTickets: number; closedTickets: number; targetHours: number; actualHours: number; breachPercent: number }>
  monthlyTrend: Array<{ month: string; fullMonth: string; count: number }>
  slaByCategoryData: Array<{ categoryName: string; total: number; breached: number; slaPercent: number }>
}

function cleanPriority(name: string) { return name?.replace(/^\d+\.\s*/, '') || name }

const STATUS_COLORS: Record<string, string> = {
  'In Progress': '#2563EB', 'Completed': '#16A34A', 'On Hold': '#D97706',
  'Onhold': '#D97706', 'Resolved': '#22C55E', 'Cancelled': '#6B7280', 'Assigned': '#7C3AED', 'Unassigned': '#8B5CF6',
}
const PRIORITY_COLORS: Record<string, string> = {
  '1. High': '#DC2626', 'High': '#DC2626', '2. Medium': '#D97706', 'Medium': '#D97706',
  '3. Normal': '#16A34A', 'Normal': '#16A34A', '4. Low': '#6B7280', 'Low': '#6B7280',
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
  const unassignedCount = s.unassignedTickets || 0
  const statusDist = [
    { statusName: 'Assigned',    statusId: 301, count: assignedCount,                link: '/tickets?statusId=301' },
    { statusName: 'In Progress', statusId: 1,   count: s.inProgressTickets || 0,     link: '/tickets?statusId=1' },
    { statusName: 'On Hold',     statusId: 2,   count: s.onHoldTickets || 0,         link: '/tickets?statusId=2' },
    { statusName: 'Completed',   statusId: 3,   count: s.closedTickets || 0,         link: '/tickets?statusId=3' },
    { statusName: 'Resolved',    statusId: 4,   count: s.resolvedTickets || 0,       link: '/tickets?statusId=4' },
    { statusName: 'Cancelled',   statusId: 602, count: s.cancelledTickets || 0,      link: '/tickets?statusId=602' },
    ...(unassignedCount > 0 ? [{ statusName: 'Unassigned', statusId: 0, count: unassignedCount, link: '/tickets?unassignedOnly=true' }] : []),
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
      closedTickets: t.closedTickets || 0, targetHours: t.avgTargetHours || 0,
      actualHours: t.avgActualHours || 0, breachPercent: breach,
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
    },
    statusDistribution: statusDist,
    priorityDistribution: prioArr,
    categoryDistribution: catArr,
    consultantWorkload: workArr,
    monthlyTrend: trendArr,
    slaByCategoryData: slaCatArr,
  }
}

const heroCards = [
  { key: 'totalTickets' as const, label: 'Total Tickets', icon: Ticket, color: '#3B82F6', tintL: '#EFF6FF', tintD: 'rgba(59,130,246,0.12)', trend: '+12%', link: '/tickets' },
  { key: 'slaBreachPercent' as const, label: 'SLA Breach %', icon: AlertCircle, color: '#EF4444', tintL: '#FEF2F2', tintD: 'rgba(239,68,68,0.12)', suffix: '%', link: '' },
  { key: 'overdueTickets' as const, label: 'Overdue', icon: Clock, color: '#EF4444', tintL: '#FEF2F2', tintD: 'rgba(239,68,68,0.12)', link: '/tickets?overdue=true' },
]

const secondaryCards = [
  { key: 'openTickets' as const, label: 'Open', icon: AlertCircle, color: '#3B82F6', tintL: '#EFF6FF', tintD: 'rgba(59,130,246,0.08)', link: '/tickets?pendingOnly=true' },
  { key: 'onHoldTickets' as const, label: 'On Hold', icon: PauseCircle, color: '#F59E0B', tintL: '#FFFBEB', tintD: 'rgba(245,158,11,0.08)', link: '/tickets?statusId=2' },
]

export function DashboardPage() {
  const [data, setData] = useState<DashboardNormalized | null>(null)
  const [loading, setLoading] = useState(true)
  const [selectedYear, setSelectedYear] = useState(new Date().getFullYear())
  const [selectedTechnicianId, setSelectedTechnicianId] = useState('')
  const [technicians, setTechnicians] = useState<{ technicianId: number; name: string }[]>([])
  const [formulaOpen, setFormulaOpen] = useState(false)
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

  useEffect(() => {
    if (isAdminOrManager) {
      api.get<any>('/lookup/technicians')
        .then(res => {
          const list = res.data || res
          if (Array.isArray(list)) setTechnicians(list.map((t: any) => ({ technicianId: t.technicianId || t.id, name: t.technicianName || t.name })))
        })
        .catch(() => {})
    }
  }, [isAdminOrManager])

  useEffect(() => {
    setLoading(true)
    let url = `/dashboard/summary?year=${selectedYear}`
    if (selectedTechnicianId) url += `&technicianId=${selectedTechnicianId}`
    api.get<any>(url)
      .then(res => { if (res.data) setData(normalizeApiData(res.data)) })
      .catch(() => {})
      .finally(() => setLoading(false))
  }, [selectedYear, selectedTechnicianId])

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
  const maxWorkload = Math.max(...(data.consultantWorkload?.map(c => c.totalTickets) || [1]))

  return (
    <div className="space-y-6">
      {/* Header */}
      <div className="flex items-start justify-between gap-4 flex-wrap">
        <div className="min-w-0 flex-1">
          <h1 className="text-[18px] sm:text-[22px] font-semibold text-foreground tracking-tight">Dashboard</h1>
          <p className="text-[13px] text-muted-foreground mt-1">
            Welcome back, {user?.fullName?.split(' ')[0] || 'User'}.{' '}
            {s.overdueTickets > 0
              ? `You have ${s.overdueTickets} overdue ticket${s.overdueTickets > 1 ? 's' : ''} to review.`
              : 'All tickets are within SLA.'}
          </p>
        </div>
        <div className="flex items-center gap-3 shrink-0">
          {isAdminOrManager && technicians.length > 0 && (
            <select
              value={selectedTechnicianId}
              onChange={e => setSelectedTechnicianId(e.target.value)}
              className="rounded-lg border border-border bg-card px-3 py-1.5 text-[13px] font-medium text-foreground cursor-pointer focus:outline-none focus:ring-1 focus:ring-info"
            >
              <option value="">All Assignees</option>
              {technicians.map(t => (
                <option key={t.technicianId} value={t.technicianId}>{t.name}</option>
              ))}
            </select>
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

      {/* KPI Cards — auto-fit grid so the row scales with however many cards
          are configured (5 today: 3 hero + 2 secondary; Unassigned was
          removed for Finance). Each card has a minimum width and flexes to
          fill the remaining space — no fixed sizes, no trailing gaps. */}
      <div className="grid gap-3" style={{ gridTemplateColumns: 'repeat(auto-fit, minmax(150px, 1fr))' }}>
        {[
          ...heroCards.map(c => ({ ...c, value: s[c.key] })),
          ...secondaryCards.map(c => ({ ...c, value: s[c.key], suffix: undefined, trend: undefined })),
        ].map(card => (
          <div
            key={card.label}
            className="group rounded-xl border cursor-pointer transition-all duration-200 hover:-translate-y-0.5"
            style={{
              background: isDark ? card.tintD : card.tintL,
              borderColor: isDark ? `${card.color}12` : `${card.color}18`,
              boxShadow: '0 1px 2px rgba(0,0,0,0.03), 0 2px 6px rgba(0,0,0,0.03)',
            }}
            onMouseEnter={e => { e.currentTarget.style.boxShadow = '0 4px 14px rgba(0,0,0,0.06)' }}
            onMouseLeave={e => { e.currentTarget.style.boxShadow = '0 1px 2px rgba(0,0,0,0.03), 0 2px 6px rgba(0,0,0,0.03)' }}
            onClick={() => {
              if (card.key === 'slaBreachPercent') { setFormulaOpen(true); return }
              if (card.link) navigate(buildTicketsLink(card.link))
            }}
          >
            <div className="px-3 py-3 sm:px-4 sm:py-3.5">
              <div className="flex items-center justify-between mb-2">
                <span className="text-[9px] sm:text-[10px] font-semibold text-muted-foreground uppercase tracking-wider">{card.label}</span>
                <div className="rounded-lg p-1.5" style={{ backgroundColor: isDark ? `${card.color}12` : `${card.color}10` }}>
                  <card.icon className="h-3.5 w-3.5" style={{ color: card.color }} />
                </div>
              </div>
              <p className="text-[18px] sm:text-[22px] font-bold tabular-nums tracking-tight leading-none" style={{ color: isDark ? '#FFFFFF' : 'var(--color-foreground)' }}>
                {card.suffix && s.totalTickets === 0
                  ? '-'
                  : <AnimatedNumber value={card.value as number} suffix={card.suffix} />}
              </p>
            </div>
          </div>
        ))}
      </div>

      {/* Charts Row */}
      <div className="grid grid-cols-1 lg:grid-cols-2 gap-4">
        {/* Status */}
        <Card style={{ boxShadow: '0 1px 2px rgba(0,0,0,0.04), 0 3px 10px rgba(0,0,0,0.05)' }}>
          <div className="px-5 pt-5 pb-2 flex items-center justify-between">
            <span className="text-[15px] font-semibold text-foreground">Status Breakdown</span>
            <button onClick={() => navigate(buildTicketsLink('/tickets'))} className="text-[12px] text-muted-foreground hover:text-info transition-colors flex items-center gap-1">
              View all <ArrowUpRight className="h-3 w-3" />
            </button>
          </div>
          <div className="px-4 sm:px-5 pb-5 pt-2 flex flex-col sm:flex-row items-center gap-4 sm:gap-6">
            {data.statusDistribution?.length ? (<>
            {/* Donut */}
            {(() => {
              const items = data.statusDistribution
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
                          onClick={() => item.link && navigate(buildTicketsLink(item.link))} />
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
              {data.statusDistribution.map(item => {
                const total = data.statusDistribution.reduce((s, i) => s + i.count, 0) || 1
                const pct = Math.round((item.count / total) * 100)
                return (
                  <div key={item.statusName} className="flex items-center gap-2.5 rounded-md px-2.5 py-1.5 cursor-pointer transition-colors hover:bg-accent/20" onClick={() => item.link && navigate(buildTicketsLink(item.link))}>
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

        {/* Priority */}
        <Card className="flex flex-col" style={{ boxShadow: '0 1px 2px rgba(0,0,0,0.04), 0 3px 10px rgba(0,0,0,0.05)' }}>
          <div className="px-5 pt-5 pb-2 flex items-center justify-between">
            <span className="text-[15px] font-semibold text-foreground">Priority Overview</span>
            <button onClick={() => navigate(buildTicketsLink('/tickets'))} className="text-[12px] text-muted-foreground hover:text-info transition-colors flex items-center gap-1">
              View all <ArrowUpRight className="h-3 w-3" />
            </button>
          </div>
          <div className="px-5 pb-5 pt-2">
            {data.priorityDistribution?.length ? (() => {
              const items = data.priorityDistribution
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
                        <div className="absolute inset-0 flex items-center justify-center opacity-0 group-hover/seg:opacity-100 transition-opacity">
                          <span className="text-[11px] font-bold text-white drop-shadow-md"><AnimatedNumber value={item.count} /></span>
                        </div>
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
        </Card>
      </div>

      {/* Category Breakdown + Monthly Trend */}
      <div className="grid grid-cols-1 lg:grid-cols-2 gap-4">
        {/* Category Bar Chart */}
        <Card style={{ boxShadow: '0 1px 2px rgba(0,0,0,0.04), 0 3px 10px rgba(0,0,0,0.05)' }}>
          <div className="px-5 pt-5 pb-2 flex items-center justify-between">
            <span className="text-[15px] font-semibold text-foreground">By Category</span>
            <button onClick={() => navigate(buildTicketsLink('/tickets'))} className="text-[12px] text-muted-foreground hover:text-info transition-colors flex items-center gap-1">
              View all <ArrowUpRight className="h-3 w-3" />
            </button>
          </div>
          <div className="px-5 pb-5 pt-1 space-y-3">
            {data.categoryDistribution?.length ? data.categoryDistribution.map(item => {
              const maxCat = Math.max(...data.categoryDistribution.map(i => i.count), 1)
              return (
                <div key={item.categoryName} className="cursor-pointer group/cat" onClick={() => navigate(buildTicketsLink(`/tickets?categoryId=${item.categoryId}&pendingOnly=true`))}>
                  <div className="flex items-center justify-between mb-1.5">
                    <span className="text-[12px] font-medium text-foreground truncate max-w-[200px]">{item.categoryName}</span>
                    <span className="text-[12px] tabular-nums font-bold text-foreground"><AnimatedNumber value={item.count} /></span>
                  </div>
                  <div className="h-2 w-full rounded-full overflow-hidden" style={{ backgroundColor: isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0' }}>
                    <div className="h-full rounded-full transition-all duration-500 group-hover/cat:brightness-110"
                      style={{ width: `${(item.count / maxCat) * 100}%`, background: `linear-gradient(90deg, ${isDark ? '#3B82F6' : '#0F2B5B'} 0%, ${isDark ? '#60A5FA' : '#1E4D8C'} 100%)` }} />
                  </div>
                </div>
              )
            }) : (
              <div className="flex flex-col items-center justify-center py-8 text-muted-foreground">
                <InboxIcon className="h-8 w-8 mb-2 opacity-30" />
                <span className="text-[13px]">No categories to display</span>
              </div>
            )}
          </div>
        </Card>

        {/* Monthly Trend */}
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
                          <span className="text-[10px] font-bold tabular-nums text-foreground opacity-0 group-hover/bar:opacity-100 transition-opacity"><AnimatedNumber value={t.count} /></span>
                          <div className="w-full rounded-t-md transition-all duration-300 group-hover/bar:opacity-80"
                            style={{
                              height: h,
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
      </div>

      {/* SLA Breach Rate by Category */}
      <Card style={{ boxShadow: '0 1px 2px rgba(0,0,0,0.04), 0 3px 10px rgba(0,0,0,0.05)' }}>
        <div className="px-5 pt-5 pb-3">
          <span className="text-[15px] font-semibold text-foreground">SLA Breach Rate by Category</span>
        </div>
        <div className="overflow-x-auto">
          <table className="w-full min-w-[500px]">
            <thead>
              <tr style={{ borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0'}` }}>
                <th className="text-left py-2.5 px-5 text-[11px] font-semibold uppercase text-muted-foreground tracking-wider">Category</th>
                <th className="text-center py-2.5 px-3 text-[11px] font-semibold uppercase text-muted-foreground tracking-wider">Total</th>
                <th className="text-center py-2.5 px-3 text-[11px] font-semibold uppercase text-muted-foreground tracking-wider">Breached</th>
                <th className="text-center py-2.5 px-5 text-[11px] font-semibold uppercase text-muted-foreground tracking-wider">Breach %</th>
              </tr>
            </thead>
            <tbody>
              {data.slaByCategoryData?.length ? data.slaByCategoryData.map((row: any, i: number) => (
                <tr key={row.categoryName} className="cursor-pointer hover:bg-accent/20 transition-colors" onClick={() => navigate(buildTicketsLink(`/tickets?categoryId=${row.categoryId}`))}
                  style={{ borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.03)' : '#F1F5F9'}`, backgroundColor: i % 2 === 1 ? (isDark ? 'rgba(255,255,255,0.01)' : '#FAFBFD') : 'transparent' }}>
                  <td className="py-2.5 px-5 text-[13px] font-medium text-foreground">{row.categoryName}</td>
                  <td className="py-2.5 px-3 text-center"><span className="text-[13px] tabular-nums font-semibold text-info hover:underline hover:bg-info/10 rounded px-1.5 py-0.5 cursor-pointer transition-colors" onClick={e => { e.stopPropagation(); navigate(buildTicketsLink(`/tickets?categoryId=${row.categoryId}`)) }}><AnimatedNumber value={row.total} /></span></td>
                  <td className="py-2.5 px-3 text-center">
                    <span className="text-[12px] tabular-nums font-medium hover:underline hover:bg-destructive/10 rounded px-1.5 py-0.5 cursor-pointer transition-colors" style={{ color: row.breached > 0 ? '#EF4444' : '#22C55E' }} onClick={e => { e.stopPropagation(); navigate(buildTicketsLink(`/tickets?categoryId=${row.categoryId}&slaBreached=true`)) }}><AnimatedNumber value={row.breached} /></span>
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
        <div className="overflow-x-auto">
          <table className="w-full min-w-[850px]">
            <thead>
              <tr style={{ borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0'}` }}>
                <th className="text-left py-2.5 px-5 text-[11px] font-semibold uppercase text-muted-foreground tracking-wider">Assignee</th>
                <th className="text-center py-2.5 px-3 text-[11px] font-semibold uppercase text-muted-foreground tracking-wider">Total</th>
                <th className="text-center py-2.5 px-3 text-[11px] font-semibold uppercase text-muted-foreground tracking-wider">Open</th>
                <th className="text-center py-2.5 px-3 text-[11px] font-semibold uppercase text-muted-foreground tracking-wider">Overdue</th>
                <th className="text-center py-2.5 px-3 text-[11px] font-semibold uppercase text-muted-foreground tracking-wider">Closed</th>
                <th className="text-center py-2.5 px-3 text-[11px] font-semibold uppercase text-muted-foreground tracking-wider">Target (hrs)</th>
                <th className="text-center py-2.5 px-3 text-[11px] font-semibold uppercase text-muted-foreground tracking-wider">Actual (hrs)</th>
                <th className="text-center py-2.5 px-3 text-[11px] font-semibold uppercase text-muted-foreground tracking-wider">Breach %</th>
              </tr>
            </thead>
            <tbody>
              {!data.consultantWorkload?.length ? (
                <tr><td colSpan={8} className="py-8 text-center text-[13px] text-muted-foreground">No consultant data available</td></tr>
              ) : data.consultantWorkload.map((c, i) => {
                const loadPercent = (c.totalTickets / maxWorkload) * 100
                const isOverloaded = loadPercent > 80
                return (
                  <tr
                    key={c.technicianName}
                    className="transition-colors duration-150 cursor-pointer"
                    style={{
                      height: 48,
                      borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.04)' : '#F1F5F9'}`,
                      borderLeft: `3px solid ${isOverloaded ? '#EF4444' : loadPercent > 60 ? '#F59E0B' : 'transparent'}`,
                      backgroundColor: i % 2 === 1 ? (isDark ? 'rgba(255,255,255,0.015)' : '#FAFBFD') : 'transparent',
                    }}
                    onMouseEnter={e => { e.currentTarget.style.backgroundColor = isDark ? 'rgba(255,255,255,0.03)' : '#F8FAFF' }}
                    onMouseLeave={e => { e.currentTarget.style.backgroundColor = i % 2 === 1 ? (isDark ? 'rgba(255,255,255,0.015)' : '#FAFBFD') : 'transparent' }}
                  >
                    <td className="py-2.5 px-5">
                      <div className="flex items-center gap-2.5">
                        <Avatar name={c.technicianName} size="sm" />
                        <span className="text-[13px] font-medium" style={{ color: isDark ? '#F1F5F9' : 'var(--color-foreground)' }}>{c.technicianName}</span>
                        {isOverloaded && (
                          <span className="inline-flex items-center rounded-full px-2 py-0.5 text-[9px] font-semibold"
                            style={{ backgroundColor: isDark ? 'rgba(239,68,68,0.12)' : '#FEF2F2', color: '#EF4444', border: `1px solid ${isDark ? 'rgba(239,68,68,0.2)' : '#FECACA'}` }}
                          >High</span>
                        )}
                      </div>
                    </td>
                    <td className="text-center py-2.5 px-3">
                      <span className="text-[14px] font-semibold tabular-nums text-info hover:underline hover:bg-info/10 rounded px-1.5 py-0.5 cursor-pointer transition-colors" onClick={e => { e.stopPropagation(); navigate(buildTicketsLink(`/tickets?technicianId=${c.technicianId}`)) }}><AnimatedNumber value={c.totalTickets} /></span>
                    </td>
                    <td className="text-center py-2.5 px-3">
                      <span className="inline-flex rounded-full px-2 py-0.5 text-[12px] font-medium tabular-nums hover:brightness-90 cursor-pointer transition-all"
                        style={{ backgroundColor: isDark ? 'rgba(59,130,246,0.12)' : '#EFF6FF', color: '#3B82F6' }}
                        onClick={e => { e.stopPropagation(); navigate(buildTicketsLink(`/tickets?technicianId=${c.technicianId}&pendingOnly=true`)) }}
                      ><AnimatedNumber value={c.openTickets} /></span>
                    </td>
                    <td className="text-center py-2.5 px-3">
                      <span className="inline-flex rounded-full px-2 py-0.5 text-[12px] font-medium tabular-nums hover:brightness-90 cursor-pointer transition-all"
                        style={{
                          backgroundColor: c.overdueTickets > 0 ? (isDark ? 'rgba(239,68,68,0.12)' : '#FEF2F2') : (isDark ? 'rgba(34,197,94,0.12)' : '#ECFDF5'),
                          color: c.overdueTickets > 0 ? '#EF4444' : '#22C55E',
                        }}
                        onClick={e => { e.stopPropagation(); navigate(buildTicketsLink(`/tickets?technicianId=${c.technicianId}&overdue=true`)) }}
                      ><AnimatedNumber value={c.overdueTickets} /></span>
                    </td>
                    <td className="text-center py-2.5 px-3">
                      <span className="text-[13px] tabular-nums font-medium text-info hover:underline hover:bg-info/10 rounded px-1.5 py-0.5 cursor-pointer transition-colors" onClick={e => { e.stopPropagation(); navigate(buildTicketsLink(`/tickets?technicianId=${c.technicianId}&statusId=3`)) }}><AnimatedNumber value={c.closedTickets ?? (c.totalTickets - c.openTickets)} /></span>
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
