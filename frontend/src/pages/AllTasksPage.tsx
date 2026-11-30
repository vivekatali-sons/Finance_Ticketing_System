import { useEffect, useMemo, useState } from 'react'
import { useNavigate } from 'react-router'
import { CheckCircle2, Circle, Clock, AlertTriangle, ListChecks, ChevronLeft, ChevronRight, Hourglass, ExternalLink, Users, X, Download } from 'lucide-react'
import { Card } from '@/components/ui/card'
import { Badge } from '@/components/ui/badge'
import { Button } from '@/components/ui/button'
import { MultiSelect } from '@/components/ui/multi-select'
import { FilterPanel, type FilterPill } from '@/components/FilterPanel'
import { api, downloadAuthenticated } from '@/services/api'
import { NAME_SEP } from '@/services/ticketService'
import { cn, formatTicketId } from '@/lib/utils'
import { useDarkMode } from '@/hooks/useDarkMode'
import { useToast } from '@/components/ui/toast'
import { taskService } from '@/services/taskService'
import type { FinanceTask, AssignableUser } from '@/services/taskService'
import { BulkReassignModal } from '@/components/BulkReassignModal'

// ADMIN-only: every task across the org, with WHO each task is currently assigned to,
// plus multi-select + bulk reassign. The personal "My Tasks" page stays personal.

// Status + Assignee are SERVER-side filters (this list is paged, so filtering client-side
// would only ever filter the current page). Both go to the SP as a CSV.
const STATUS_OPTIONS = ['In Progress', 'On Hold', 'Awaiting Approval', 'Completed', 'Cancelled']
  .map(s => ({ value: s, label: s }))

export function AllTasksPage() {
  const [tasks, setTasks] = useState<FinanceTask[]>([])
  const [search, setSearch] = useState('')
  const [debouncedSearch, setDebouncedSearch] = useState('')
  const [statuses, setStatuses] = useState<(string | number)[]>(['In Progress'])
  const [assignees, setAssignees] = useState<(string | number)[]>([])
  const [buIds, setBuIds] = useState<(string | number)[]>([])
  const [sectionIds, setSectionIds] = useState<(string | number)[]>([])
  const [categoryNames, setCategoryNames] = useState<(string | number)[]>([])
  const [subCategoryNames, setSubCategoryNames] = useState<(string | number)[]>([])
  const [users, setUsers] = useState<AssignableUser[]>([])
  const [buOptions, setBuOptions] = useState<{ value: number; label: string }[]>([])
  const [sectionOptions, setSectionOptions] = useState<{ value: number; label: string }[]>([])
  const [taxOptions, setTaxOptions] = useState<{ categoryNames: string[]; subCategoryNames: string[] }>({ categoryNames: [], subCategoryNames: [] })
  const [showFilters, setShowFilters] = useState(false)
  const [page, setPage] = useState(1)
  const [pageSize, setPageSize] = useState(20)
  const [totalCount, setTotalCount] = useState(0)
  const [loading, setLoading] = useState(false)
  const [selected, setSelected] = useState<Set<number>>(new Set())
  const [showBulk, setShowBulk] = useState(false)
  const [reloadKey, setReloadKey] = useState(0)
  const isDark = useDarkMode()
  const navigate = useNavigate()
  const toast = useToast()

  const totalPages = Math.ceil(totalCount / pageSize) || 1
  const statusCsv = statuses.join(',')
  const assigneeCsv = assignees.join(',')
  const buCsv = buIds.join(',')
  const sectionCsv = sectionIds.join(',')
  // Names join on the unit separator, matching STRING_SPLIT(..., CHAR(31)) in the SP.
  const categoryCsv = categoryNames.join(NAME_SEP)
  const subCategoryCsv = subCategoryNames.join(NAME_SEP)
  const resetAll = () => { setStatuses([]); setAssignees([]); setBuIds([]); setSectionIds([]); setCategoryNames([]); setSubCategoryNames([]); setSearch(''); setPage(1) }

  // Server-side export: same filters as the list, ALL matching rows as CSV (not just the page).
  const [exporting, setExporting] = useState(false)
  const handleExport = async () => {
    setExporting(true)
    try {
      const q = new URLSearchParams()
      if (statusCsv) q.append('status', statusCsv)
      if (assigneeCsv) q.append('assigneeUserIds', assigneeCsv)
      if (buCsv) q.append('buIds', buCsv)
      if (sectionCsv) q.append('sectionIds', sectionCsv)
      if (categoryCsv) q.append('categoryNames', categoryCsv)
      if (subCategoryCsv) q.append('subCategoryNames', subCategoryCsv)
      if (debouncedSearch) q.append('search', debouncedSearch)
      await downloadAuthenticated(`/tasks/export?${q.toString()}`, `tasks_${new Date().toISOString().split('T')[0]}.csv`)
    } catch { toast.error('Export failed') }
    finally { setExporting(false) }
  }

  const pills: FilterPill[] = []
  if (statuses.length)         pills.push({ label: `Status: ${statuses.join(', ')}`, onClear: () => { setStatuses([]); setPage(1) } })
  if (assignees.length)        pills.push({ label: `Assignee: ${assignees.length} selected`, onClear: () => { setAssignees([]); setPage(1) } })
  if (buIds.length)            pills.push({ label: `Business Unit: ${buIds.length} selected`, onClear: () => { setBuIds([]); setPage(1) } })
  if (sectionIds.length)       pills.push({ label: `Section: ${sectionIds.length} selected`, onClear: () => { setSectionIds([]); setPage(1) } })
  if (categoryNames.length)    pills.push({ label: `Category: ${categoryNames.join(', ')}`, onClear: () => { setCategoryNames([]); setPage(1) } })
  if (subCategoryNames.length) pills.push({ label: `Sub-Category: ${subCategoryNames.length === 1 ? subCategoryNames[0] : `${subCategoryNames.length} selected`}`, onClear: () => { setSubCategoryNames([]); setPage(1) } })

  const userOptions = useMemo(
    () => users.map(u => ({ value: u.userId, label: u.fullName })),
    [users],
  )

  useEffect(() => {
    taskService.assignableUsers()
      .then(res => setUsers(res.data || []))
      .catch(() => { /* filter degrades to status-only */ })
  }, [])

  // Every option list is fetched whole, never derived from the loaded page: this list is
  // server-side paged, so page-derived options would only ever offer the rows on screen.
  useEffect(() => {
    if (!showFilters || taxOptions.categoryNames.length > 0) return
    api.get<any>('/lookup/task-filters')
      .then(res => { const d = res.data || res; if (d) setTaxOptions({ categoryNames: d.categoryNames || [], subCategoryNames: d.subCategoryNames || [] }) })
      .catch(() => {})
    api.get<any>('/lookup/business-units')
      .then(res => { const l = res.data || res; if (Array.isArray(l)) setBuOptions(l.map((b: any) => {
        const code = b.description || b.buCode || b.code
        const name = b.name ?? b.businessUnitName
        return { value: b.id ?? b.businessUnitId, label: code ? `${code} | ${name}` : name }
      })) })
      .catch(() => {})
    api.get<any>('/lookup/finance/sections')
      .then(res => { const l = res.data || res; if (Array.isArray(l)) setSectionOptions(l.map((x: any) => ({ value: x.sectionId ?? x.id, label: x.code ? `${x.code} | ${x.name}` : x.name }))) })
      .catch(() => {})
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [showFilters])

  useEffect(() => {
    const id = setTimeout(() => { setDebouncedSearch(search); setPage(1) }, 300)
    return () => clearTimeout(id)
  }, [search])

  // Selection is per-page: clear it whenever the visible set changes.
  useEffect(() => { setSelected(new Set()) }, [statusCsv, assigneeCsv, buCsv, sectionCsv, categoryCsv, subCategoryCsv, debouncedSearch, page, pageSize, reloadKey])

  useEffect(() => {
    setLoading(true)
    taskService.all({
      status: statusCsv || undefined,
      assigneeUserIds: assigneeCsv || undefined,
      buIds: buCsv || undefined,
      sectionIds: sectionCsv || undefined,
      categoryNames: categoryCsv || undefined,
      subCategoryNames: subCategoryCsv || undefined,
      search: debouncedSearch || undefined,
      page, pageSize,
    })
      .then(res => {
        setTasks(res.data?.items || [])
        setTotalCount(res.data?.totalCount || 0)
      })
      .catch(e => toast.error(e instanceof Error ? e.message : 'Failed to load tasks'))
      .finally(() => setLoading(false))
    /* eslint-disable-next-line react-hooks/exhaustive-deps */
  }, [statusCsv, assigneeCsv, buCsv, sectionCsv, categoryCsv, subCategoryCsv, debouncedSearch, page, pageSize, reloadKey])

  const statusBadge = (s: string) => (
    <Badge variant={s === 'Completed' ? 'success' : s === 'In Progress' ? 'info' : s === 'On Hold' ? 'warning' : s === 'Awaiting Approval' ? 'warning' : s === 'Cancelled' ? 'muted' : 'warning'}>{s}</Badge>
  )

  const allOnPage = tasks.map(t => t.taskId)
  const allChecked = allOnPage.length > 0 && allOnPage.every(id => selected.has(id))
  const toggleAll = () => setSelected(allChecked ? new Set() : new Set(allOnPage))
  const toggleOne = (id: number) => setSelected(prev => { const n = new Set(prev); n.has(id) ? n.delete(id) : n.add(id); return n })

  return (
    <div className="flex flex-col gap-5 min-h-0 h-[calc(100vh-6rem)] sm:h-[calc(100vh-7rem)]">
      <div className="shrink-0 flex items-start justify-between gap-3">
        <div>
          <h1 className="text-[22px] font-semibold text-foreground tracking-tight">All Tasks</h1>
          <p className="text-[13px] text-muted-foreground mt-0.5">Every task across the organisation, and who it is currently assigned to.</p>
        </div>
        <Button variant="outline" size="sm" className="h-9 text-[13px] gap-2 shrink-0" onClick={handleExport} disabled={exporting || totalCount === 0}>
          <Download className="h-3.5 w-3.5" /> {exporting ? 'Exporting…' : 'Export'}
        </Button>
      </div>

      <div className="shrink-0"><FilterPanel
        search={search}
        onSearchChange={setSearch}
        searchPlaceholder="Search by task ID, ticket ID, task, category or item..."
        open={showFilters}
        onToggle={() => setShowFilters(v => !v)}
        pills={pills}
        onResetAll={resetAll}
      >
        <div className="w-[190px]">
          <MultiSelect values={statuses} onChange={v => { setStatuses(v); setPage(1) }} options={STATUS_OPTIONS} placeholder="All Statuses" />
        </div>
        <div className="w-[210px]">
          <MultiSelect values={assignees} onChange={v => { setAssignees(v); setPage(1) }} options={userOptions} placeholder="All Assignees" searchable />
        </div>
        <div className="w-[210px]">
          <MultiSelect values={buIds} onChange={v => { setBuIds(v); setPage(1) }} options={buOptions} placeholder="All Business Units" searchable />
        </div>
        <div className="w-[190px]">
          <MultiSelect values={sectionIds} onChange={v => { setSectionIds(v); setPage(1) }} options={sectionOptions} placeholder="All Sections" searchable />
        </div>
        <div className="w-[190px]">
          <MultiSelect values={categoryNames} onChange={v => { setCategoryNames(v); setPage(1) }} options={taxOptions.categoryNames.map(n => ({ value: n, label: n }))} placeholder="All Categories" searchable />
        </div>
        <div className="w-[220px]">
          <MultiSelect values={subCategoryNames} onChange={v => { setSubCategoryNames(v); setPage(1) }} options={taxOptions.subCategoryNames.map(n => ({ value: n, label: n }))} placeholder="All Sub-Categories" searchable />
        </div>
      </FilterPanel></div>

      <Card className="flex-1 min-h-0 flex flex-col overflow-hidden" style={{ boxShadow: '0 1px 2px rgba(0,0,0,0.04), 0 3px 10px rgba(0,0,0,0.05)' }}>
        <div className="flex-1 min-h-0 overflow-auto">
          <table className="w-full min-w-[1260px]">
            <thead className="sticky top-0 z-10 [&_th]:bg-card">
              <tr style={{ borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0'}` }}>
                <th className="py-2.5 px-4 pl-5 w-10">
                  <input type="checkbox" checked={allChecked} onChange={toggleAll} className="cursor-pointer" aria-label="Select all on page" />
                </th>
                {['#', 'Task ID', 'Ticket', 'Task', 'Business Unit', 'Section', 'Category', 'Sub-Category', 'Assigned To', 'Created', 'Due', 'Status', ''].map(col => (
                  <th key={col || 'a'} className="text-left py-2.5 px-4 text-[10px] font-semibold uppercase text-muted-foreground tracking-wider">{col}</th>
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
                  No tasks {debouncedSearch ? 'match your search' : 'found'}.
                </td></tr>
              ) : tasks.map((t, i) => (
                <tr key={t.taskId}
                  className="transition-colors duration-100 hover:bg-accent/20"
                  style={{ borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.03)' : '#F1F5F9'}`, backgroundColor: selected.has(t.taskId) ? (isDark ? 'rgba(212,175,90,0.08)' : '#FFFBEB') : i % 2 === 1 ? (isDark ? 'rgba(255,255,255,0.01)' : '#FAFBFD') : 'transparent' }}>
                  <td className="py-3 px-4 pl-5" onClick={e => e.stopPropagation()}>
                    <input type="checkbox" checked={selected.has(t.taskId)} onChange={() => toggleOne(t.taskId)} className="cursor-pointer" aria-label={`Select task ${t.taskId}`} />
                  </td>
                  <td className="py-3 px-4 text-[12px] text-muted-foreground/50 tabular-nums">{(page - 1) * pageSize + i + 1}</td>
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
                  <td className="py-3 px-4 text-[12px] text-foreground" title={t.subCategoryName || ''}>{t.subCategoryName || '-'}</td>
                  {/* WHO the task is currently pending on */}
                  <td className="py-3 px-4 text-[12px] font-medium text-foreground whitespace-nowrap">{t.assignedToName || '-'}</td>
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
                      <Button size="sm" variant="outline" onClick={() => navigate(`/tasks/${t.taskId}`)} className="h-7 text-[11px] px-2.5">View</Button>
                      <button title="Open in new tab" onClick={() => window.open(`/tasks/${t.taskId}`, '_blank', 'noopener')} className="flex h-7 w-7 items-center justify-center rounded-md border text-muted-foreground hover:text-foreground hover:bg-accent/50"><ExternalLink className="h-3.5 w-3.5" /></button>
                    </div>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>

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

      {/* Floating bulk bar — mirrors the Unassigned queue's bulk-assign UX */}
      {selected.size > 0 && (
        <div className="fixed bottom-6 left-1/2 -translate-x-1/2 z-40 flex items-center gap-3 rounded-xl border bg-card px-4 py-2.5 shadow-xl">
          <span className="text-[12px] font-medium text-foreground tabular-nums">{selected.size} selected</span>
          <button onClick={() => setSelected(new Set())} className="text-[12px] text-muted-foreground hover:text-foreground flex items-center gap-1"><X className="h-3.5 w-3.5" /> Clear</button>
          <Button size="sm" onClick={() => setShowBulk(true)} className="gap-1.5 h-8 text-[12px]"><Users className="h-3.5 w-3.5" /> Bulk reassign {selected.size}</Button>
        </div>
      )}

      {showBulk && (
        <BulkReassignModal
          mode="task"
          ids={Array.from(selected)}
          onClose={() => setShowBulk(false)}
          onDone={() => { setShowBulk(false); setSelected(new Set()); setReloadKey(k => k + 1) }}
        />
      )}
    </div>
  )
}
