import { LogOut, Menu } from 'lucide-react'
import { ThemeToggle } from '@/components/ThemeToggle'
import { NotificationBell } from '@/components/layout/NotificationBell'
import { Avatar } from '@/components/ui/avatar'
import { Button } from '@/components/ui/button'
import { useAuth } from '@/context/AuthContext'
import { cn } from '@/lib/utils'

interface HeaderProps {
  sidebarCollapsed: boolean
  onMobileMenuToggle?: () => void
}

export function Header({ sidebarCollapsed, onMobileMenuToggle }: HeaderProps) {
  const { user, logout } = useAuth()

  return (
    <header
      className={cn(
        'sticky top-0 z-30 flex h-16 items-center justify-between border-b bg-background/80 backdrop-blur-sm px-4 sm:px-6 transition-all duration-300',
        'lg:ml-64',
        sidebarCollapsed && 'lg:ml-16',
        'ml-0'
      )}
    >
      <div className="flex items-center gap-3">
        {/* Mobile menu button */}
        <button onClick={onMobileMenuToggle} className="rounded-lg p-2 text-muted-foreground hover:bg-accent/10 transition-colors lg:hidden cursor-pointer">
          <Menu className="h-5 w-5" />
        </button>
        <div>
          <h2 className="text-sm sm:text-lg font-semibold text-foreground truncate max-w-[200px] sm:max-w-none">
            Welcome back, {user?.fullName?.split(' ')[0] || 'User'}
          </h2>
          <p className="text-xs text-muted-foreground hidden sm:block">
            {new Date().toLocaleDateString('en-US', { weekday: 'long', year: 'numeric', month: 'long', day: 'numeric' })}
          </p>
        </div>
      </div>

      <div className="flex items-center gap-2 sm:gap-3">
        <ThemeToggle />

        <NotificationBell />

        <div className="flex items-center gap-2 pl-2 border-l">
          <Avatar name={user?.fullName || ''} size="sm" />
          <div className="hidden md:block">
            <p className="text-sm font-medium leading-none">{user?.fullName}</p>
            <p className="text-xs text-muted-foreground">{user?.role}</p>
          </div>
        </div>

        <Button variant="ghost" size="icon" onClick={logout} title="Logout">
          <LogOut className="h-4 w-4" />
        </Button>
      </div>
    </header>
  )
}
