import { useState, useEffect, useRef } from 'react'
import { Bell, Clock, UserPlus, AlertTriangle, CheckCircle2, Inbox } from 'lucide-react'
import { useNavigate } from 'react-router'
import { useAuth } from '@/context/AuthContext'
import { api } from '@/services/api'
type NType = 'overdue' | 'approval' | 'unassigned' | 'assigned' | 'sla_warning'

interface Notification {
  id: string
  type: NType
  title: string
  description: string
  link: string
  time?: string
  priority: number // lower = more important, for sorting
}

function timeAgo(date: string) {
  const diff = Date.now() - new Date(date).getTime()
  const mins = Math.floor(diff / 60000)
  if (mins < 1) return 'just now'
  if (mins < 60) return `${mins}m ago`
  const hrs = Math.floor(mins / 60)
  if (hrs < 24) return `${hrs}h ago`
  const days = Math.floor(hrs / 24)
  return `${days}d ago`
}

function getDismissed(): Set<string> {
  try { return new Set(JSON.parse(localStorage.getItem('dismissed_notifications') || '[]')) } catch { return new Set() }
}
function setDismissed(ids: Set<string>) {
  localStorage.setItem('dismissed_notifications', JSON.stringify([...ids]))
}

export function NotificationBell() {
  const [open, setOpen] = useState(false)
  const [notifications, setNotifications] = useState<Notification[]>([])
  const [dismissed, setDismissedState] = useState<Set<string>>(getDismissed)
  const [loading, setLoading] = useState(false)
  const ref = useRef<HTMLDivElement>(null)
  const navigate = useNavigate()
  const { user } = useAuth()

  const dismiss = (id: string) => {
    const next = new Set(dismissed)
    next.add(id)
    setDismissedState(next)
    setDismissed(next)
  }

  const dismissAll = () => {
    const next = new Set(dismissed)
    notifications.forEach(n => next.add(n.id))
    setDismissedState(next)
    setDismissed(next)
  }

  const fetchNotifications = async () => {
    setLoading(true)
    const items: Notification[] = []
    try {
      // One small server-computed feed of overdue / due-soon active tickets, instead of
      // downloading ~100 full ticket rows (2 calls, ~30 KB) to filter on the client.
      const res = await api.get<any>(`/workorders/alerts${user?.userId ? `?technicianId=${user.userId}` : ''}`)
      const alerts: any[] = res.data || []
      alerts.forEach(t => {
        if (!t.dueDate) return
        if (t.isOverdue) {
          const daysOverdue = Math.max(0, Math.floor((Date.now() - new Date(t.dueDate).getTime()) / 86400000))
          items.push({ id: `overdue-${t.workOrderId}`, type: 'overdue', title: `#${t.workOrderId} overdue by ${daysOverdue}d`, description: t.title, link: `/tickets/${t.workOrderId}`, priority: 1 })
        } else {
          const hoursLeft = Math.max(0, Math.round((new Date(t.dueDate).getTime() - Date.now()) / 3600000))
          items.push({ id: `sla-${t.workOrderId}`, type: 'sla_warning', title: `#${t.workOrderId} due in ${hoursLeft}h`, description: t.title, link: `/tickets/${t.workOrderId}`, priority: 0 })
        }
      })
    } catch { /* ignore */ }

    items.sort((a, b) => a.priority - b.priority)
    setLoading(false)
    setNotifications(items.filter(n => n.type === 'sla_warning' || n.type === 'overdue'))
  }

  // Deferred: the alerts feed loads ONLY when the bell is opened (see the button's onClick),
  // not on every page mount or on a timer — so no /workorders/alerts call on normal navigation.

  useEffect(() => {
    const handler = (e: MouseEvent) => {
      if (ref.current && !ref.current.contains(e.target as Node)) setOpen(false)
    }
    document.addEventListener('mousedown', handler)
    return () => document.removeEventListener('mousedown', handler)
  }, [])

  const visible = notifications.filter(n => !dismissed.has(n.id))
  const count = visible.length

  const iconMap: Record<NType, { icon: typeof Clock; color: string }> = {
    overdue: { icon: Clock, color: '#EF4444' },
    sla_warning: { icon: AlertTriangle, color: '#F59E0B' },
    approval: { icon: CheckCircle2, color: '#F59E0B' },
    unassigned: { icon: Inbox, color: '#8B5CF6' },
    assigned: { icon: UserPlus, color: '#3B82F6' },
  }

  const handleClick = (n: Notification) => {
    dismiss(n.id)
    setOpen(false)
    navigate(n.link)
  }

  return (
    <div className="relative" ref={ref}>
      <button onClick={() => { setOpen(!open); if (!open) fetchNotifications() }}
        className="relative rounded-lg p-2 text-muted-foreground hover:bg-accent/10 transition-colors cursor-pointer">
        <Bell className="h-[18px] w-[18px]" />
        {count > 0 && (
          <span className="absolute -top-0.5 -right-0.5 flex h-4 w-4 items-center justify-center rounded-full bg-destructive text-[9px] font-bold text-destructive-foreground animate-pulse">
            {count > 9 ? '9+' : count}
          </span>
        )}
      </button>

      {open && (
        <div className="absolute right-0 top-full mt-2 w-[380px] bg-card border border-border rounded-xl shadow-xl z-50 overflow-hidden"
          style={{ boxShadow: '0 10px 40px rgba(0,0,0,0.2)' }}>
          <div className="px-4 py-3 border-b border-border flex items-center justify-between">
            <h3 className="text-[14px] font-semibold text-foreground">Notifications</h3>
            {count > 0 && (
              <button onClick={dismissAll} className="text-[11px] text-muted-foreground hover:text-foreground cursor-pointer">
                Mark all as read
              </button>
            )}
          </div>
          <div className="max-h-[400px] overflow-y-auto">
            {loading && visible.length === 0 ? (
              <div className="px-4 py-8 text-center text-[13px] text-muted-foreground">Loading...</div>
            ) : count === 0 ? (
              <div className="px-4 py-10 text-center">
                <Bell className="h-8 w-8 text-muted-foreground/15 mx-auto mb-2" />
                <p className="text-[13px] font-medium text-foreground/80">All caught up</p>
                <p className="text-[11px] text-muted-foreground/60 mt-0.5">No items need your attention right now</p>
              </div>
            ) : (
              visible.map(n => {
                const { icon: Icon, color } = iconMap[n.type]
                return (
                  <div key={n.id} className="flex items-start gap-3 px-4 py-3 hover:bg-accent/10 transition-colors border-b border-border/50 last:border-0">
                    <button className="flex-1 flex gap-3 text-left cursor-pointer" onClick={() => handleClick(n)}>
                      <div className="h-8 w-8 rounded-full flex items-center justify-center shrink-0 mt-0.5"
                        style={{ backgroundColor: `${color}12`, border: `1.5px solid ${color}25` }}>
                        <Icon className="h-3.5 w-3.5" style={{ color }} />
                      </div>
                      <div className="flex-1 min-w-0">
                        <p className="text-[13px] font-medium text-foreground">{n.title}</p>
                        <p className="text-[11px] text-muted-foreground/70 mt-0.5 truncate">{n.description}</p>
                      </div>
                      {n.time && (
                        <span className="text-[10px] text-muted-foreground/50 shrink-0 mt-1">{timeAgo(n.time)}</span>
                      )}
                    </button>
                    <button onClick={e => { e.stopPropagation(); dismiss(n.id) }}
                      className="text-muted-foreground/30 hover:text-muted-foreground cursor-pointer mt-1 shrink-0 p-0.5" title="Dismiss">
                      <span className="text-[14px]">&times;</span>
                    </button>
                  </div>
                )
              })
            )}
          </div>
        </div>
      )}
    </div>
  )
}
