import { useState, useEffect } from 'react'
import { Link, useLocation } from 'react-router'
import {
  LayoutDashboard,
  Ticket,
  Inbox,
  UserCheck,
  FileText,
  Plus,
  Settings,
  Users,
  ChevronLeft,
  ChevronRight,
  ChevronDown,
  X,
  LogOut,
  BarChart3,
  ListChecks,
  ClipboardCheck,
  ShieldCheck,
  Archive,
  Layers,
  Stamp,
} from 'lucide-react'
import { cn } from '@/lib/utils'
import { useAuth } from '@/context/AuthContext'
import { api } from '@/services/api'

interface SidebarProps {
  collapsed: boolean
  onToggle: () => void
  mobileOpen?: boolean
  onMobileClose?: () => void
}

type Leaf = {
  to: string
  icon: typeof LayoutDashboard
  label: string
  perm?: string | null
  // Custom active test (for query-param views that NavLink can't match on its own).
  match?: (loc: { pathname: string; search: string }) => boolean
  // Which "my counts" badge (if any) to show on this leaf.
  badgeKey?: 'tickets' | 'tasks' | 'unassigned' | 'approvals' | 'allTasks' | 'allApprovals'
  // Admin-only entry (org-wide views). Hidden for every non-Admin role.
  adminOnly?: boolean
}
type Group = { id: string; label: string; icon: typeof LayoutDashboard; perm?: string | null; children: Leaf[] }
type Entry = Leaf | Group
const isGroup = (e: Entry): e is Group => (e as Group).children !== undefined

// Built from the current user (so "mine" links carry the user id).
function buildNav(userId?: number): Entry[] {
  const me = userId ?? 0
  const hasParam = (s: string, k: string) => new URLSearchParams(s).has(k)
  return [
    { to: '/dashboard', icon: LayoutDashboard, label: 'Dashboard', perm: 'dashboard.view' },
    {
      id: 'tickets', label: 'Tickets', icon: Ticket, children: [
        { to: '/tickets', icon: Inbox, label: 'All Tickets', perm: 'tickets.view_all', match: l => l.pathname === '/tickets' && !hasParam(l.search, 'assignedToMe') && !hasParam(l.search, 'technicianId') && !hasParam(l.search, 'createdById') },
        { to: `/tickets?assignedToMe=true`, icon: UserCheck, label: 'Assigned to Me', perm: 'tickets.view_all', badgeKey: 'tickets', match: l => l.pathname === '/tickets' && hasParam(l.search, 'assignedToMe') },
        { to: `/tickets?createdById=${me}`, icon: FileText, label: 'Created by Me', match: l => l.pathname === '/tickets' && hasParam(l.search, 'createdById') },
        { to: '/unassigned', icon: Inbox, label: 'Unassigned', perm: 'tickets.triage', badgeKey: 'unassigned', match: l => l.pathname === '/unassigned' },
        { to: '/archive', icon: Archive, label: 'Archive', perm: 'tickets.archive', match: l => l.pathname === '/archive' },
        { to: '/tickets/create', icon: Plus, label: 'Create Ticket', perm: 'tickets.create' },
      ],
    },
    {
      id: 'tasks', label: 'Tasks & Approvals', icon: ListChecks, children: [
        // Org-wide (admin-only) sits above its personal counterpart, so each pair reads
        // "everything, then mine". Every leaf gets its own icon | no duplicates.
        { to: '/all-tasks', icon: Layers, label: 'All Tasks', adminOnly: true, badgeKey: 'allTasks' },
        { to: '/my-tasks', icon: ListChecks, label: 'My Assigned Tasks', perm: 'tasks.view', badgeKey: 'tasks' },
        { to: '/all-approvals', icon: Stamp, label: 'All Approvals', adminOnly: true, badgeKey: 'allApprovals' },
        { to: '/my-approvals', icon: ClipboardCheck, label: 'My Approvals', perm: 'tasks.view', badgeKey: 'approvals' },
      ],
    },
    { to: '/reports', icon: BarChart3, label: 'Reports', perm: 'reports.view' },
    {
      id: 'admin', label: 'Administration', icon: ShieldCheck, children: [
        { to: '/sla', icon: Settings, label: 'Settings', perm: 'sla.view' },
        { to: '/users', icon: Users, label: 'Users & Roles', perm: 'users.view' },
        // Business Units now lives as a tab inside Settings (/sla).
      ],
    },
  ]
}

export function Sidebar({ collapsed, onToggle, mobileOpen, onMobileClose }: SidebarProps) {
  const { user, hasPermission } = useAuth()
  const isAdmin = user?.role === 'Admin'
  const loc = useLocation()
  const showLabels = !collapsed || mobileOpen

  // Badge counts (open tickets + open tasks assigned to me). Fetched once on mount and
  // refreshed on navigation so the numbers stay roughly current without polling.
  // `tasks`/`approvals` are the CURRENT user's own counts; `allTasks`/`allApprovals` are
  // the org-wide totals (returned as 0 for non-admins) for the admin-only views.
  const [counts, setCounts] = useState<{ tickets: number; tasks: number; unassigned: number; approvals: number; allTasks: number; allApprovals: number }>(
    { tickets: 0, tasks: 0, unassigned: 0, approvals: 0, allTasks: 0, allApprovals: 0 })
  useEffect(() => {
    let cancelled = false
    api.get<{ data?: { assignedTickets: number; assignedTasks: number; unassigned: number; pendingApprovals: number; allOpenTasks: number; allPendingApprovals: number } }>('/workorders/my-counts')
      .then(res => { if (!cancelled && res.data) setCounts({
        tickets: res.data.assignedTickets ?? 0, tasks: res.data.assignedTasks ?? 0,
        unassigned: res.data.unassigned ?? 0, approvals: res.data.pendingApprovals ?? 0,
        allTasks: res.data.allOpenTasks ?? 0, allApprovals: res.data.allPendingApprovals ?? 0,
      }) })
      .catch(() => { /* badge is best-effort */ })
    return () => { cancelled = true }
  }, [loc.pathname])

  // adminOnly entries are hidden from every non-Admin, regardless of permissions.
  const canSee = (leaf: Leaf) => (leaf.adminOnly ? isAdmin : (!leaf.perm || isAdmin || hasPermission(leaf.perm)))
  const nav = buildNav(user?.userId)
    .map(e => isGroup(e) ? { ...e, children: e.children.filter(canSee) } : e)
    .filter(e => isGroup(e) ? e.children.length > 0 : canSee(e as Leaf)) as Entry[]

  const isLeafActive = (leaf: Leaf) =>
    leaf.match ? leaf.match({ pathname: loc.pathname, search: loc.search })
      : loc.pathname === leaf.to.split('?')[0]

  const groupActive = (g: Group) => g.children.some(isLeafActive)
  // Multiple groups can be expanded at once (e.g. Tickets AND Tasks together).
  // Seed from any group holding the active route + whatever was saved last; keep the
  // active group open on navigation. Persist the open set across reloads.
  const [openIds, setOpenIds] = useState<Set<string>>(() => {
    const ids = new Set<string>()
    nav.forEach(e => { if (isGroup(e) && (e as Group).children.some(isLeafActive)) ids.add((e as Group).id) })
    try {
      const saved = JSON.parse(localStorage.getItem('sidebarOpenGroups') || '[]')
      if (Array.isArray(saved)) saved.forEach((s: string) => ids.add(s))
    } catch { /* ignore */ }
    if (ids.size === 0) ids.add('tickets')
    return ids
  })
  const toggleGroup = (id: string) => setOpenIds(prev => {
    const next = new Set(prev)
    if (next.has(id)) next.delete(id); else next.add(id)
    try { localStorage.setItem('sidebarOpenGroups', JSON.stringify([...next])) } catch { /* ignore */ }
    return next
  })
  // Keep the active route's group open as you navigate (don't collapse the others).
  useEffect(() => {
    const active = (nav.find(e => isGroup(e) && groupActive(e as Group)) as Group | undefined)?.id
    if (active) setOpenIds(prev => prev.has(active) ? prev : new Set(prev).add(active))
  }, [loc.pathname, loc.search]) // eslint-disable-line react-hooks/exhaustive-deps

  const handleNavClick = () => { if (onMobileClose) onMobileClose() }

  const leafClasses = (active: boolean, sub: boolean) => cn(
    'group/nav relative flex items-center gap-2.5 rounded-lg text-sm font-medium transition-all',
    sub ? 'pl-8 pr-2.5 py-2 text-[13px]' : 'px-3 py-2.5',
    active ? 'bg-sidebar-accent text-sidebar-accent-foreground border-l-2 border-gold'
      : 'text-sidebar-foreground hover:bg-sidebar-accent hover:text-sidebar-accent-foreground',
    !showLabels && 'justify-center px-2',
  )
  const Tip = ({ label }: { label: string }) => (
    <span className="pointer-events-none absolute left-full ml-2 rounded-md bg-foreground px-2.5 py-1.5 text-xs font-medium text-background opacity-0 shadow-lg transition-opacity duration-150 group-hover/nav:opacity-100 whitespace-nowrap z-50">{label}</span>
  )

  // Leaf rendered as a link (Link for query-param routes, NavLink otherwise).
  const renderLeaf = (leaf: Leaf, sub: boolean) => {
    const active = isLeafActive(leaf)
    const Icon = leaf.icon
    const count = leaf.badgeKey ? counts[leaf.badgeKey] : 0
    // Always show the count on a badge leaf (incl. 0, dimmed) so it's visibly "working".
    const badge = leaf.badgeKey ? (count > 99 ? '99+' : String(count)) : null
    return (
      <Link key={leaf.label} to={leaf.to} onClick={handleNavClick} className={leafClasses(active, sub)}>
        <Icon className="h-4.5 w-4.5 shrink-0" />
        {showLabels && <span className="flex-1 min-w-0 truncate">{leaf.label}</span>}
        {showLabels && badge && (
          <span className={cn(
            'ml-auto shrink-0 min-w-[20px] rounded-full px-1.5 py-0.5 text-center text-[10px] font-semibold leading-none',
            active ? 'bg-gold text-sidebar' : 'bg-sidebar-accent text-sidebar-foreground',
            count === 0 && 'opacity-40',
          )}>{badge}</span>
        )}
        {!showLabels && badge && count > 0 && (
          <span className="absolute -right-0.5 -top-0.5 min-w-[15px] rounded-full bg-gold px-1 text-center text-[9px] font-semibold leading-tight text-sidebar">{badge}</span>
        )}
        {!showLabels && <Tip label={leaf.label} />}
      </Link>
    )
  }

  // Collapsed (icon rail): flatten everything to icons + tooltips.
  const flatLeaves = nav.flatMap(e => isGroup(e) ? e.children : [e as Leaf])

  return (
    <aside
      className={cn(
        'fixed left-0 top-0 z-50 h-screen border-r bg-sidebar text-sidebar-foreground transition-all duration-300 flex flex-col',
        'hidden lg:block',
        collapsed ? 'lg:w-16' : 'lg:w-64',
        mobileOpen && '!block w-64',
      )}
    >
      {/* Logo */}
      <div className="flex h-16 items-center justify-between border-b border-sidebar-border px-4 shrink-0">
        {showLabels && (
          <div className="flex items-center gap-2.5">
            <img src="/logo-icon.svg" alt="" className="h-10 w-10" style={{ filter: 'brightness(0) invert(1)' }} />
            <div className="flex flex-col">
              <span className="text-[13px] font-normal text-sidebar-foreground leading-tight" style={{ fontFamily: "'Lora', serif", letterSpacing: '0.01em' }}>Ali & Sons</span>
              <span className="text-[10px] font-medium uppercase tracking-[0.2em]" style={{ color: 'rgba(212,175,90,0.7)' }}>Finance Ticketing</span>
            </div>
          </div>
        )}
        {!showLabels && <img src="/logo-icon.svg" alt="" className="h-8 w-8 mx-auto" style={{ filter: 'brightness(0) invert(1)' }} />}
        <button onClick={mobileOpen ? onMobileClose : onToggle} className="rounded-md p-1.5 text-sidebar-foreground/40 hover:bg-sidebar-accent hover:text-sidebar-accent-foreground transition-colors hidden lg:block">
          {collapsed ? <ChevronRight className="h-4 w-4" /> : <ChevronLeft className="h-4 w-4" />}
        </button>
        {mobileOpen && (
          <button onClick={onMobileClose} className="rounded-md p-1.5 text-sidebar-foreground/40 hover:bg-sidebar-accent hover:text-sidebar-accent-foreground transition-colors lg:hidden">
            <X className="h-4 w-4" />
          </button>
        )}
      </div>

      {/* Navigation */}
      <nav className={cn('flex-1 space-y-1 p-3 pb-16', collapsed && !mobileOpen ? 'overflow-visible' : 'overflow-y-auto')}>
        {!showLabels
          ? flatLeaves.map(l => renderLeaf(l, false))
          : nav.map(entry => {
            if (!isGroup(entry)) return renderLeaf(entry as Leaf, false)
            const open = openIds.has(entry.id)
            const GIcon = entry.icon
            return (
              <div key={entry.id} className="space-y-1">
                <button
                  onClick={() => toggleGroup(entry.id)}
                  className={cn(
                    'flex w-full items-center gap-3 rounded-lg px-3 py-2.5 text-[11px] font-semibold uppercase tracking-wider transition-all',
                    groupActive(entry) ? 'text-gold' : 'text-muted-foreground hover:text-sidebar-foreground',
                  )}
                >
                  <GIcon className="h-4 w-4 shrink-0" />
                  <span className="flex-1 text-left">{entry.label}</span>
                  <ChevronDown className={cn('h-3.5 w-3.5 transition-transform duration-200', open ? '' : '-rotate-90')} />
                </button>
                {open && <div className="space-y-0.5">{entry.children.map(c => renderLeaf(c, true))}</div>}
              </div>
            )
          })}
      </nav>

      {/* Logout */}
      <div className="absolute bottom-0 left-0 right-0 p-3 border-t border-sidebar-border bg-sidebar">
        <button
          onClick={() => { localStorage.removeItem('token'); localStorage.removeItem('user'); window.location.href = '/login' }}
          className={cn('flex items-center gap-3 rounded-lg px-3 py-2.5 text-sm font-medium w-full text-sidebar-foreground/60 hover:bg-sidebar-accent hover:text-destructive transition-all', !showLabels && 'justify-center px-2')}
        >
          <LogOut className="h-4.5 w-4.5 shrink-0" />
          {showLabels && <span>Logout</span>}
        </button>
      </div>
    </aside>
  )
}
