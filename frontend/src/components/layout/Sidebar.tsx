import { NavLink } from 'react-router'
import {
  LayoutDashboard,
  Ticket,
  Plus,
  Clock,
  Users,
  ChevronLeft,
  ChevronRight,
  X,
  LogOut,
  BarChart3,
  Building2,
  ListChecks,
} from 'lucide-react'
import { cn } from '@/lib/utils'
import { useAuth } from '@/context/AuthContext'

interface SidebarProps {
  collapsed: boolean
  onToggle: () => void
  mobileOpen?: boolean
  onMobileClose?: () => void
}

const navItems: { to: string; icon: typeof LayoutDashboard; label: string; end: boolean; perm: string | null }[] = [
  { to: '/dashboard', icon: LayoutDashboard, label: 'Dashboard', end: false, perm: null },
  { to: '/tickets', icon: Ticket, label: 'All Tickets', end: true, perm: null },
  { to: '/my-tasks', icon: ListChecks, label: 'My Tasks', end: false, perm: null },
  { to: '/tickets/create', icon: Plus, label: 'Create Ticket', end: false, perm: 'tickets.create' },
  { to: '/reports', icon: BarChart3, label: 'Reports', end: false, perm: null },
  { to: '/sla', icon: Clock, label: 'SLA Management', end: false, perm: 'sla.view' },
]

// The filter (`isAdmin || perms.some(hasPermission)`) treats `perms: null` as
// always-visible, so we use a sentinel permission key for admin-only entries.
// Admin short-circuits on the role check; nobody else has the key, so the
// link stays hidden. The route itself is still AdminRoute-gated server-side
// via [Authorize(Roles="Admin")].
const adminItems: { to: string; icon: typeof Users; label: string; perms: string[] | null }[] = [
  { to: '/users',                 icon: Users,     label: 'Users & Roles',  perms: ['users.view', 'roles.view'] },
  { to: '/admin/business-units',  icon: Building2, label: 'Business Units', perms: ['admin.business_units.manage'] },
]

export function Sidebar({ collapsed, onToggle, mobileOpen, onMobileClose }: SidebarProps) {
  const { user, hasPermission } = useAuth()
  const isAdmin = user?.role === 'Admin'

  const visibleNavItems = navItems.filter(item => !item.perm || isAdmin || hasPermission(item.perm))
  const visibleAdminItems = adminItems.filter(item => !item.perms || isAdmin || item.perms.some(p => hasPermission(p)))

  const handleNavClick = () => {
    if (onMobileClose) onMobileClose()
  }

  return (
    <aside
      className={cn(
        'fixed left-0 top-0 z-50 h-screen border-r bg-sidebar text-sidebar-foreground transition-all duration-300 flex flex-col',
        // Desktop
        'hidden lg:block',
        collapsed ? 'lg:w-16' : 'lg:w-64',
        // Mobile - show/hide based on mobileOpen
        mobileOpen && '!block w-64',
      )}
    >
      {/* Logo */}
      <div className="flex h-16 items-center justify-between border-b border-sidebar-border px-4 shrink-0">
        {(!collapsed || mobileOpen) && (
          <div className="flex items-center gap-2.5">
            <img src="/logo-icon.svg" alt="" className="h-10 w-10" style={{ filter: 'brightness(0) saturate(100%) invert(30%) sepia(95%) saturate(1500%) hue-rotate(120deg) brightness(95%)' }} />
            <div className="flex flex-col">
              <span className="text-[13px] font-normal text-sidebar-foreground leading-tight" style={{ fontFamily: "'Lora', serif", letterSpacing: '0.01em' }}>Ali & Sons</span>
              <span className="text-[10px] font-medium uppercase tracking-[0.2em]" style={{ color: 'rgba(212,175,90,0.7)' }}>Finance Ticketing</span>
            </div>
          </div>
        )}
        {collapsed && !mobileOpen && <img src="/logo-icon.svg" alt="" className="h-8 w-8 mx-auto" style={{ filter: 'brightness(0) saturate(100%) invert(30%) sepia(95%) saturate(1500%) hue-rotate(120deg) brightness(95%)' }} />}

        {/* Desktop: collapse toggle, Mobile: close button */}
        <button
          onClick={mobileOpen ? onMobileClose : onToggle}
          className="rounded-md p-1.5 text-sidebar-foreground/40 hover:bg-sidebar-accent hover:text-sidebar-accent-foreground transition-colors hidden lg:block"
        >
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
        <div className={cn('mb-2', (!collapsed || mobileOpen) && 'px-2')}>
          {(!collapsed || mobileOpen) && <p className="text-xs font-semibold uppercase text-muted-foreground tracking-wider">Main</p>}
        </div>
        {visibleNavItems.map(({ to, icon: Icon, label, end }) => (
          <NavLink
            key={to}
            to={to}
            end={end}
            onClick={handleNavClick}
            className={({ isActive }) =>
              cn(
                'group/nav relative flex items-center gap-3 rounded-lg px-3 py-2.5 text-sm font-medium transition-all',
                isActive
                  ? 'bg-sidebar-accent text-sidebar-accent-foreground border-l-2 border-gold'
                  : 'text-sidebar-foreground hover:bg-sidebar-accent hover:text-sidebar-accent-foreground',
                collapsed && !mobileOpen && 'justify-center px-2'
              )
            }
          >
            <Icon className="h-4.5 w-4.5 shrink-0" />
            {(!collapsed || mobileOpen) && <span>{label}</span>}
            {collapsed && !mobileOpen && (
              <span className="pointer-events-none absolute left-full ml-2 rounded-md bg-foreground px-2.5 py-1.5 text-xs font-medium text-background opacity-0 shadow-lg transition-opacity duration-150 group-hover/nav:opacity-100 whitespace-nowrap z-50">
                {label}
              </span>
            )}
          </NavLink>
        ))}

        {visibleAdminItems.length > 0 && (
          <>
            <div className={cn('mb-2 mt-6', (!collapsed || mobileOpen) && 'px-2')}>
              {(!collapsed || mobileOpen) && <p className="text-xs font-semibold uppercase text-muted-foreground tracking-wider">Admin</p>}
              {collapsed && !mobileOpen && <div className="border-t border-sidebar-border my-2" />}
            </div>
            {visibleAdminItems.map(({ to, icon: Icon, label }) => (
              <NavLink
                key={to}
                to={to}
                onClick={handleNavClick}
                className={({ isActive }) =>
                  cn(
                    'group/nav relative flex items-center gap-3 rounded-lg px-3 py-2.5 text-sm font-medium transition-all',
                    isActive
                      ? 'bg-sidebar-accent text-sidebar-accent-foreground border-l-2 border-gold'
                      : 'text-sidebar-foreground hover:bg-sidebar-accent hover:text-sidebar-accent-foreground',
                    collapsed && !mobileOpen && 'justify-center px-2'
                  )
                }
              >
                <Icon className="h-4.5 w-4.5 shrink-0" />
                {(!collapsed || mobileOpen) && <span>{label}</span>}
                {collapsed && !mobileOpen && (
                  <span className="pointer-events-none absolute left-full ml-2 rounded-md bg-foreground px-2.5 py-1.5 text-xs font-medium text-background opacity-0 shadow-lg transition-opacity duration-150 group-hover/nav:opacity-100 whitespace-nowrap z-50">
                    {label}
                  </span>
                )}
              </NavLink>
            ))}
          </>
        )}
      </nav>

      {/* Logout - pinned bottom */}
      <div className="absolute bottom-0 left-0 right-0 p-3 border-t border-sidebar-border bg-sidebar">
        <button
          onClick={() => { localStorage.removeItem('token'); localStorage.removeItem('user'); window.location.href = '/login' }}
          className={cn(
            'flex items-center gap-3 rounded-lg px-3 py-2.5 text-sm font-medium w-full text-sidebar-foreground/60 hover:bg-sidebar-accent hover:text-destructive transition-all',
            collapsed && !mobileOpen && 'justify-center px-2'
          )}
        >
          <LogOut className="h-4.5 w-4.5 shrink-0" />
          {(!collapsed || mobileOpen) && <span>Logout</span>}
        </button>
      </div>
    </aside>
  )
}
