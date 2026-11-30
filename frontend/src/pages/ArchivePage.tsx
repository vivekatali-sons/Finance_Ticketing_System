import { useDarkMode } from '@/hooks/useDarkMode'
import { useEffect, useState } from 'react'
import { useNavigate, Link } from 'react-router'
import {
  Search, ChevronLeft, ChevronRight, Archive, SlidersHorizontal, ChevronDown, RefreshCw,
  Activity, PauseCircle, CheckCircle2, XCircle, BadgeCheck, UserCheck, CircleDashed, Download,
} from 'lucide-react'
import { Input } from '@/components/ui/input'
import { Card } from '@/components/ui/card'
import { Button } from '@/components/ui/button'
import { Avatar } from '@/components/ui/avatar'
import { MultiSelect } from '@/components/ui/multi-select'
import { cn, formatTicketId } from '@/lib/utils'
import { ticketService } from '@/services/ticketService'
import { api, downloadAuthenticated } from '@/services/api'
import { useAuth } from '@/context/AuthContext'
import { useToast } from '@/components/ui/toast'
import { formatDate as fmtDate } from '@/lib/datetime'
import type { WorkOrderListItem } from '@/types'

const STATUS_CONFIG: Record<string, { icon: typeof CheckCircle2; text: string; bg: string; bgDark: string }> = {
  'In Progress': { icon: Activity,    text: '#0F766E', bg: '#F0FDFA', bgDark: 'rgba(15,118,110,0.12)' },
  'On Hold':     { icon: PauseCircle, text: '#92400E', bg: '#FFFBEB', bgDark: 'rgba(146,64,14,0.12)' },
  'Onhold':      { icon: PauseCircle, text: '#92400E', bg: '#FFFBEB', bgDark: 'rgba(146,64,14,0.12)' },
  'Completed':   { icon: CheckCircle2,text: '#047857', bg: '#ECFDF5', bgDark: 'rgba(4,120,87,0.12)' },
  'Closed':      { icon: BadgeCheck,  text: '#166534', bg: '#F0FDF4', bgDark: 'rgba(22,101,52,0.12)' },
  'Resolved':    { icon: BadgeCheck,  text: '#166534', bg: '#F0FDF4', bgDark: 'rgba(22,101,52,0.12)' },
  'Cancelled':   { icon: XCircle,     text: '#475569', bg: '#F8FAFC', bgDark: 'rgba(71,85,105,0.12)' },
  'Assigned':    { icon: UserCheck,   text: '#5B21B6', bg: '#F5F3FF', bgDark: 'rgba(91,33,182,0.12)' },
  'Unassigned':  { icon: CircleDashed,text: '#7C3AED', bg: '#F5F3FF', bgDark: 'rgba(124,58,237,0.12)' },
}

function formatDate(date?: string) { return date ? fmtDate(date) || '' : '' }
function fmtCompact(date?: string) {
  return date ? new Date(date).toLocaleString('en-GB', { day: '2-digit', month: 'short', hour: 'numeric', minute: '2-digit', hour12: true }) : ''
}

export function ArchivePage() {
  const navigate = useNavigate()
  const toast = useToast()
  const isDark = useDarkMode()
  const { lookups } = useAuth()

  const [tickets, setTickets] = useState<WorkOrderListItem[]>([])
  const [totalCount, setTotalCount] = useState(0)
  const [loading, setLoading] = useState(true)
  const [page, setPage] = useState(1)
  const [pageSize, setPageSize] = useState(20)
  const [hoveredRow, setHoveredRow] = useState<number | null>(null)

  const [year, setYear] = useState<number | null>(null)
  const [years, setYears] = useState<{ year: number; cnt: number }[]>([])

  // Filters (match the All Tickets page)
  const [showFilters, setShowFilters] = useState(false)
  const [buOptions, setBuOptions] = useState<{ value: number; label: string; keywords?: string }[]>([])
  const [sectionOptions, setSectionOptions] = useState<{ value: number; label: string; keywords?: string }[]>([])
  const [activeSectionIds, setActiveSectionIds] = useState<(string | number)[]>([])
  const [activeBuIds, setActiveBuIds] = useState<(string | number)[]>([])
  const [activeAssigneeIds, setActiveAssigneeIds] = useState<(string | number)[]>([])
  const [dateFrom, setDateFrom] = useState('')
  const [dateTo, setDateTo] = useState('')

  const assigneeOptions = ((lookups?.technicians || []) as { id: number; name: string }[]).map(t => ({ value: t.id, label: t.name }))
  const activeFilterCount = activeSectionIds.length + activeBuIds.length + activeAssigneeIds.length + (dateFrom ? 1 : 0) + (dateTo ? 1 : 0)

  // Debounced search
  const [search, setSearch] = useState('')
  const [debouncedSearch, setDebouncedSearch] = useState('')
  useEffect(() => {
    const id = setTimeout(() => { setDebouncedSearch(search); setPage(1) }, 300)
    return () => clearTimeout(id)
  }, [search])

  useEffect(() => {
    ticketService.getArchiveYears().then(res => { if (res.data) setYears([...res.data].sort((a, b) => b.year - a.year)) }).catch(() => {})
    api.get<any>('/lookup/business-units').then(res => { const l = res.data || res; if (Array.isArray(l)) setBuOptions(l.map((b: any) => {
      const code = b.description || b.buCode || b.code; const name = b.name ?? b.businessUnitName
      return { value: b.id ?? b.businessUnitId, label: code ? `${code} | ${name}` : name, keywords: code }
    })) }).catch(() => {})
    api.get<any>('/lookup/finance/sections').then(res => { const l = res.data || res; if (Array.isArray(l)) setSectionOptions(l.map((s: any) => ({ value: s.sectionId ?? s.id, label: s.code ? `${s.code} | ${s.name}` : s.name, keywords: s.code }))) }).catch(() => {})
  }, [])

  useEffect(() => {
    setLoading(true)
    let cancelled = false
    ticketService.listArchive({
      year: year ?? undefined,
      searchTerm: debouncedSearch || undefined,
      sectionIds: activeSectionIds.length ? activeSectionIds.join(',') : undefined,
      businessUnitIds: activeBuIds.length ? activeBuIds.join(',') : undefined,
      technicianIds: activeAssigneeIds.length ? activeAssigneeIds.join(',') : undefined,
      createdDateFrom: dateFrom || undefined,
      createdDateTo: dateTo || undefined,
      page, pageSize, sortBy: 'CreatedDate', sortDirection: 'DESC',
    })
      .then(res => { if (cancelled) return; if (res.data) { setTickets(res.data.items); setTotalCount(res.data.totalCount) } })
      .catch(() => { if (!cancelled) toast.error('Failed to load archived tickets. Please try again.') })
      .finally(() => { if (!cancelled) setLoading(false) })
    return () => { cancelled = true }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [year, debouncedSearch, activeSectionIds, activeBuIds, activeAssigneeIds, dateFrom, dateTo, page, pageSize])

  const [exporting, setExporting] = useState(false)
  // Server-side export of the FULL filtered archive set (every matching row, all years/filters).
  const handleExport = async () => {
    setExporting(true)
    try {
      const q = new URLSearchParams()
      if (year != null) q.append('year', String(year))
      if (debouncedSearch) q.append('searchTerm', debouncedSearch)
      if (activeSectionIds.length) q.append('sectionIds', activeSectionIds.join(','))
      if (activeBuIds.length) q.append('businessUnitIds', activeBuIds.join(','))
      if (activeAssigneeIds.length) q.append('technicianIds', activeAssigneeIds.join(','))
      if (dateFrom) q.append('createdDateFrom', dateFrom)
      if (dateTo) q.append('createdDateTo', dateTo)
      await downloadAuthenticated(`/workorders/archive/export?${q.toString()}`, `archive_${new Date().toISOString().split('T')[0]}.csv`)
    } catch { toast.error('Export failed') }
    finally { setExporting(false) }
  }

  const totalPages = Math.ceil(totalCount / pageSize) || 1
  const allYearsCount = years.reduce((sum, y) => sum + y.cnt, 0)
  const tabs: { label: string; value: number | null; count: number }[] = [
    { label: 'All', value: null, count: allYearsCount },
    ...years.map(y => ({ label: String(y.year), value: y.year, count: y.cnt })),
  ]

  return (
    <div className="flex flex-col gap-5 min-h-0 h-[calc(100vh-6rem)] sm:h-[calc(100vh-7rem)]">
      <div className="shrink-0">
        <h1 className="text-[18px] sm:text-[22px] font-semibold text-foreground tracking-tight">Archive</h1>
        <p className="text-[13px] text-muted-foreground mt-0.5">Browse closed tickets by year</p>
      </div>

      {/* Year tabs — active uses a readable gold-tinted state (not navy) */}
      <div className="shrink-0 flex items-center gap-2 flex-wrap">
        {tabs.map(tab => {
          const active = year === tab.value
          return (
            <button
              key={tab.label}
              onClick={() => { setYear(tab.value); setPage(1) }}
              className={cn(
                'rounded-lg px-3.5 py-1.5 text-[13px] font-medium transition-all cursor-pointer border',
                active
                  ? 'bg-gold/10 text-foreground border-gold font-semibold shadow-sm'
                  : 'bg-card text-muted-foreground border-border hover:text-foreground hover:border-muted-foreground/30',
              )}
            >
              {tab.label}
              <span className={cn('ml-1.5 text-[11px] tabular-nums', active ? 'text-gold' : 'text-muted-foreground/60')}>
                ({tab.count.toLocaleString()})
              </span>
            </button>
          )
        })}
      </div>

      {/* Search + Filters (mirrors All Tickets) */}
      <Card className="shrink-0 px-3 py-3 sm:px-5 sm:py-4" style={{ boxShadow: '0 1px 3px rgba(0,0,0,0.04), 0 4px 12px rgba(0,0,0,0.03)' }}>
        <div className="flex items-center gap-2 sm:gap-3">
          <div className="relative flex-[7] min-w-0">
            <Search className="absolute left-3.5 top-1/2 -translate-y-1/2 h-4 w-4 text-muted-foreground/40" />
            <Input placeholder="Search by ID or title..." value={search} onChange={e => setSearch(e.target.value)}
              className="pl-10 h-9 text-[13px] rounded-lg shadow-sm" />
          </div>
          <Button variant="outline" size="sm" className="h-9 text-[13px] gap-2 shadow-sm shrink-0"
            onClick={() => setShowFilters(v => !v)} aria-expanded={showFilters}>
            <SlidersHorizontal className="h-3.5 w-3.5" />
            <span className="hidden sm:inline">Filters{activeFilterCount > 0 ? ` (${activeFilterCount})` : ''}</span>
            <ChevronDown className={cn('h-3.5 w-3.5 transition-transform', showFilters && 'rotate-180')} />
          </Button>
          <Button variant="outline" size="sm" className="h-9 text-[13px] gap-2 shadow-sm shrink-0"
            onClick={handleExport} disabled={exporting || loading || totalCount === 0}>
            <Download className="h-3.5 w-3.5" />
            <span className="hidden sm:inline">{exporting ? 'Exporting…' : 'Export'}</span>
          </Button>
        </div>

        {showFilters && (
          <>
            <div className="flex items-center gap-2 sm:gap-3 flex-wrap mt-3">
              {sectionOptions.length > 0 && (
                <MultiSelect className="min-w-[150px]" placeholder="All Sections" values={activeSectionIds}
                  onChange={v => { setActiveSectionIds(v); setPage(1) }} options={sectionOptions} />
              )}
              {buOptions.length > 0 && (
                <MultiSelect className="min-w-[160px]" placeholder="All Business Units" values={activeBuIds}
                  onChange={v => { setActiveBuIds(v); setPage(1) }} options={buOptions} />
              )}
              {assigneeOptions.length > 0 && (
                <MultiSelect className="min-w-[160px]" placeholder="All Assignees" values={activeAssigneeIds}
                  onChange={v => { setActiveAssigneeIds(v); setPage(1) }} options={assigneeOptions} />
              )}
            </div>
            <div className="flex items-center gap-3 mt-3 flex-wrap">
              <div className="flex items-center gap-2">
                <input type="date" value={dateFrom} onChange={e => { setDateFrom(e.target.value); setPage(1) }}
                  className="h-9 rounded-lg border border-input bg-card px-3 text-[13px] text-foreground cursor-pointer focus:outline-none focus:ring-2 focus:ring-gold/20 focus:border-gold shadow-sm transition-all hover:border-muted-foreground/30" />
                <span className="text-[12px] text-muted-foreground/50">to</span>
                <input type="date" value={dateTo} onChange={e => { setDateTo(e.target.value); setPage(1) }}
                  className="h-9 rounded-lg border border-input bg-card px-3 text-[13px] text-foreground cursor-pointer focus:outline-none focus:ring-2 focus:ring-gold/20 focus:border-gold shadow-sm transition-all hover:border-muted-foreground/30" />
              </div>
              {activeFilterCount > 0 && (
                <Button variant="outline" size="sm" className="h-9 text-[13px] gap-2 shadow-sm"
                  onClick={() => { setActiveSectionIds([]); setActiveBuIds([]); setActiveAssigneeIds([]); setDateFrom(''); setDateTo(''); setPage(1) }}>
                  <RefreshCw className="h-3.5 w-3.5" /> Clear
                </Button>
              )}
            </div>
          </>
        )}
      </Card>

      {/* Table */}
      <Card className="flex-1 min-h-0 flex flex-col overflow-hidden" style={{ boxShadow: '0 1px 2px rgba(0,0,0,0.04), 0 3px 10px rgba(0,0,0,0.05)' }}>
        <div className="flex-1 min-h-0 overflow-auto">
          <table className="w-full min-w-[1100px]">
            <thead className="sticky top-0 z-10 [&_th]:bg-card">
              <tr style={{ borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0'}` }}>
                {['#', 'ID', 'Section', 'Subject', 'Requester', 'Business Unit', 'Assigned To', 'Created', 'Closed', 'Status'].map(label => (
                  <th key={label} className={cn('text-left py-2.5 px-4 text-[10px] font-semibold uppercase text-muted-foreground tracking-wider', label === 'Subject' && 'pl-5 w-[30%]')}>{label}</th>
                ))}
              </tr>
            </thead>
            <tbody>
              {loading ? (
                Array.from({ length: 5 }).map((_, i) => (
                  <tr key={i} style={{ borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.03)' : '#F1F5F9'}` }}>
                    <td className="py-4 px-5" colSpan={10}>
                      <div className="flex items-center gap-3">
                        <div className="h-4 w-16 bg-muted rounded animate-pulse" />
                        <div className="h-4 w-48 bg-muted rounded animate-pulse" />
                      </div>
                    </td>
                  </tr>
                ))
              ) : tickets.length === 0 ? (
                <tr>
                  <td colSpan={10} className="py-20 text-center">
                    {debouncedSearch || activeFilterCount > 0 ? (<>
                      <Search className="h-8 w-8 text-muted-foreground/15 mx-auto mb-3" />
                      <p className="text-[14px] font-medium text-muted-foreground">No matching archived tickets</p>
                      <p className="text-[12px] text-muted-foreground/60 mt-1">Try adjusting your search or filters</p>
                    </>) : (<>
                      <Archive className="h-10 w-10 text-muted-foreground/15 mx-auto mb-3" />
                      <p className="text-[15px] font-semibold text-foreground/80">No archived tickets</p>
                      <p className="text-[13px] text-muted-foreground/60 mt-1.5 max-w-[280px] mx-auto">Closed tickets for {year ?? 'all years'} will appear here.</p>
                    </>)}
                  </td>
                </tr>
              ) : (
                tickets.map((t, i) => {
                  const sc = STATUS_CONFIG[t.statusName] || STATUS_CONFIG['Closed']
                  const StatusIcon = sc.icon
                  const isHovered = hoveredRow === t.workOrderId
                  return (
                    <tr key={t.workOrderId} className="cursor-pointer transition-all duration-150"
                      style={{
                        borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.04)' : '#F0F1F3'}`,
                        backgroundColor: isHovered ? (isDark ? 'rgba(255,255,255,0.05)' : '#F0F4FF') : (i % 2 === 1 ? (isDark ? 'rgba(255,255,255,0.015)' : '#FAFBFC') : 'transparent'),
                        boxShadow: isHovered ? '0 1px 4px rgba(0,0,0,0.04)' : 'none',
                      }}
                      onMouseEnter={() => setHoveredRow(t.workOrderId)} onMouseLeave={() => setHoveredRow(null)}
                      onClick={e => (e.metaKey || e.ctrlKey) ? window.open(`/tickets/${t.workOrderId}`, '_blank', 'noopener') : navigate(`/tickets/${t.workOrderId}`)}>
                      <td className="py-3.5 px-2 pl-4 text-[11px] tabular-nums text-muted-foreground/40 w-8">{(page - 1) * pageSize + i + 1}</td>
                      <td className="py-3.5 px-4 whitespace-nowrap">
                        <Link to={`/tickets/${t.workOrderId}`} onClick={e => e.stopPropagation()} className="text-[12px] tabular-nums font-mono font-semibold text-gold hover:underline">{formatTicketId(t.workOrderId)}</Link>
                      </td>
                      <td className="py-3.5 px-4 text-[12px] font-medium text-foreground whitespace-nowrap" title={t.sectionName || ''}>{t.sectionCode || t.sectionName || '-'}</td>
                      <td className="py-3.5 px-4">
                        <Link to={`/tickets/${t.workOrderId}`} onClick={e => e.stopPropagation()} className="text-[13px] font-semibold text-foreground line-clamp-2 leading-tight hover:underline hover:text-gold">{t.title}</Link>
                      </td>
                      <td className="py-3 px-4 text-[12px] text-foreground whitespace-nowrap" title={t.requesterEmail || ''}>{t.requesterName || '-'}</td>
                      <td className="py-3 px-4 text-[12px] text-foreground whitespace-nowrap" title={t.businessUnitName || ''}>{t.buCode || t.businessUnitName || '-'}</td>
                      <td className="py-3 px-4">
                        {t.technicianName ? (
                          <div className="flex items-center gap-2 min-w-0">
                            <Avatar name={t.technicianName} size="sm" className="h-6 w-6 shrink-0 text-[9px]" />
                            <span className="text-[12px] text-foreground leading-tight">{t.technicianName}</span>
                          </div>
                        ) : (<span className="text-[11px] text-muted-foreground/40 italic">Unassigned</span>)}
                      </td>
                      <td className="py-3 px-4 text-[12px] text-muted-foreground tabular-nums whitespace-nowrap">{fmtCompact(t.createdDate)}</td>
                      <td className="py-3 px-4 text-[12px] text-muted-foreground tabular-nums whitespace-nowrap">{formatDate(t.dueDate) || '--'}</td>
                      <td className="py-3 px-4 pr-5">
                        <span className="inline-flex items-center gap-1.5 rounded-full px-2.5 py-1 text-[11px] font-medium" style={{ backgroundColor: isDark ? sc.bgDark : sc.bg, color: sc.text }}>
                          <StatusIcon className="h-3 w-3" />{t.statusName}
                        </span>
                      </td>
                    </tr>
                  )
                })
              )}
            </tbody>
          </table>
        </div>

        {tickets.length > 0 && (
          <div className="shrink-0 flex flex-col sm:flex-row items-start sm:items-center justify-between gap-2 px-4 sm:px-5 py-3" style={{ borderTop: `1px solid ${isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0'}` }}>
            <span className="text-[12px] text-muted-foreground tabular-nums">{tickets.length} / {totalCount.toLocaleString()} ticket{totalCount !== 1 ? 's' : ''}</span>
            <div className="flex items-center gap-3">
              <div className="flex items-center gap-1.5">
                <span className="text-[11px] text-muted-foreground">Show</span>
                <select value={pageSize} onChange={e => { setPageSize(Number(e.target.value)); setPage(1) }}
                  className="h-7 rounded border border-input bg-card px-1.5 text-[11px] text-foreground cursor-pointer focus:outline-none">
                  {[10, 20, 50, 100].map(n => <option key={n} value={n}>{n}</option>)}
                </select>
              </div>
              <div className="flex items-center gap-1">
                <button onClick={() => setPage(p => Math.max(1, p - 1))} disabled={page === 1}
                  className="rounded-lg p-1.5 text-muted-foreground hover:bg-accent/10 disabled:opacity-30 disabled:cursor-not-allowed transition-colors cursor-pointer"><ChevronLeft className="h-4 w-4" /></button>
                <span className="text-[12px] text-muted-foreground px-2 tabular-nums">{page} / {totalPages}</span>
                <button onClick={() => setPage(p => Math.min(totalPages, p + 1))} disabled={page === totalPages}
                  className="rounded-lg p-1.5 text-muted-foreground hover:bg-accent/10 disabled:opacity-30 disabled:cursor-not-allowed transition-colors cursor-pointer"><ChevronRight className="h-4 w-4" /></button>
              </div>
            </div>
          </div>
        )}
      </Card>
    </div>
  )
}
