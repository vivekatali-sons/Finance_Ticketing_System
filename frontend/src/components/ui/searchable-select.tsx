import { useEffect, useLayoutEffect, useRef, useState } from 'react'
import { createPortal } from 'react-dom'
import { ChevronDown, Search, Check } from 'lucide-react'
import { cn } from '@/lib/utils'

interface SearchableSelectOption {
  value: string | number
  // Extra text matched by the type-to-filter search but not displayed (e.g. a
  // business-unit short code). Lets users find an option by code or by name.
  label: string
  keywords?: string
}

interface SearchableSelectProps {
  value: string | number
  onChange: (value: string) => void
  options: SearchableSelectOption[]
  placeholder?: string
  disabled?: boolean
  className?: string
}

// Searchable single-select dropdown. Drop-in replacement for the native <Select>
// where the caller wants type-to-filter behaviour.
//
// The dropdown is rendered in a portal with fixed positioning so it is never
// clipped by a scrollable/overflow-hidden ancestor (e.g. tables with
// overflow-x-auto) and flips upward when there isn't room below.
//
// onChange returns the raw value as a string so the caller pattern stays
// `onChange={handleX}` instead of having to unwrap a synthetic event.
export function SearchableSelect({
  value, onChange, options, placeholder, disabled, className,
}: SearchableSelectProps) {
  const [open, setOpen] = useState(false)
  const [search, setSearch] = useState('')
  const [activeIdx, setActiveIdx] = useState(0)
  const [pos, setPos] = useState<{ left: number; width: number; top?: number; bottom?: number }>({ left: 0, width: 0 })
  const ref = useRef<HTMLDivElement>(null)
  const dropdownRef = useRef<HTMLDivElement>(null)
  const listRef = useRef<HTMLDivElement>(null)

  const selected = options.find(o => String(o.value) === String(value))
  const filtered = search.trim()
    ? options.filter(o => {
        const q = search.trim().toLowerCase()
        return o.label.toLowerCase().includes(q) || (o.keywords?.toLowerCase().includes(q) ?? false)
      })
    : options

  // Position the portaled dropdown relative to the trigger; flip up if needed.
  const computePos = () => {
    const el = ref.current
    if (!el) return
    const r = el.getBoundingClientRect()
    const gap = 4
    const estHeight = 320
    const spaceBelow = window.innerHeight - r.bottom
    const openUp = spaceBelow < estHeight && r.top > spaceBelow
    setPos(openUp
      ? { left: r.left, width: r.width, bottom: window.innerHeight - r.top + gap }
      : { left: r.left, width: r.width, top: r.bottom + gap })
  }

  useLayoutEffect(() => { if (open) computePos() }, [open])

  // Reposition while open if the page or any scroll container scrolls / resizes.
  useEffect(() => {
    if (!open) return
    const onMove = () => computePos()
    window.addEventListener('scroll', onMove, true)
    window.addEventListener('resize', onMove)
    return () => { window.removeEventListener('scroll', onMove, true); window.removeEventListener('resize', onMove) }
  }, [open])

  // Close on outside click (checks both the trigger and the portaled dropdown).
  useEffect(() => {
    if (!open) return
    const onDocMouseDown = (e: MouseEvent) => {
      const t = e.target as Node
      const inTrigger = ref.current?.contains(t)
      const inDropdown = dropdownRef.current?.contains(t)
      if (!inTrigger && !inDropdown) { setOpen(false); setSearch('') }
    }
    document.addEventListener('mousedown', onDocMouseDown)
    return () => document.removeEventListener('mousedown', onDocMouseDown)
  }, [open])

  // Reset active index whenever the filtered list changes.
  useEffect(() => { setActiveIdx(0) }, [search, open])

  // Keep the active item scrolled into view as the user navigates with keys.
  useEffect(() => {
    if (!open) return
    const node = listRef.current?.children[activeIdx] as HTMLElement | undefined
    node?.scrollIntoView({ block: 'nearest' })
  }, [activeIdx, open])

  const pick = (v: string | number) => {
    onChange(String(v))
    setOpen(false)
    setSearch('')
  }

  const handleKeyDown = (e: React.KeyboardEvent) => {
    if (!open && (e.key === 'Enter' || e.key === 'ArrowDown' || e.key === ' ')) {
      e.preventDefault(); setOpen(true); return
    }
    if (!open) return
    if (e.key === 'Escape')    { setOpen(false); setSearch(''); return }
    if (e.key === 'ArrowDown') { e.preventDefault(); setActiveIdx(i => Math.min(i + 1, filtered.length - 1)); return }
    if (e.key === 'ArrowUp')   { e.preventDefault(); setActiveIdx(i => Math.max(i - 1, 0)); return }
    if (e.key === 'Enter')     { e.preventDefault(); const opt = filtered[activeIdx]; if (opt) pick(opt.value); return }
  }

  return (
    <div ref={ref} className={cn('relative', className)} onKeyDown={handleKeyDown}>
      <button
        type="button"
        disabled={disabled}
        onClick={() => !disabled && setOpen(o => !o)}
        className={cn(
          'flex h-10 w-full items-center justify-between rounded-lg border border-input bg-card px-3 py-2 text-[13px] transition-all duration-200',
          'focus:outline-none focus:border-gold focus:ring-2 focus:ring-gold/20',
          'disabled:cursor-not-allowed disabled:opacity-50 cursor-pointer',
          selected ? 'text-foreground' : 'text-muted-foreground/60',
        )}
      >
        <span className="truncate text-left">{selected ? selected.label : (placeholder || 'Select')}</span>
        <ChevronDown className={cn('h-4 w-4 text-muted-foreground transition-transform shrink-0 ml-2', open && 'rotate-180')} />
      </button>

      {open && createPortal(
        <div
          ref={dropdownRef}
          onKeyDown={handleKeyDown}
          className="fixed z-[100] rounded-lg border bg-card shadow-xl overflow-hidden"
          style={{ left: pos.left, width: pos.width, top: pos.top, bottom: pos.bottom, borderColor: 'var(--color-border)' }}
        >
          <div className="flex items-center gap-2 px-3 py-2 border-b" style={{ borderColor: 'var(--color-border)' }}>
            <Search className="h-3.5 w-3.5 text-muted-foreground shrink-0" />
            <input
              autoFocus
              type="text"
              value={search}
              onChange={e => setSearch(e.target.value)}
              placeholder="Search..."
              className="flex-1 bg-transparent text-[13px] outline-none placeholder:text-muted-foreground/60 text-foreground"
            />
            {search && (
              <span className="text-[10px] text-muted-foreground tabular-nums">{filtered.length}</span>
            )}
          </div>
          <div ref={listRef} className="max-h-60 overflow-auto py-1">
            {filtered.length === 0 ? (
              <div className="px-3 py-3 text-[12px] text-muted-foreground text-center">No matches</div>
            ) : (
              filtered.map((o, i) => {
                const isSelected = String(o.value) === String(value)
                const isActive = i === activeIdx
                return (
                  <button
                    key={o.value}
                    type="button"
                    onMouseEnter={() => setActiveIdx(i)}
                    onClick={() => pick(o.value)}
                    className={cn(
                      'flex w-full items-center justify-between gap-2 px-3 py-1.5 text-[13px] text-left transition-colors cursor-pointer',
                      isActive && !isSelected && 'bg-accent/10',
                      isSelected && 'bg-gold/10 text-gold font-medium',
                    )}
                  >
                    <span className="truncate">{o.label}</span>
                    {isSelected && <Check className="h-3.5 w-3.5 shrink-0" />}
                  </button>
                )
              })
            )}
          </div>
        </div>,
        document.body,
      )}
    </div>
  )
}
