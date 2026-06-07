import { useEffect, useState } from 'react'
import { useNavigate } from 'react-router'
import { CheckCircle2, Circle, Clock, AlertTriangle, Search, ExternalLink, ListChecks, UserCheck, UserPlus } from 'lucide-react'
import { Card } from '@/components/ui/card'
import { Input } from '@/components/ui/input'
import { Badge } from '@/components/ui/badge'
import { Button } from '@/components/ui/button'
import { cn } from '@/lib/utils'
import { useDarkMode } from '@/hooks/useDarkMode'
import { useToast } from '@/components/ui/toast'
import { taskService } from '@/services/taskService'
import type { FinanceTask } from '@/services/taskService'

// My Tasks page. Two views: tasks assigned TO me, and tasks I created. Each
// view supports a status filter and free-text search across title / parent
// ticket / category / item.
type Tab = 'mine' | 'created'

const STATUS_FILTERS: { key: ''; label: string }[] | { key: string; label: string }[] = [
  { key: '',            label: 'All'         },
  { key: 'Pending',     label: 'Pending'     },
  { key: 'In Progress', label: 'In Progress' },
  { key: 'Completed',   label: 'Completed'   },
  { key: 'Cancelled',   label: 'Cancelled'   },
]

export function MyTasksPage() {
  const [tab, setTab] = useState<Tab>('mine')
  const [tasks, setTasks] = useState<FinanceTask[]>([])
  const [search, setSearch] = useState('')
  const [statusFilter, setStatusFilter] = useState<string>('')
  const [loading, setLoading] = useState(false)
  const isDark = useDarkMode()
  const navigate = useNavigate()
  const toast = useToast()

  const reload = async () => {
    setLoading(true)
    try {
      const fetcher = tab === 'mine' ? taskService.mine : taskService.createdByMe
      const res = await fetcher(statusFilter || undefined)
      if (res.data) setTasks(res.data)
    } catch (e) {
      toast.error(e instanceof Error ? e.message : 'Failed to load tasks')
    } finally {
      setLoading(false)
    }
  }
  useEffect(() => { reload() /* eslint-disable-next-line react-hooks/exhaustive-deps */ }, [tab, statusFilter])

  const filtered = tasks.filter(t =>
    !search ||
    t.title.toLowerCase().includes(search.toLowerCase()) ||
    (t.parentTicketTitle || '').toLowerCase().includes(search.toLowerCase()) ||
    (t.categoryName || '').toLowerCase().includes(search.toLowerCase()) ||
    (t.itemName || '').toLowerCase().includes(search.toLowerCase())
  )

  const updateStatus = async (taskId: number, status: string) => {
    try {
      await taskService.updateStatus(taskId, status)
      toast.success(`Task marked ${status}`)
      reload()
    } catch (e) { toast.error(e instanceof Error ? e.message : 'Failed to update task') }
  }

  // Counts shown next to each tab pill.
  const openCount = tasks.filter(t => t.status === 'Pending' || t.status === 'In Progress').length
  const overdueCount = tasks.filter(t => t.isOverdue).length

  return (
    <div className="space-y-5">
      <div className="flex items-center justify-between flex-wrap gap-3">
        <div>
          <h1 className="text-[22px] font-semibold text-foreground tracking-tight">My Tasks</h1>
          <p className="text-[13px] text-muted-foreground mt-0.5">
            Tasks delegated within Finance tickets. {openCount} open{overdueCount > 0 && `, ${overdueCount} overdue`}.
          </p>
        </div>
      </div>

      {/* Tab switcher */}
      <div className="flex items-center gap-1 rounded-lg p-0.5 w-fit" style={{ background: isDark ? 'rgba(255,255,255,0.05)' : '#F1F5F9' }}>
        {[
          { key: 'mine'    as Tab, label: 'Assigned to me', icon: UserCheck },
          { key: 'created' as Tab, label: 'Created by me',  icon: UserPlus  },
        ].map(t => (
          <button
            key={t.key}
            onClick={() => setTab(t.key)}
            className={cn(
              'flex items-center gap-1.5 px-3 py-1.5 rounded-md text-[12px] font-medium transition-all cursor-pointer',
              tab === t.key ? 'bg-card text-foreground shadow-sm' : 'text-muted-foreground hover:text-foreground'
            )}
          >
            <t.icon className="h-3.5 w-3.5" /> {t.label}
          </button>
        ))}
      </div>

      {/* Search + status filter */}
      <div className="flex items-center gap-3 flex-wrap">
        <div className="relative flex-1 min-w-[200px] max-w-[360px]">
          <Search className="absolute left-3 top-1/2 -translate-y-1/2 h-4 w-4 text-muted-foreground/40" />
          <Input
            placeholder="Search tasks..."
            value={search}
            onChange={e => setSearch(e.target.value)}
            className="pl-9 h-9 text-[13px]"
          />
        </div>
        <div className="flex items-center gap-1.5">
          {STATUS_FILTERS.map(s => (
            <button
              key={s.key || 'all'}
              onClick={() => setStatusFilter(s.key)}
              className={cn(
                'px-2.5 py-1 rounded-full text-[11px] font-medium transition-all cursor-pointer',
                statusFilter === s.key ? 'bg-foreground text-background' : 'bg-muted text-muted-foreground hover:text-foreground'
              )}
            >
              {s.label}
            </button>
          ))}
        </div>
      </div>

      {/* Tasks list */}
      <Card style={{ boxShadow: '0 1px 2px rgba(0,0,0,0.04), 0 3px 10px rgba(0,0,0,0.05)' }}>
        <div className="overflow-x-auto">
          <table className="w-full">
            <thead>
              <tr style={{ borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0'}` }}>
                {['#', 'Task', 'Parent Ticket', 'Category / Item', tab === 'mine' ? 'Created By' : 'Assigned To', 'Due', 'Status', ''].map(col => (
                  <th key={col || 'a'} className="text-left py-2.5 px-4 text-[10px] font-semibold uppercase text-muted-foreground tracking-wider first:pl-5">{col}</th>
                ))}
              </tr>
            </thead>
            <tbody>
              {filtered.map((t, i) => {
                const otherParty = tab === 'mine' ? t.createdByName : t.assignedToName
                return (
                  <tr
                    key={t.taskId}
                    className="transition-colors duration-100 hover:bg-accent/20"
                    style={{ borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.03)' : '#F1F5F9'}`, backgroundColor: i % 2 === 1 ? (isDark ? 'rgba(255,255,255,0.01)' : '#FAFBFD') : 'transparent' }}
                  >
                    <td className="py-3 px-4 pl-5 text-[12px] text-muted-foreground tabular-nums">{i + 1}</td>
                    <td className="py-3 px-4">
                      <div className="flex items-start gap-2">
                        {t.status === 'Completed' ? <CheckCircle2 className="h-3.5 w-3.5 text-success mt-0.5 shrink-0" /> : <Circle className="h-3.5 w-3.5 text-muted-foreground mt-0.5 shrink-0" />}
                        <div>
                          <p className="text-[13px] font-medium text-foreground">{t.title}</p>
                          {t.description && <p className="text-[11px] text-muted-foreground line-clamp-1">{t.description}</p>}
                        </div>
                      </div>
                    </td>
                    <td className="py-3 px-4">
                      <button onClick={() => navigate(`/tickets/${t.parentWorkOrderId}`)} className="flex items-center gap-1 text-[12px] text-info hover:underline cursor-pointer">
                        #{t.parentWorkOrderId} <ExternalLink className="h-2.5 w-2.5" />
                      </button>
                      {t.parentTicketTitle && <p className="text-[11px] text-muted-foreground line-clamp-1 max-w-[200px]">{t.parentTicketTitle}</p>}
                    </td>
                    <td className="py-3 px-4">
                      <p className="text-[12px] text-foreground">{t.categoryName || '-'}</p>
                      <p className="text-[11px] text-muted-foreground">{t.itemName || ''}</p>
                    </td>
                    <td className="py-3 px-4 text-[12px] text-foreground">{otherParty || '-'}</td>
                    <td className="py-3 px-4">
                      {t.dueDate ? (
                        <div className="flex items-center gap-1.5">
                          <Clock className="h-3 w-3 text-muted-foreground" />
                          <span className={cn('text-[12px] tabular-nums', t.isOverdue && 'text-destructive font-medium')}>
                            {new Date(t.dueDate).toLocaleDateString('en-GB', { day: '2-digit', month: 'short' })}
                          </span>
                          {t.isOverdue && <AlertTriangle className="h-3 w-3 text-destructive" />}
                        </div>
                      ) : <span className="text-[11px] text-muted-foreground/60">-</span>}
                      {t.slaText && <p className="text-[10px] text-muted-foreground">{t.slaText}</p>}
                    </td>
                    <td className="py-3 px-4">
                      <Badge variant={t.status === 'Completed' ? 'success' : t.status === 'In Progress' ? 'info' : t.status === 'Cancelled' ? 'muted' : 'warning'}>
                        {t.status}
                      </Badge>
                    </td>
                    <td className="py-3 px-4">
                      {tab === 'mine' && t.status !== 'Completed' && t.status !== 'Cancelled' && (
                        <div className="flex items-center gap-1">
                          {t.status === 'Pending' && (
                            <Button size="sm" variant="outline" onClick={() => updateStatus(t.taskId, 'In Progress')} className="h-7 text-[11px] px-2">
                              Start
                            </Button>
                          )}
                          <Button size="sm" onClick={() => updateStatus(t.taskId, 'Completed')} className="h-7 text-[11px] px-2" style={{ background: 'var(--color-success, #16A34A)', color: 'white' }}>
                            Mark Done
                          </Button>
                        </div>
                      )}
                    </td>
                  </tr>
                )
              })}
              {!loading && filtered.length === 0 && (
                <tr><td colSpan={8} className="py-10 text-center text-[13px] text-muted-foreground">
                  <ListChecks className="h-8 w-8 mx-auto mb-2 text-muted-foreground/40" />
                  No tasks {search ? 'match your search' : tab === 'mine' ? 'assigned to you' : 'created by you'}.
                </td></tr>
              )}
            </tbody>
          </table>
        </div>
        <div className="px-5 py-3 text-[12px] text-muted-foreground" style={{ borderTop: `1px solid ${isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0'}` }}>
          {filtered.length} task{filtered.length === 1 ? '' : 's'}
        </div>
      </Card>
    </div>
  )
}
