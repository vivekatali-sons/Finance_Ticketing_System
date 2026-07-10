import type { ReactNode } from 'react'
import { ArrowLeft } from 'lucide-react'
import { cn } from '@/lib/utils'
import { useDarkMode } from '@/hooks/useDarkMode'

// Shared hero header for detail pages (tickets, tasks). Dark gradient panel with
// a back button, optional right-side actions, an eyebrow, a title, and a meta row.
export function DetailHeader({ onBack, backLabel, eyebrow, title, actions, children }: {
  onBack: () => void
  backLabel: string
  eyebrow: ReactNode
  title: string
  actions?: ReactNode
  children?: ReactNode
}) {
  const isDark = useDarkMode()
  return (
    <div className={cn(
      'rounded-xl p-6 sm:p-7 mb-6 relative overflow-hidden',
      isDark ? 'bg-slate-900' : 'bg-gradient-to-br from-slate-800 to-slate-900'
    )}>
      <div className="absolute -top-10 -right-10 w-48 h-48 rounded-full bg-blue-500/10" />
      <div className="absolute top-5 right-8 w-28 h-28 rounded-full bg-blue-500/5" />

      <div className="flex justify-between items-center gap-3 mb-5 relative z-10">
        <button onClick={onBack}
          className="flex items-center gap-2 text-white/70 hover:text-white text-[13px] rounded-md border border-white/15 px-3 py-1.5 transition-colors cursor-pointer shrink-0">
          <ArrowLeft className="h-3.5 w-3.5" /> {backLabel}
        </button>
        {actions && <div className="flex items-center gap-2 shrink-0">{actions}</div>}
      </div>

      <div className="relative z-10 mb-4">
        <span className="text-blue-400 text-[13px] font-semibold tracking-wider uppercase flex items-center gap-2 mb-1">{eyebrow}</span>
        <h1 className="text-white text-xl sm:text-2xl font-bold leading-tight max-w-[70%]">{title}</h1>
      </div>

      {children && <div className="flex items-center gap-3 flex-wrap relative z-10">{children}</div>}
    </div>
  )
}
