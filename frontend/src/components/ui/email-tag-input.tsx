import { useState, useRef, useEffect, useCallback } from 'react'
import { X, Copy, Check, Lock } from 'lucide-react'
import { cn } from '@/lib/utils'
import { lookupService, type EmailSuggestion } from '@/services/lookupService'

const EMAIL_RE = /^[^\s@]+@[^\s@]+\.[^\s@]+$/
export const isValidEmail = (e: string) => EMAIL_RE.test((e || '').trim())
// Split a pasted/typed blob on comma, semicolon, whitespace or newline.
const splitEmails = (raw: string) => raw.split(/[\s,;]+/).map(s => s.trim()).filter(Boolean)

// MIME-ish key so a chip dropped onto a *different* EmailTagInput is recognised
// as a move (To <-> Cc) rather than arbitrary text.
const DRAG_TYPE = 'application/x-email-chip'

export function EmailTagInput({
  fieldKey, values, onChange, onMoveIn, placeholder, autoFocus, locked,
}: {
  fieldKey: string                                   // 'to' | 'cc'
  values: string[]
  onChange: (vals: string[]) => void
  onMoveIn?: (email: string, fromField: string) => void   // a chip dragged from the other field was dropped here
  placeholder?: string
  autoFocus?: boolean
  locked?: string[]                                  // emails that cannot be removed/dragged (e.g. the requester)
}) {
  const lockedSet = new Set((locked || []).map(e => e.trim().toLowerCase()))
  const isLocked = (v: string) => lockedSet.has((v || '').trim().toLowerCase())
  const [text, setText] = useState('')
  const [suggestions, setSuggestions] = useState<EmailSuggestion[]>([])
  const [open, setOpen] = useState(false)
  const [activeIdx, setActiveIdx] = useState(0)
  const [dragOver, setDragOver] = useState(false)
  const [copied, setCopied] = useState(false)
  const inputRef = useRef<HTMLInputElement>(null)
  const boxRef = useRef<HTMLDivElement>(null)

  const add = useCallback((raw: string) => {
    const parts = splitEmails(raw)
    if (!parts.length) return
    const lower = new Set(values.map(v => v.toLowerCase()))
    const next = [...values]
    for (const p of parts) { if (!lower.has(p.toLowerCase())) { next.push(p); lower.add(p.toLowerCase()) } }
    onChange(next)
    setText(''); setSuggestions([]); setOpen(false)
  }, [values, onChange])

  const remove = (i: number) => { if (isLocked(values[i])) return; onChange(values.filter((_, j) => j !== i)) }

  // Debounced directory autocomplete.
  useEffect(() => {
    const q = text.trim()
    if (q.length < 2) { setSuggestions([]); setOpen(false); return }
    const t = setTimeout(() => {
      lookupService.getEmailSuggestions(q)
        .then(r => {
          const have = new Set(values.map(v => v.toLowerCase()))
          const list = (r.data || []).filter(s => s.email && !have.has(s.email.toLowerCase()))
          setSuggestions(list); setOpen(list.length > 0); setActiveIdx(0)
        })
        .catch(() => { setSuggestions([]); setOpen(false) })
    }, 220)
    return () => clearTimeout(t)
  }, [text, values])

  useEffect(() => {
    const onDoc = (e: MouseEvent) => { if (boxRef.current && !boxRef.current.contains(e.target as Node)) setOpen(false) }
    document.addEventListener('mousedown', onDoc)
    return () => document.removeEventListener('mousedown', onDoc)
  }, [])

  const onKeyDown = (e: React.KeyboardEvent<HTMLInputElement>) => {
    if (open && suggestions.length) {
      if (e.key === 'ArrowDown') { e.preventDefault(); setActiveIdx(i => Math.min(i + 1, suggestions.length - 1)); return }
      if (e.key === 'ArrowUp') { e.preventDefault(); setActiveIdx(i => Math.max(i - 1, 0)); return }
      if (e.key === 'Enter') { e.preventDefault(); add(suggestions[activeIdx].email); return }
    }
    if ((e.key === 'Enter' || e.key === ',' || e.key === ';' || e.key === 'Tab') && text.trim()) {
      e.preventDefault(); add(text); return
    }
    if (e.key === 'Backspace' && !text && values.length && !isLocked(values[values.length - 1])) { remove(values.length - 1) }
  }

  const copyAll = async () => {
    try { await navigator.clipboard.writeText(values.join(', ')); setCopied(true); setTimeout(() => setCopied(false), 1200) } catch { /* noop */ }
  }

  return (
    <div ref={boxRef} className="relative">
      <div
        onClick={() => inputRef.current?.focus()}
        onDragOver={e => { if (e.dataTransfer.types.includes(DRAG_TYPE)) { e.preventDefault(); setDragOver(true) } }}
        onDragLeave={() => setDragOver(false)}
        onDrop={e => {
          setDragOver(false)
          const payload = e.dataTransfer.getData(DRAG_TYPE)
          if (!payload) return
          e.preventDefault()
          try { const { email, from } = JSON.parse(payload); if (from !== fieldKey && email) onMoveIn?.(email, from) } catch { /* noop */ }
        }}
        className={cn(
          'flex flex-wrap items-center gap-1.5 rounded-lg border bg-card px-2 py-1.5 min-h-9 transition-colors',
          'focus-within:ring-2 focus-within:ring-gold/20 focus-within:border-gold',
          dragOver ? 'border-gold ring-2 ring-gold/30 bg-gold/5' : 'border-input',
        )}
      >
        {values.map((v, i) => {
          const valid = isValidEmail(v)
          const lock = isLocked(v)
          return (
            <span key={`${v}-${i}`}
              draggable={!lock}
              onDragStart={lock ? undefined : e => { e.dataTransfer.setData(DRAG_TYPE, JSON.stringify({ email: v, from: fieldKey })); e.dataTransfer.effectAllowed = 'move' }}
              title={lock ? 'Requester — always kept in the loop (cannot be removed)' : (valid ? 'Drag to To/Cc · click × to remove' : 'Invalid email address')}
              className={cn(
                'inline-flex items-center gap-1 rounded-full py-0.5 text-[12px] select-none',
                lock ? 'pl-2 pr-2.5 cursor-default' : 'pl-2.5 pr-1 cursor-grab active:cursor-grabbing',
                lock
                  ? 'bg-blue-50 text-blue-700 border border-blue-300 dark:bg-blue-500/10 dark:text-blue-300 dark:border-blue-500/30'
                  : valid
                    ? 'bg-gold/12 text-foreground border border-gold/25'
                    : 'bg-destructive/10 text-destructive border border-destructive/40',
              )}>
              {lock && <Lock className="h-2.5 w-2.5 shrink-0 opacity-70" />}
              {v}
              {!lock && (
                <button type="button" onClick={e => { e.stopPropagation(); remove(i) }} className="rounded-full p-0.5 hover:bg-black/10 cursor-pointer"><X className="h-3 w-3" /></button>
              )}
            </span>
          )
        })}
        <input
          ref={inputRef}
          autoFocus={autoFocus}
          value={text}
          onChange={e => setText(e.target.value)}
          onKeyDown={onKeyDown}
          onBlur={() => { if (text.trim()) add(text) }}
          onPaste={e => { const t = e.clipboardData.getData('text'); if (/[\s,;]/.test(t)) { e.preventDefault(); add(t) } }}
          placeholder={values.length === 0 ? (placeholder || 'name or email…') : ''}
          className="flex-1 min-w-[120px] bg-transparent outline-none text-[13px] text-foreground placeholder:text-muted-foreground/60 py-0.5"
        />
        {values.length > 0 && (
          <button type="button" onClick={copyAll} title="Copy all addresses"
            className="shrink-0 rounded p-1 text-muted-foreground hover:text-foreground hover:bg-accent/20 cursor-pointer">
            {copied ? <Check className="h-3.5 w-3.5 text-success" /> : <Copy className="h-3.5 w-3.5" />}
          </button>
        )}
      </div>

      {open && suggestions.length > 0 && (
        <div className="absolute z-[90] mt-1 w-full max-h-56 overflow-auto rounded-lg border bg-card shadow-lg" style={{ borderColor: 'var(--color-border)' }}>
          {suggestions.map((s, i) => (
            <button key={s.email} type="button"
              onMouseDown={e => { e.preventDefault(); add(s.email) }}
              onMouseEnter={() => setActiveIdx(i)}
              className={cn('flex w-full flex-col items-start px-3 py-1.5 text-left cursor-pointer', i === activeIdx ? 'bg-accent/20' : 'hover:bg-accent/10')}>
              <span className="text-[12.5px] text-foreground">{s.name || s.email}</span>
              {s.name && <span className="text-[11px] text-muted-foreground">{s.email}</span>}
            </button>
          ))}
        </div>
      )}
    </div>
  )
}
