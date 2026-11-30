import { useEffect, useState } from 'react'
import { useNavigate } from 'react-router'
import { CheckCircle2, Circle, Clock, AlertTriangle, Search, ListChecks, UserCheck, UserPlus, ChevronLeft, ChevronRight, Hourglass, ExternalLink, Download } from 'lucide-react'
import { Card } from '@/components/ui/card'
import { Input } from '@/components/ui/input'
import { Badge } from '@/components/ui/badge'
import { Button } from '@/components/ui/button'
import { cn, formatTicketId } from '@/lib/utils'
import { useDarkMode } from '@/hooks/useDarkMode'
import { useToast } from '@/components/ui/toast'
import { downloadAuthenticated } from '@/services/api'
import { taskService } from '@/services/taskService'
import type { FinanceTask } from '@/services/taskService'

// My Tasks: server-side paginated + filtered list (mirrors the All-Tickets table).
// Two views: assigned to me, and created by me.
type Tab = 'mine' | 'created'

// Task lifecycle: In Progress (active) → On Hold (held behind active, SLA paused)
//   → Awaiting Approval (completed, pending approver) → Completed | Cancelled.
// 'Pending' is legacy (tasks are created In Progress now) so it's not offered.
const STATUS_FILTERS = [
  { key: '',                 label: 'All' },
  { key: 'In Progress',      label: 'In Progress' },
  { key: 'On Hold',          label: 'On Hold' },
  { key: 'Awaiting Approval',label: 'Awaiting' },
  { key: 'Completed',        label: 'Completed' },
  { key: 'Cancelled',        label: 'Cancelled' },
]

export function MyTasksPage() {
  const [tab, setTab] = useState<Tab>('mine')
  const [tasks, setTasks] = useState<FinanceTask[]>([])
  const [search, setSearch] = useState('')
  const [debouncedSearch, setDebouncedSearch] = useState('')
  const [statusFilter, setStatusFilter] = useState('')
  const [page, setPage] = useState(1)
  const [pageSize, setPageSize] = useState(20)
  const [totalCount, setTotalCount] = useState(0)
  const [loading, setLoading] = useState(false)
  const [exporting, setExporting] = useState(false)
  const isDark = useDarkMode()
  const navigate = useNavigate()
  const toast = useToast()

  const totalPages = Math.ceil(totalCount / pageSize) || 1

  // Server-side export of the FULL filtered set for the active tab (not just this page).
  const handleExport = async () => {
    setExporting(true)
    try {
      const q = new URLSearchParams()
      if (statusFilter) q.append('status', statusFilter)
      if (debouncedSearch) q.append('search', debouncedSearch)
      const path = tab === 'mine' ? 'mine' : 'created-by-me'
      const label = tab === 'mine' ? 'my_tasks' : 'my_created_tasks'
      await downloadAuthenticated(`/tasks/${path}/export?${q.toString()}`, `${label}_${new Date().toISOString().split('T')[0]}.csv`)
    } catch { toast.error('Export failed') }
    finally { setExporting(false) }
  }

  // Debounce search (300ms) and reset to page 1, like the tickets list.
  useEffect(() => {
    const id = setTimeout(() => { setDebouncedSearch(search); setPage(1) }, 300)
    return () => clearTimeout(id)
  }, [search])

  // Note: tab/status changes reset page to 1 synchronously inside their click
  // handlers (batched with the filter change) so the fetch effect fires once.

  useEffect(() => {
    setLoading(true)
    const fn = tab === 'mine' ? taskService.mine : taskService.createdByMe
    fn({ status: statusFilter || undefined, search: debouncedSearch || undefined, page, pageSize })
      .then(res => {
        setTasks(res.data?.items || [])
        setTotalCount(res.data?.totalCount || 0)
      })
      .catch(e => toast.error(e instanceof Error ? e.message : 'Failed to load tasks'))
      .finally(() => setLoading(false))
    /* eslint-disable-next-line react-hooks/exhaustive-deps */
  }, [tab, statusFilter, debouncedSearch, page, pageSize])

  const statusBadge = (s: string) => (
    <Badge variant={s === 'Completed' ? 'success' : s === 'In Progress' ? 'info' : s === 'On Hold' ? 'warning' : s === 'Awaiting Approval' ? 'warning' : s === 'Cancelled' ? 'muted' : 'warning'}>{s}</Badge>
  )

  return (
    <div className="flex flex-col gap-5 min-h-0 h-[calc(100vh-6rem)] sm:h-[calc(100vh-7rem)]">
      <div className="shrink-0 flex items-start justify-between gap-3">
        <div>
          <h1 className="text-[22px] font-semibold text-foreground tracking-tight">My Tasks</h1>
          <p className="text-[13px] text-muted-foreground mt-0.5">Tasks delegated within Finance tickets.</p>
        </div>
        <Button size="sm" variant="outline" onClick={handleExport} disabled={exporting || loading || totalCount === 0}
          className="h-9 gap-1.5 shrink-0"><Download className="h-3.5 w-3.5" /> {exporting ? 'Exporting…' : 'Export'}</Button>
      </div>

      {/* Tab switcher */}
      <div className="shrink-0 flex items-center gap-1 rounded-lg p-0.5 w-fit" style={{ background: isDark ? 'rgba(255,255,255,0.05)' : '#F1F5F9' }}>
        {[
          { key: 'mine' as Tab, label: 'Assigned to me', icon: UserCheck },
          { key: 'created' as Tab, label: 'Created by me', icon: UserPlus },
        ].map(t => (
          <button key={t.key} onClick={() => { setTab(t.key); setPage(1) }}
            className={cn('flex items-center gap-1.5 px-3 py-1.5 rounded-md text-[12px] font-medium transition-all cursor-pointer',
              tab === t.key ? 'bg-card text-foreground shadow-sm' : 'text-muted-foreground hover:text-foreground')}>
            <t.icon className="h-3.5 w-3.5" /> {t.label}
          </button>
        ))}
      </div>

      {/* Toolbar: search + status filter */}
      <Card className="shrink-0 p-3" style={{ boxShadow: '0 1px 2px rgba(0,0,0,0.04)' }}>
        <div className="flex items-center gap-3 flex-wrap">
          <div className="relative flex-[7] min-w-[220px]">
            <Search className="absolute left-3.5 top-1/2 -translate-y-1/2 h-4 w-4 text-muted-foreground/40" />
            <Input placeholder="Search by task ID, ticket ID, task, category or item..." value={search} onChange={e => setSearch(e.target.value)}
              className="pl-10 h-9 text-[13px] rounded-lg shadow-sm" />
          </div>
          <div className="flex items-center gap-1.5 flex-wrap">
            {STATUS_FILTERS.map(s => (
              <button key={s.key || 'all'} onClick={() => { setStatusFilter(s.key); setPage(1) }}
                className={cn('px-2.5 py-1 rounded-full text-[11px] font-medium transition-all cursor-pointer',
                  statusFilter === s.key ? 'bg-foreground text-background' : 'bg-muted text-muted-foreground hover:text-foreground')}>
                {s.label}
              </button>
            ))}
          </div>
        </div>
      </Card>

      {/* Table */}
      <Card className="flex-1 min-h-0 flex flex-col overflow-hidden" style={{ boxShadow: '0 1px 2px rgba(0,0,0,0.04), 0 3px 10px rgba(0,0,0,0.05)' }}>
        <div className="flex-1 min-h-0 overflow-auto">
          <table className="w-full min-w-[1080px]">
            <thead className="sticky top-0 z-10 [&_th]:bg-card">
              <tr style={{ borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0'}` }}>
                {['#', 'Task ID', 'Ticket', 'Task', 'Business Unit', 'Section', 'Category', 'Item', tab === 'mine' ? 'Created By' : 'Assigned To', 'Created', 'Due', 'Status', ''].map(col => (
                  <th key={col || 'a'} className="text-left py-2.5 px-4 text-[10px] font-semibold uppercase text-muted-foreground tracking-wider first:pl-5">{col}</th>
                ))}
              </tr>
            </thead>
            <tbody>
              {loading ? (
                Array.from({ length: 5 }).map((_, i) => (
                  <tr key={i} style={{ borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.03)' : '#F1F5F9'}` }}>
                    <td colSpan={14} className="py-3.5 px-4"><div className="h-4 rounded bg-muted/60 animate-pulse" /></td>
                  </tr>
                ))
              ) : tasks.length === 0 ? (
                <tr><td colSpan={14} className="py-12 text-center text-[13px] text-muted-foreground">
                  <ListChecks className="h-8 w-8 mx-auto mb-2 text-muted-foreground/40" />
                  No tasks {debouncedSearch ? 'match your search' : tab === 'mine' ? 'assigned to you' : 'created by you'}.
                </td></tr>
              ) : tasks.map((t, i) => {
                const otherParty = tab === 'mine' ? t.createdByName : t.assignedToName
                return (
                  <tr key={t.taskId} onClick={e => (e.metaKey || e.ctrlKey) ? window.open(`/tasks/${t.taskId}`, '_blank', 'noopener') : navigate(`/tasks/${t.taskId}`)}
                    className="transition-colors duration-100 hover:bg-accent/20 cursor-pointer"
                    style={{ borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.03)' : '#F1F5F9'}`, backgroundColor: i % 2 === 1 ? (isDark ? 'rgba(255,255,255,0.01)' : '#FAFBFD') : 'transparent' }}>
                    <td className="py-3 px-4 pl-5 text-[12px] text-muted-foreground/50 tabular-nums">{(page - 1) * pageSize + i + 1}</td>
                    <td className="py-3 px-4 text-[12px] font-semibold text-info tabular-nums whitespace-nowrap">#{t.taskId}</td>
                    <td className="py-3 px-4 text-[12px] text-foreground tabular-nums whitespace-nowrap" title={t.parentTicketTitle || ''}>{formatTicketId(t.parentWorkOrderId)}</td>
                    <td className="py-3 px-4">
                      <div className="flex items-start gap-2">
                        {t.status === 'Completed' ? <CheckCircle2 className="h-3.5 w-3.5 text-success mt-0.5 shrink-0" />
                          : t.status === 'Awaiting Approval' ? <Hourglass className="h-3.5 w-3.5 text-amber-500 mt-0.5 shrink-0" />
                          : <Circle className="h-3.5 w-3.5 text-muted-foreground mt-0.5 shrink-0" />}
                        <p className="text-[13px] font-medium text-foreground">{t.title}</p>
                      </div>
                    </td>
                    <td className="py-3 px-4 text-[12px] text-foreground" title={t.businessUnitName || ''}>{t.buCode || t.businessUnitName || '-'}</td>
                    <td className="py-3 px-4 text-[12px] text-foreground" title={t.sectionName || ''}>{t.sectionCode || t.sectionName || '-'}</td>
                    <td className="py-3 px-4 text-[12px] text-foreground">{t.categoryName || '-'}</td>
                    <td className="py-3 px-4 text-[12px] text-foreground">{t.itemName || '-'}</td>
                    <td className="py-3 px-4 text-[12px] text-foreground">{otherParty || '-'}</td>
                    <td className="py-3 px-4 text-[12px] text-muted-foreground tabular-nums whitespace-nowrap">{new Date(t.createdDate).toLocaleString('en-GB', { day: '2-digit', month: 'short', hour: 'numeric', minute: '2-digit', hour12: true })}</td>
                    <td className="py-3 px-4">
                      {t.dueDate ? (
                        <div className="flex items-center gap-1.5 whitespace-nowrap">
                          <Clock className="h-3 w-3 text-muted-foreground" />
                          <span className={cn('text-[12px] tabular-nums', t.isOverdue && 'text-destructive font-medium')}>
                            {new Date(t.dueDate).toLocaleString('en-GB', { day: '2-digit', month: 'short', hour: 'numeric', minute: '2-digit', hour12: true })}
                          </span>
                          {t.isOverdue && <AlertTriangle className="h-3 w-3 text-destructive" />}
                        </div>
                      ) : <span className="text-[11px] text-muted-foreground/60">-</span>}
                    </td>
                    <td className="py-3 px-4">{statusBadge(t.status)}</td>
                    <td className="py-3 px-4" onClick={e => e.stopPropagation()}>
                      <div className="flex items-center gap-1.5">
                        <Button size="sm" variant="outline" onClick={() => navigate(`/tasks/${t.taskId}`)} className="h-7 text-[11px] px-2.5">View Task</Button>
                        <button title="Open in new tab" onClick={() => window.open(`/tasks/${t.taskId}`, '_blank', 'noopener')} className="flex h-7 w-7 items-center justify-center rounded-md border text-muted-foreground hover:text-foreground hover:bg-accent/50"><ExternalLink className="h-3.5 w-3.5" /></button>
                      </div>
                    </td>
                  </tr>
                )
              })}
            </tbody>
          </table>
        </div>

        {/* Pagination footer (same as All Tickets) */}
        <div className="shrink-0 flex flex-col sm:flex-row items-start sm:items-center justify-between gap-2 px-4 sm:px-5 py-3"
          style={{ borderTop: `1px solid ${isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0'}` }}>
          <span className="text-[12px] text-muted-foreground">{totalCount} task{totalCount === 1 ? '' : 's'}</span>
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
                className="rounded-lg p-1.5 text-muted-foreground hover:bg-accent hover:text-foreground transition-colors disabled:opacity-30 disabled:cursor-not-allowed cursor-pointer"><ChevronLeft className="h-4 w-4" /></button>
              <span className="text-[12px] text-muted-foreground px-2 tabular-nums">{page} / {totalPages}</span>
              <button onClick={() => setPage(p => Math.min(totalPages, p + 1))} disabled={page >= totalPages}
                className="rounded-lg p-1.5 text-muted-foreground hover:bg-accent hover:text-foreground transition-colors disabled:opacity-30 disabled:cursor-not-allowed cursor-pointer"><ChevronRight className="h-4 w-4" /></button>
            </div>
          </div>
        </div>
      </Card>
    </div>
  )
}
