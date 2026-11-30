import { useEffect, useRef } from 'react'
import { Bold, Italic, List, Image as ImageIcon } from 'lucide-react'
import { cn } from '@/lib/utils'

// Minimal rich-text editor for the resolution body: plain text + basic formatting,
// and — the point of it — pasting an Oracle screenshot (Ctrl/Cmd+V) inserts the image
// INLINE in the body (as the old ticketing system allowed), not as a separate attachment.
// Emits sanitized HTML; the display path also sanitizes before rendering.

// Same allowlist as the page's display sanitizer, plus keeping <img> (incl. data: URLs).
function sanitize(html: string): string {
  const doc = new DOMParser().parseFromString(html, 'text/html')
  doc.querySelectorAll('script,iframe,object,embed,style,link,meta').forEach(el => el.remove())
  doc.querySelectorAll('*').forEach(el => {
    for (const a of [...el.attributes]) {
      const n = a.name.toLowerCase()
      // drop event handlers and javascript: URLs; keep safe http(s)/data:image srcs
      if (n.startsWith('on')) el.removeAttribute(a.name)
      if ((n === 'href' || n === 'src') && /^\s*javascript:/i.test(a.value)) el.removeAttribute(a.name)
    }
  })
  return doc.body.innerHTML
}

// Downscale a pasted image so a full-screen Oracle capture doesn't bloat the row.
// Caps the longest edge at 1600px and re-encodes; PNG for crisp text, JPEG fallback if large.
function shrinkImage(dataUrl: string): Promise<string> {
  return new Promise(resolve => {
    const img = new Image()
    img.onload = () => {
      const MAX = 1600
      let { width, height } = img
      const scale = Math.min(1, MAX / Math.max(width, height))
      width = Math.round(width * scale); height = Math.round(height * scale)
      const canvas = document.createElement('canvas')
      canvas.width = width; canvas.height = height
      const ctx = canvas.getContext('2d')
      if (!ctx) { resolve(dataUrl); return }
      ctx.drawImage(img, 0, 0, width, height)
      let out = canvas.toDataURL('image/png')
      if (out.length > 900_000) out = canvas.toDataURL('image/jpeg', 0.85) // keep the body reasonable
      resolve(out)
    }
    img.onerror = () => resolve(dataUrl)
    img.src = dataUrl
  })
}

export function RichTextEditor({ value, onChange, placeholder, minHeight = 220, disabled }: {
  value: string
  onChange: (html: string) => void
  placeholder?: string
  minHeight?: number
  disabled?: boolean
}) {
  const ref = useRef<HTMLDivElement>(null)

  // Set innerHTML from `value` only when it diverges AND the editor isn't focused,
  // so typing/caret position is never reset by parent re-renders.
  useEffect(() => {
    const el = ref.current
    if (!el) return
    if (document.activeElement === el) return
    if (el.innerHTML !== (value || '')) el.innerHTML = value || ''
  }, [value])

  const emit = () => {
    const el = ref.current; if (!el) return
    const hasImg = !!el.querySelector('img')
    const text = (el.textContent || '').trim()
    onChange(text === '' && !hasImg ? '' : sanitize(el.innerHTML))
  }

  const exec = (cmd: string) => { document.execCommand(cmd, false); ref.current?.focus(); emit() }

  const insertImages = async (files: File[]) => {
    for (const f of files) {
      const raw: string = await new Promise(res => { const r = new FileReader(); r.onload = () => res(String(r.result)); r.readAsDataURL(f) })
      const small = await shrinkImage(raw)
      ref.current?.focus()
      document.execCommand('insertHTML', false, `<img src="${small}" style="max-width:100%;height:auto;border-radius:6px;margin:4px 0;" />`)
    }
    emit()
  }

  const onPaste = (e: React.ClipboardEvent) => {
    const imgs = Array.from(e.clipboardData?.items || [])
      .filter(it => it.kind === 'file' && it.type.startsWith('image/'))
      .map(it => it.getAsFile())
      .filter((f): f is File => !!f)
    if (imgs.length) { e.preventDefault(); void insertImages(imgs) }
    // non-image paste falls through to default; emit() runs on the following input event
  }

  const Btn = ({ cmd, icon: Icon, title }: { cmd: string; icon: typeof Bold; title: string }) => (
    <button type="button" title={title} disabled={disabled}
      onMouseDown={e => { e.preventDefault() }} onClick={() => exec(cmd)}
      className="flex h-7 w-7 items-center justify-center rounded text-muted-foreground hover:bg-accent/40 hover:text-foreground cursor-pointer disabled:opacity-40">
      <Icon className="h-3.5 w-3.5" />
    </button>
  )

  return (
    <div className="rounded-lg border border-input bg-card shadow-sm overflow-hidden">
      <div className="flex items-center gap-0.5 border-b border-border px-1.5 py-1">
        <Btn cmd="bold" icon={Bold} title="Bold" />
        <Btn cmd="italic" icon={Italic} title="Italic" />
        <Btn cmd="insertUnorderedList" icon={List} title="Bullet list" />
        <span className="ml-2 flex items-center gap-1 text-[10px] text-muted-foreground"><ImageIcon className="h-3 w-3" /> Paste a screenshot (Ctrl/Cmd+V) to insert it inline</span>
      </div>
      <div
        ref={ref}
        contentEditable={!disabled}
        onInput={emit}
        onPaste={onPaste}
        data-placeholder={placeholder}
        suppressContentEditableWarning
        className={cn(
          'rte-content px-3 py-2.5 text-[13px] leading-relaxed text-foreground outline-none overflow-y-auto',
          'focus:ring-2 focus:ring-gold/20',
        )}
        style={{ minHeight }}
      />
      <style>{`.rte-content:empty:before{content:attr(data-placeholder);color:var(--color-muted-foreground);opacity:.6;pointer-events:none}.rte-content img{max-width:100%;height:auto}`}</style>
    </div>
  )
}
