import { useState, useEffect } from 'react'
import { useNavigate } from 'react-router'
import { Search, Download, RefreshCw, FileText, Clock, PauseCircle, CheckCircle2, AlertTriangle, SlidersHorizontal, ChevronDown } from 'lucide-react'
import { Button } from '@/components/ui/button'
import { Input } from '@/components/ui/input'
import { Card } from '@/components/ui/card'
import { Badge } from '@/components/ui/badge'
import { cn } from '@/lib/utils'
import { useDarkMode } from '@/hooks/useDarkMode'
import { api } from '@/services/api'
import { useAuth } from '@/context/AuthContext'
import { formatDate as fmtDate } from '@/lib/datetime'

interface ReportItem {
  workOrderId: number; title: string; requesterName: string | null
  dueDate: string | null; ticketStatus: string; createdDate: string; category: string
  technicianName: string | null; firstActionDate: string | null
  responseTimeDays: number | null; lastActionDate: string | null
  dateClosed: string | null; resolutionTimeDays: number | null
  internalNotes: string | null; reviewComments: string | null; isOverdue: boolean
}

function formatDate(d: string | null) {
  return fmtDate(d) || ''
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
  const [search, setSearch] = useState('')
  const [techFilter, setTechFilter] = useState('')
  const [statusFilter, setStatusFilter] = useState('')
  const [dateFrom, setDateFrom] = useState('')
  const [dateTo, setDateTo] = useState('')
  const [showFilters, setShowFilters] = useState<boolean>(false)

  useEffect(() => { loadData() }, [techFilter])

  const loadData = () => {
    setLoading(true)
    const params = new URLSearchParams()
    if (techFilter) params.append('technicianId', techFilter)
    if (search) params.append('searchTerm', search)
    api.get<any>(`/workorders/contract-tracking?${params.toString()}`)
      .then(res => { if (res.data) setData(res.data) })
      .catch(() => {})
      .finally(() => setLoading(false))
  }

  // Master technician + status lookups come from AuthContext (cached single
  // /api/lookup/all roundtrip on bootstrap). Keeps Reports dropdowns in sync
  // with All Tickets / Unassigned and avoids deriving options from visible rows.
  const technicians = (lookups?.technicians ?? []).map(t => ({ technicianId: t.id, technicianName: t.name }))
  const statusOptions = lookups?.statuses?.length
    ? lookups.statuses.filter(s => s.isActive).map(s => s.name)
    : Array.from(new Set(data.map(d => d.ticketStatus).filter(Boolean))).sort((a, b) => a.localeCompare(b))

  const filtered = data.filter(d => {
    if (statusFilter && d.ticketStatus !== statusFilter) return false
    if (dateFrom && (!d.createdDate || d.createdDate.slice(0, 10) < dateFrom)) return false
    if (dateTo && (!d.createdDate || d.createdDate.slice(0, 10) > dateTo)) return false
    return true
  })

  const total = filtered.length
  const inProgress = filtered.filter(d => d.ticketStatus === 'In Progress').length
  const onHold = filtered.filter(d => d.ticketStatus === 'On Hold' || d.ticketStatus === 'Onhold').length
  const resolved = filtered.filter(d => d.ticketStatus === 'Resolved').length
  const overdue = filtered.filter(d => d.isOverdue).length

  const handleExport = () => {
    const rows = filtered.map(d => ({
      'Ticket ID': d.workOrderId,
      'Subject': d.title,
      'Requester Name': d.requesterName || '',
      'Due By': d.dueDate ? new Date(d.dueDate) : '',
      'Status': d.ticketStatus,
      'Created Date': new Date(d.createdDate),
      'Category': d.category,
      'Date First Action Taken': d.firstActionDate ? new Date(d.firstActionDate) : '',
      'Response Time (Days)': d.responseTimeDays || '',
      'Last Action Date': d.lastActionDate ? new Date(d.lastActionDate) : '',
      'Date Closed': d.dateClosed ? new Date(d.dateClosed) : '',
      'Resolution Time (Days)': d.resolutionTimeDays || '',
      'Work Done / Notes': d.internalNotes || d.reviewComments || '',
      'Overdue?': d.isOverdue ? 'YES' : 'NO',
      'Age Bucket (Days Open)': ageBucket(d.createdDate, d.dateClosed),
    }))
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
    const consultant = technicians.find(t => String(t.technicianId) === techFilter)
    const today = new Date().toISOString().slice(0, 10)
    const dateSuffix = dateFrom || dateTo ? `_${dateFrom || 'start'}_to_${dateTo || 'today'}` : ''
    const base = consultant ? consultant.technicianName.replace(/\s+/g, '_') : 'Report'
    a.download = `${base}${dateSuffix}_${today}.csv`
    a.click(); URL.revokeObjectURL(url)
  }

  return (
    <div className="space-y-5">
      {/* Header */}
      <div className="flex items-center justify-between flex-wrap gap-3">
        <div>
          <h1 className="text-[22px] font-semibold text-foreground tracking-tight">Reports</h1>
          <p className="text-[13px] text-muted-foreground mt-0.5">Ticket metrics and tracking by team member</p>
        </div>
        <Button variant="outline" className="gap-2 shadow-sm" onClick={handleExport} disabled={filtered.length === 0}>
          <Download className="h-4 w-4" /> Download Report
        </Button>
      </div>

      {/* Summary Cards */}
      <div className="grid grid-cols-2 sm:grid-cols-3 lg:grid-cols-5 gap-3">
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

      {/* Filters — same collapsible pattern as All Tickets / Unassigned: lean
          toolbar by default (search + Filters toggle + Apply), advanced row
          (consultant, status, date range, Clear) tucked behind a chevron. */}
      <Card className="px-3 py-3 sm:px-5 sm:py-4" style={{ boxShadow: '0 1px 3px rgba(0,0,0,0.04), 0 4px 12px rgba(0,0,0,0.03)' }}>
        <div className="flex items-center gap-2 sm:gap-3">
          <div className="relative flex-[7] min-w-0">
            <Search className="absolute left-3.5 top-1/2 -translate-y-1/2 h-4 w-4 text-muted-foreground/40" />
            <Input placeholder="Search by ID or title..." value={search}
              onChange={e => setSearch(e.target.value)}
              onKeyDown={e => e.key === 'Enter' && loadData()}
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
          <Button variant="outline" size="sm" className="h-9 text-[13px] gap-2 shadow-sm shrink-0" onClick={loadData}>
            <RefreshCw className="h-3.5 w-3.5" /> Apply
          </Button>
        </div>

        {showFilters && (
          <>
            <div className="flex items-center gap-2 sm:gap-3 flex-wrap mt-3">
              <select value={techFilter} onChange={e => setTechFilter(e.target.value)}
                className="h-9 rounded-lg border border-input bg-card px-3 text-[13px] text-foreground cursor-pointer focus:outline-none focus:ring-2 focus:ring-gold/20 focus:border-gold shadow-sm transition-all hover:border-muted-foreground/30">
                <option value="">All Assignees</option>
                {technicians.map(t => <option key={t.technicianId} value={t.technicianId}>{t.technicianName}</option>)}
              </select>
              <select value={statusFilter} onChange={e => setStatusFilter(e.target.value)}
                className="h-9 rounded-lg border border-input bg-card px-3 text-[13px] text-foreground cursor-pointer focus:outline-none focus:ring-2 focus:ring-gold/20 focus:border-gold shadow-sm transition-all hover:border-muted-foreground/30">
                <option value="">All Statuses</option>
                {statusOptions.map(s => <option key={s} value={s}>{s}</option>)}
              </select>
            </div>
            <div className="flex items-center gap-3 mt-3 flex-wrap">
              <div className="flex items-center gap-2">
                <input type="date" value={dateFrom} onChange={e => setDateFrom(e.target.value)} max={dateTo || undefined}
                  className="h-9 rounded-lg border border-input bg-card px-3 text-[13px] text-foreground cursor-pointer focus:outline-none focus:ring-2 focus:ring-gold/20 focus:border-gold shadow-sm transition-all hover:border-muted-foreground/30" />
                <span className="text-[12px] text-muted-foreground/50">&rarr;</span>
                <input type="date" value={dateTo} onChange={e => setDateTo(e.target.value)} min={dateFrom || undefined}
                  className="h-9 rounded-lg border border-input bg-card px-3 text-[13px] text-foreground cursor-pointer focus:outline-none focus:ring-2 focus:ring-gold/20 focus:border-gold shadow-sm transition-all hover:border-muted-foreground/30" />
              </div>
              <Button variant="outline" size="sm" className="h-9 text-[13px] gap-2 shadow-sm" onClick={loadData}>
                <RefreshCw className="h-3.5 w-3.5" /> Refresh
              </Button>
              <Button variant="outline" size="sm" className="h-9 text-[13px] shadow-sm"
                onClick={() => {
                  setTechFilter(''); setStatusFilter('');
                  setDateFrom(''); setDateTo(''); setSearch('');
                }}>
                Clear
              </Button>
            </div>
          </>
        )}
      </Card>

      {/* Table */}
      <Card style={{ boxShadow: '0 1px 3px rgba(0,0,0,0.04), 0 4px 12px rgba(0,0,0,0.03)' }}>
        <div className="overflow-x-auto">
          <table className="w-full min-w-[1200px]">
            <thead>
              <tr style={{ borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0'}` }}>
                {['#', 'Ticket ID', 'Subject', 'Requester', 'Due By', 'Status', 'Created', 'Category', 'First Action', 'Resp. (Days)', 'Last Action', 'Closed', 'Res. (Days)', 'Notes', 'Overdue', 'Age'].map(h => (
                  <th key={h} className="text-left py-2.5 px-3 text-[10px] font-semibold uppercase text-muted-foreground tracking-wider first:pl-5 whitespace-nowrap">{h}</th>
                ))}
              </tr>
            </thead>
            <tbody>
              {loading ? Array.from({ length: 5 }).map((_, i) => (
                <tr key={i} style={{ borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.03)' : '#F1F5F9'}` }}>
                  <td colSpan={16} className="py-3 px-5"><div className="h-4 w-48 bg-muted rounded animate-pulse" /></td>
                </tr>
              )) : filtered.length === 0 ? (
                <tr><td colSpan={16} className="py-16 text-center text-muted-foreground text-[14px]">No data found</td></tr>
              ) : filtered.map((d, i) => (
                <tr key={d.workOrderId}
                  className={cn('transition-colors duration-100 cursor-pointer hover:bg-accent/20', d.isOverdue && 'overdue-row')}
                  style={{ borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.03)' : '#F1F5F9'}`, backgroundColor: i % 2 === 1 ? (isDark ? 'rgba(255,255,255,0.015)' : '#FAFBFC') : 'transparent' }}
                  onClick={() => navigate(`/tickets/${d.workOrderId}`)}
                >
                  <td className="py-2.5 px-3 pl-5 text-[11px] text-muted-foreground/40 tabular-nums">{i + 1}</td>
                  <td className="py-2.5 px-3 text-[12px] font-semibold text-info tabular-nums">#{d.workOrderId}</td>
                  <td className="py-2.5 px-3 text-[12px] font-medium text-foreground max-w-[200px] truncate">{d.title}</td>
                  <td className="py-2.5 px-3 text-[11px] text-muted-foreground">{d.requesterName || '-'}</td>
                  <td className="py-2.5 px-3 text-[11px] tabular-nums" style={{ color: d.isOverdue ? '#EF4444' : undefined, fontWeight: d.isOverdue ? 600 : undefined }}>{formatDate(d.dueDate) || '-'}</td>
                  <td className="py-2.5 px-3"><Badge variant={d.ticketStatus === 'In Progress' ? 'info' : d.ticketStatus === 'Completed' ? 'success' : d.ticketStatus === 'Resolved' ? 'success' : d.ticketStatus === 'On Hold' || d.ticketStatus === 'Onhold' ? 'warning' : 'muted'}>{d.ticketStatus}</Badge></td>
                  <td className="py-2.5 px-3 text-[11px] text-muted-foreground tabular-nums">{formatDate(d.createdDate)}</td>
                  <td className="py-2.5 px-3 text-[11px] text-muted-foreground max-w-[140px] truncate">{d.category}</td>
                  <td className="py-2.5 px-3 text-[11px] text-muted-foreground tabular-nums">{formatDate(d.firstActionDate) || '-'}</td>
                  <td className="py-2.5 px-3 text-center">
                    {d.responseTimeDays != null ? (
                      <span className="text-[11px] tabular-nums font-semibold" style={{ color: d.responseTimeDays > 5 ? '#EF4444' : d.responseTimeDays > 2 ? '#F59E0B' : '#22C55E' }}>{d.responseTimeDays.toFixed(1)}</span>
                    ) : <span className="text-[11px] text-muted-foreground/40">-</span>}
                  </td>
                  <td className="py-2.5 px-3 text-[11px] text-muted-foreground tabular-nums">{formatDate(d.lastActionDate) || '-'}</td>
                  <td className="py-2.5 px-3 text-[11px] text-muted-foreground tabular-nums">{formatDate(d.dateClosed) || '-'}</td>
                  <td className="py-2.5 px-3 text-center">
                    {d.resolutionTimeDays != null ? (
                      <span className="text-[11px] tabular-nums font-semibold" style={{ color: d.resolutionTimeDays > 14 ? '#EF4444' : d.resolutionTimeDays > 7 ? '#F59E0B' : '#22C55E' }}>{d.resolutionTimeDays.toFixed(1)}</span>
                    ) : <span className="text-[11px] text-muted-foreground/40">-</span>}
                  </td>
                  <td className="py-2.5 px-3 text-[11px] text-muted-foreground max-w-[180px] truncate">{d.internalNotes || d.reviewComments || '-'}</td>
                  <td className="py-2.5 px-3 text-center">{d.isOverdue ? <Badge variant="danger">YES</Badge> : <span className="text-[11px] text-muted-foreground/40">NO</span>}</td>
                  <td className="py-2.5 px-3 text-[11px] text-muted-foreground tabular-nums text-center">{ageBucket(d.createdDate, d.dateClosed)}</td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
        <div className="px-5 py-3 text-[12px] text-muted-foreground" style={{ borderTop: `1px solid ${isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0'}` }}>
          {filtered.length} tickets
        </div>
      </Card>
    </div>
  )
}
