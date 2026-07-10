import { type ReactNode } from 'react'
import { SlidersHorizontal, ChevronDown, ChevronUp, X, Search } from 'lucide-react'
import { Card } from '@/components/ui/card'
import { Input } from '@/components/ui/input'
import { cn } from '@/lib/utils'

// One active filter, rendered as a dismissible pill under the search row.
export interface FilterPill {
  label: string
  onClear: () => void
}

interface FilterPanelProps {
  search: string
  onSearchChange: (v: string) => void
  searchPlaceholder?: string
  open: boolean
  onToggle: () => void
  /** The multi-selects. Laid out in a wrapping row inside the collapsible panel. */
  children: ReactNode
  pills: FilterPill[]
  onResetAll: () => void
  /** Extra controls on the header row, right of the search box (e.g. Export). */
  actions?: ReactNode
  /** Rendered inside the open panel, below the selects (e.g. date presets). */
  footer?: ReactNode
}

// Shared shell for the admin list pages, matching the All Tickets pattern:
// search + a Filters toggle, a collapsible panel of multi-selects, and the active
// filters echoed as pills so what is being filtered is visible when the panel is shut.
export function FilterPanel({
  search, onSearchChange, searchPlaceholder = 'Search...',
  open, onToggle, children, pills, onResetAll, actions, footer,
}: FilterPanelProps) {
  return (
    <Card className="p-3" style={{ boxShadow: '0 1px 2px rgba(0,0,0,0.04)' }}>
      <div className="flex items-center gap-2.5 flex-wrap">
        <div className="relative flex-1 min-w-[220px]">
          <Search className="absolute left-3.5 top-1/2 -translate-y-1/2 h-4 w-4 text-muted-foreground/40" />
          <Input
            placeholder={searchPlaceholder}
            value={search}
            onChange={e => onSearchChange(e.target.value)}
            className="pl-10 h-9 text-[13px] rounded-lg shadow-sm"
          />
        </div>
        <button
          onClick={onToggle}
          aria-expanded={open}
          className={cn(
            'flex items-center gap-1.5 h-9 px-3 rounded-lg border text-[12px] font-medium transition-colors cursor-pointer',
            open || pills.length > 0
              ? 'border-input bg-accent/40 text-foreground'
              : 'border-input text-muted-foreground hover:text-foreground hover:bg-accent/40',
          )}
        >
          <SlidersHorizontal className="h-3.5 w-3.5" />
          Filters
          {pills.length > 0 && (
            <span className="ml-0.5 rounded-full bg-foreground px-1.5 text-[10px] font-semibold leading-4 text-background tabular-nums">
              {pills.length}
            </span>
          )}
          {open ? <ChevronUp className="h-3.5 w-3.5" /> : <ChevronDown className="h-3.5 w-3.5" />}
        </button>
        {actions}
      </div>

      {open && (
        <div className="mt-3 flex items-center gap-2.5 flex-wrap">
          {children}
        </div>
      )}
      {open && footer}

      {pills.length > 0 && (
        <div className="mt-3 flex items-center gap-1.5 flex-wrap">
          {pills.map(p => (
            <span
              key={p.label}
              className="inline-flex items-center gap-1 rounded-full bg-muted px-2.5 py-1 text-[11px] font-medium text-muted-foreground"
            >
              {p.label}
              <button onClick={p.onClear} aria-label={`Clear ${p.label}`} className="cursor-pointer hover:text-foreground">
                <X className="h-3 w-3" />
              </button>
            </span>
          ))}
          <button onClick={onResetAll} className="ml-1 text-[11px] font-medium text-destructive hover:underline cursor-pointer">
            Reset All
          </button>
        </div>
      )}
    </Card>
  )
}
