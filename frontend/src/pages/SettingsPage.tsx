import { Card } from '@/components/ui/card'
import { Input } from '@/components/ui/input'
import { Label } from '@/components/ui/label'
import { Badge } from '@/components/ui/badge'
import { useDarkMode } from '@/hooks/useDarkMode'
import { useTheme } from '@/context/ThemeContext'
import { useAuth } from '@/context/AuthContext'
import { Sun, Moon, Monitor, Mail, Globe, Shield } from 'lucide-react'
import { cn } from '@/lib/utils'
import { getConfig } from '@/config'

export function SettingsPage() {
  const { theme, setTheme } = useTheme()
  const { user } = useAuth()
  const isDark = useDarkMode()

  const themeOptions = [
    { value: 'light' as const, icon: Sun, label: 'Light' },
    { value: 'dark' as const, icon: Moon, label: 'Dark' },
    { value: 'system' as const, icon: Monitor, label: 'System' },
  ]

  return (
    <div className="max-w-3xl mx-auto space-y-5">
      <div>
        <h1 className="text-[22px] font-semibold text-foreground tracking-tight">Settings</h1>
        <p className="text-[13px] text-muted-foreground mt-0.5">Manage your preferences</p>
      </div>

      {/* Appearance */}
      <Card className="p-5">
        <h3 className="text-[14px] font-semibold text-foreground mb-4 flex items-center gap-2">
          <Sun className="h-4 w-4 text-muted-foreground" /> Appearance
        </h3>
        <div className="flex items-center gap-2">
          {themeOptions.map(opt => (
            <button
              key={opt.value}
              onClick={() => setTheme(opt.value)}
              className={cn(
                'flex items-center gap-2 px-4 py-2.5 rounded-lg border text-[13px] font-medium transition-all cursor-pointer',
                theme === opt.value
                  ? 'border-gold bg-gold/5 text-foreground shadow-sm'
                  : 'border-border text-muted-foreground hover:text-foreground hover:border-border/80'
              )}
            >
              <opt.icon className="h-4 w-4" />
              {opt.label}
            </button>
          ))}
        </div>
      </Card>

      {/* Profile */}
      <Card className="p-5">
        <h3 className="text-[14px] font-semibold text-foreground mb-4 flex items-center gap-2">
          <Shield className="h-4 w-4 text-muted-foreground" /> Profile
        </h3>
        <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
          <div>
            <Label>Full Name</Label>
            <Input value={user?.fullName || ''} disabled />
          </div>
          <div>
            <Label>Email</Label>
            <Input value={user?.email || ''} disabled />
          </div>
          <div>
            <Label>Role</Label>
            <div className="mt-1.5"><Badge variant="info">{user?.role}</Badge></div>
          </div>
          <div>
            <Label>User ID</Label>
            <Input value={user?.userId || ''} disabled />
          </div>
        </div>
      </Card>

      {/* Email Notifications */}
      <Card className="p-5">
        <h3 className="text-[14px] font-semibold text-foreground mb-4 flex items-center gap-2">
          <Mail className="h-4 w-4 text-muted-foreground" /> Notifications
        </h3>
        <div className="space-y-3">
          {[
            { label: 'Ticket assigned to me', desc: 'Get notified when a ticket is assigned to you', on: true },
            { label: 'Status changes', desc: 'Get notified when ticket status changes', on: true },
            { label: 'Overdue alerts', desc: 'Get notified when tickets are past due', on: false },
          ].map(n => (
            <div key={n.label} className="flex items-center justify-between rounded-lg border p-3" style={{ background: isDark ? 'rgba(255,255,255,0.02)' : '#FAFBFC' }}>
              <div>
                <p className="text-[13px] font-medium text-foreground">{n.label}</p>
                <p className="text-[11px] text-muted-foreground">{n.desc}</p>
              </div>
              <div className={cn('w-9 h-5 rounded-full relative cursor-pointer transition-colors', n.on ? 'bg-success' : 'bg-muted-foreground/30')}>
                <div className={cn('absolute top-0.5 w-4 h-4 rounded-full bg-white shadow transition-transform', n.on ? 'translate-x-4' : 'translate-x-0.5')} />
              </div>
            </div>
          ))}
        </div>
      </Card>

      {/* System Info */}
      <Card className="p-5">
        <h3 className="text-[14px] font-semibold text-foreground mb-4 flex items-center gap-2">
          <Globe className="h-4 w-4 text-muted-foreground" /> System
        </h3>
        <div className="space-y-2">
          {[
            { label: 'Application', value: getConfig().appName },
            { label: 'Version', value: '2.0.0' },
            { label: 'Environment', value: import.meta.env.DEV ? 'Development' : 'Production' },
            { label: 'API', value: getConfig().apiBaseUrl },
            { label: 'Theme', value: theme },
          ].map(i => (
            <div key={i.label} className="flex justify-between text-[12px] py-1.5">
              <span className="text-muted-foreground">{i.label}</span>
              <span className="text-foreground font-medium font-mono">{i.value}</span>
            </div>
          ))}
        </div>
      </Card>
    </div>
  )
}
