import { useEffect, useRef, useState } from 'react'
import { ChevronDown, Search, Check, Loader2 } from 'lucide-react'
import { cn } from '@/lib/utils'

export interface AsyncOption { value: string | number; label: string }

interface Props {
  value: string | number
  selectedLabel?: string                       // label for the current value (so we don't refetch to show it)
  onChange: (value: string, label: string) => void
  fetchOptions: (search: string) => Promise<AsyncOption[]>
  placeholder?: string
  allLabel?: string                            // top "clear" entry (e.g. "All Assignees")
  className?: string
}

// Single-select that loads options from the server on open and on every
// (debounced) keystroke — never loads the full list up front. Used for large
// lookups like assignees where we want ~10 + type-to-search, server-side.
export function AsyncSearchableSelect({ value, selectedLabel, onChange, fetchOptions, placeholder = 'Select', allLabel, className }: Props) {
  const [open, setOpen] = useState(false)
  const [search, setSearch] = useState('')
  const [options, setOptions] = useState<AsyncOption[]>([])
  const [loading, setLoading] = useState(false)
  const ref = useRef<HTMLDivElement>(null)
  const debounce = useRef<ReturnType<typeof setTimeout> | null>(null)
  const reqId = useRef(0)

  // Fetch on open + whenever the (debounced) search term changes while open.
  useEffect(() => {
    if (!open) return
    const id = ++reqId.current
    setLoading(true)
    if (debounce.current) clearTimeout(debounce.current)
    debounce.current = setTimeout(() => {
      fetchOptions(search.trim())
        .then(opts => { if (id === reqId.current) setOptions(opts) })
        .catch(() => { if (id === reqId.current) setOptions([]) })
        .finally(() => { if (id === reqId.current) setLoading(false) })
    }, search ? 250 : 0)
    return () => { if (debounce.current) clearTimeout(debounce.current) }
  }, [search, open])

  useEffect(() => {
    if (!open) return
    const onDoc = (e: MouseEvent) => { if (ref.current && !ref.current.contains(e.target as Node)) { setOpen(false); setSearch('') } }
    document.addEventListener('mousedown', onDoc)
    return () => document.removeEventListener('mousedown', onDoc)
  }, [open])

  const display = value ? (selectedLabel || String(value)) : (allLabel || placeholder)

  return (
    <div ref={ref} className={cn('relative', className)}>
      <button type="button" onClick={() => setOpen(o => !o)}
        className={cn('flex h-9 w-full items-center justify-between gap-2 rounded-lg border border-input bg-card px-3 text-[13px] shadow-sm transition-all',
          'focus:outline-none focus:ring-2 focus:ring-gold/20 focus:border-gold hover:border-muted-foreground/30 cursor-pointer',
          value ? 'text-foreground' : 'text-muted-foreground')}>
        <span className="truncate text-left">{display}</span>
        <ChevronDown className={cn('h-3.5 w-3.5 text-muted-foreground transition-transform shrink-0', open && 'rotate-180')} />
      </button>

      {open && (
        <div className="absolute z-50 mt-1 w-[260px] right-0 rounded-lg border bg-card shadow-lg overflow-hidden" style={{ borderColor: 'var(--color-border)' }}>
          <div className="flex items-center gap-2 px-3 py-2 border-b" style={{ borderColor: 'var(--color-border)' }}>
            <Search className="h-3.5 w-3.5 text-muted-foreground shrink-0" />
            <input autoFocus type="text" value={search} onChange={e => setSearch(e.target.value)} placeholder="Search assignees..."
              className="flex-1 bg-transparent text-[13px] outline-none placeholder:text-muted-foreground/60 text-foreground" />
            {loading && <Loader2 className="h-3.5 w-3.5 text-muted-foreground animate-spin shrink-0" />}
          </div>
          <div className="max-h-64 overflow-auto py-1">
            {allLabel && (
              <button type="button" onClick={() => { onChange('', allLabel); setOpen(false); setSearch('') }}
                className={cn('flex w-full items-center justify-between gap-2 px-3 py-1.5 text-[13px] text-left cursor-pointer hover:bg-accent/10', !value && 'text-gold font-medium')}>
                <span>{allLabel}</span>{!value && <Check className="h-3.5 w-3.5" />}
              </button>
            )}
            {!loading && options.length === 0 ? (
              <div className="px-3 py-3 text-[12px] text-muted-foreground text-center">No matches</div>
            ) : options.map(o => {
              const sel = String(o.value) === String(value)
              return (
                <button key={o.value} type="button" onClick={() => { onChange(String(o.value), o.label); setOpen(false); setSearch('') }}
                  className={cn('flex w-full items-center justify-between gap-2 px-3 py-1.5 text-[13px] text-left cursor-pointer hover:bg-accent/10', sel && 'text-gold font-medium')}>
                  <span className="truncate">{o.label}</span>{sel && <Check className="h-3.5 w-3.5 shrink-0" />}
                </button>
              )
            })}
          </div>
        </div>
      )}
    </div>
  )
}
