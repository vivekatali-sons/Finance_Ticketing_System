import { useEffect, useRef, useState } from 'react'
import { ChevronDown, Search, Check } from 'lucide-react'
import { cn } from '@/lib/utils'

export interface MultiSelectOption {
  value: string | number
  label: string
  keywords?: string
}

interface MultiSelectProps {
  values: (string | number)[]
  onChange: (values: (string | number)[]) => void
  options: MultiSelectOption[]
  placeholder?: string          // shown when nothing selected (e.g. "All Statuses")
  className?: string
  searchable?: boolean          // show a type-to-filter box (default: auto when >8 options)
  disabled?: boolean
}

// Checkbox multi-select dropdown. Selections are server-side filters: the
// caller maps the chosen values to a comma-separated id list for the SP.
export function MultiSelect({
  values, onChange, options, placeholder = 'All', className, searchable, disabled,
}: MultiSelectProps) {
  const [open, setOpen] = useState(false)
  const [search, setSearch] = useState('')
  const ref = useRef<HTMLDivElement>(null)
  const showSearch = searchable ?? options.length > 8

  const selectedSet = new Set(values.map(String))
  const filtered = search.trim()
    ? options.filter(o => {
        const q = search.trim().toLowerCase()
        return o.label.toLowerCase().includes(q) || (o.keywords?.toLowerCase().includes(q) ?? false)
      })
    : options

  useEffect(() => {
    if (!open) return
    const onDocMouseDown = (e: MouseEvent) => {
      if (ref.current && !ref.current.contains(e.target as Node)) { setOpen(false); setSearch('') }
    }
    document.addEventListener('mousedown', onDocMouseDown)
    return () => document.removeEventListener('mousedown', onDocMouseDown)
  }, [open])

  const toggle = (v: string | number) => {
    const key = String(v)
    if (selectedSet.has(key)) onChange(values.filter(x => String(x) !== key))
    else onChange([...values, v])
  }

  const label = values.length === 0
    ? placeholder
    : values.length === 1
      ? (options.find(o => String(o.value) === String(values[0]))?.label ?? `1 selected`)
      : `${values.length} selected`

  return (
    <div ref={ref} className={cn('relative', className)}>
      <button
        type="button"
        disabled={disabled}
        onClick={() => !disabled && setOpen(o => !o)}
        className={cn(
          'flex h-9 w-full items-center justify-between gap-2 rounded-lg border border-input bg-card px-3 text-[13px] shadow-sm transition-all',
          'focus:outline-none focus:ring-2 focus:ring-gold/20 focus:border-gold hover:border-muted-foreground/30',
          'disabled:cursor-not-allowed disabled:opacity-50 cursor-pointer',
          values.length ? 'text-foreground' : 'text-muted-foreground',
        )}
      >
        <span className="truncate text-left">{label}</span>
        <span className="flex items-center gap-1 shrink-0">
          {values.length > 0 && (
            <span className="rounded-full bg-gold/15 text-gold text-[10px] font-semibold px-1.5 py-0.5 tabular-nums">{values.length}</span>
          )}
          <ChevronDown className={cn('h-3.5 w-3.5 text-muted-foreground transition-transform', open && 'rotate-180')} />
        </span>
      </button>

      {open && (
        <div className="absolute z-50 mt-1 min-w-full w-max max-w-[280px] rounded-lg border bg-card shadow-lg overflow-hidden" style={{ borderColor: 'var(--color-border)' }}>
          {showSearch && (
            <div className="flex items-center gap-2 px-3 py-2 border-b" style={{ borderColor: 'var(--color-border)' }}>
              <Search className="h-3.5 w-3.5 text-muted-foreground shrink-0" />
              <input autoFocus type="text" value={search} onChange={e => setSearch(e.target.value)} placeholder="Search..."
                className="flex-1 bg-transparent text-[13px] outline-none placeholder:text-muted-foreground/60 text-foreground" />
            </div>
          )}
          {values.length > 0 && (
            <button type="button" onClick={() => onChange([])}
              className="w-full text-left px-3 py-1.5 text-[12px] text-muted-foreground hover:bg-accent/10 border-b cursor-pointer" style={{ borderColor: 'var(--color-border)' }}>
              Clear selection
            </button>
          )}
          <div className="max-h-60 overflow-auto py-1">
            {filtered.length === 0 ? (
              <div className="px-3 py-3 text-[12px] text-muted-foreground text-center">No matches</div>
            ) : (
              filtered.map(o => {
                const isSel = selectedSet.has(String(o.value))
                return (
                  <button key={o.value} type="button" onClick={() => toggle(o.value)}
                    className={cn('flex w-full items-center gap-2 px-3 py-1.5 text-[13px] text-left transition-colors cursor-pointer hover:bg-accent/10',
                      isSel && 'text-gold font-medium')}>
                    <span className={cn('flex h-4 w-4 items-center justify-center rounded border shrink-0',
                      isSel ? 'bg-gold border-gold text-white' : 'border-input')}>
                      {isSel && <Check className="h-3 w-3" />}
                    </span>
                    <span className="truncate">{o.label}</span>
                  </button>
                )
              })
            )}
          </div>
        </div>
      )}
    </div>
  )
}
