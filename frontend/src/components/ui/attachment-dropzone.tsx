import { useEffect, useRef, useState } from 'react'
import { Upload, FileText, X } from 'lucide-react'
import { useToast } from '@/components/ui/toast'
import { lookupService } from '@/services/lookupService'

// Shared attachment picker with click / drag-and-drop / paste (Ctrl+V), used by the
// ticket Create form, Add Resolution, task Completion and task Approval modals so the
// upload UX is identical everywhere.
//
// The accepted file types are DB-driven and OWNED by the process team
// (dbo.Finance_AttachmentType, edited via usp_Finance_AttachmentType_Set). This box
// reads them from GET /lookup/attachment-types so it always shows exactly what the
// server currently accepts. Client-side validation is only for instant feedback; the
// server re-validates against the same list as the source of truth.
export const ATTACHMENT_DEFAULT_MAX_MB = 300
// Fallback only, used if the policy endpoint is unreachable. The server is authoritative.
const DEFAULT_EXTS = ['pdf', 'doc', 'docx', 'xls', 'xlsx', 'csv', 'txt', 'ppt', 'pptx', 'ods', 'odt', 'rtf', 'jpg', 'jpeg', 'png', 'gif', 'bmp', 'webp', 'tif', 'tiff', 'heic', 'heif', 'zip', 'rar', '7z', 'eml', 'msg']

// Module-cached fetch so the DB-driven list is retrieved once and shared by every dropzone.
let _policyCache: { exts: string[]; maxMb: number } | null = null
let _policyPromise: Promise<{ exts: string[]; maxMb: number }> | null = null
function loadPolicy(): Promise<{ exts: string[]; maxMb: number }> {
  if (_policyCache) return Promise.resolve(_policyCache)
  if (!_policyPromise) {
    _policyPromise = lookupService.getAttachmentTypes()
      .then(r => {
        const d = r.data
        const exts = (d?.extensions ?? []).map(e => e.toLowerCase().replace(/^\./, '')).filter(Boolean)
        const p = { exts: exts.length ? exts : DEFAULT_EXTS, maxMb: d?.maxFileMb || ATTACHMENT_DEFAULT_MAX_MB }
        _policyCache = p
        return p
      })
      .catch(() => {
        const p = { exts: DEFAULT_EXTS, maxMb: ATTACHMENT_DEFAULT_MAX_MB }
        _policyCache = p
        return p
      })
  }
  return _policyPromise
}

// Read the current DB-driven attachment policy. Returns the accepted extensions, the
// max size, and the derived accept attribute + hint text. Falls back to DEFAULT_EXTS
// until the fetch resolves (and if it fails).
export function useAttachmentPolicy() {
  const [policy, setPolicy] = useState<{ exts: string[]; maxMb: number }>(
    _policyCache ?? { exts: DEFAULT_EXTS, maxMb: ATTACHMENT_DEFAULT_MAX_MB }
  )
  useEffect(() => {
    let alive = true
    loadPolicy().then(p => { if (alive) setPolicy(p) })
    return () => { alive = false }
  }, [])
  const acceptAttr = policy.exts.map(e => '.' + e).join(',')
  const hint = 'Accepted: ' + policy.exts.map(e => '.' + e).join(', ') + '. Max ' + policy.maxMb + ' MB each.'
  return { exts: policy.exts, maxMb: policy.maxMb, maxBytes: policy.maxMb * 1024 * 1024, acceptAttr, hint }
}

function fileExt(name: string): string {
  const i = name.lastIndexOf('.')
  return i >= 0 ? name.slice(i + 1).toLowerCase() : ''
}

function formatBytes(bytes: number): string {
  if (bytes < 1024) return `${bytes} B`
  if (bytes < 1024 * 1024) return `${(bytes / 1024).toFixed(0)} KB`
  return `${(bytes / (1024 * 1024)).toFixed(1)} MB`
}

// Serialize a user filename to a safe, portable form (both client + server do this).
function sanitizeFileName(raw: string): string {
  const ext = fileExt(raw)
  let base = ext ? raw.slice(0, raw.length - ext.length - 1) : raw
  base = base
    .normalize('NFKD')
    .replace(/[\\/:*?"<>| -]/g, ' ')  // illegal / control chars
    .replace(/[^a-zA-Z0-9 ._-]/g, '') // keep a conservative set
    .replace(/[\s_]+/g, '_')          // collapse whitespace/underscores
    .replace(/^[._-]+|[._-]+$/g, '')  // trim leading/trailing punctuation
    .slice(0, 100)                    // keep stored "{id}_{name}" within limits
  if (!base) base = 'file'
  return ext ? `${base}.${ext}` : base
}

export function AttachmentDropzone({
  files,
  onFilesChange,
  single = false,
  compact = false,
  disabled = false,
  enablePaste = true,
}: {
  files: File[]
  onFilesChange: (files: File[]) => void
  single?: boolean       // keep only the most-recent accepted file (e.g. an approver's signed doc)
  compact?: boolean      // tighter box for narrow modals
  disabled?: boolean
  enablePaste?: boolean  // attach a window paste listener while mounted (default on)
}) {
  const toast = useToast()
  const inputRef = useRef<HTMLInputElement>(null)
  const [dragActive, setDragActive] = useState(false)
  const { exts, maxBytes, maxMb, acceptAttr, hint } = useAttachmentPolicy()

  // Validate, dedupe and safe-rename incoming files, then hand the new list up.
  const addFiles = (fileList: FileList | File[] | null) => {
    if (!fileList || fileList.length === 0) return
    const accepted: File[] = []
    const rejected: string[] = []
    const taken = new Set((single ? [] : files).map(f => f.name.toLowerCase()))

    for (const file of Array.from(fileList)) {
      const ext = fileExt(file.name)
      if (!exts.includes(ext)) { rejected.push(`${file.name} (unsupported type)`); continue }
      if (file.size > maxBytes) { rejected.push(`${file.name} (over ${maxMb} MB)`); continue }

      let name = sanitizeFileName(file.name)
      if (taken.has(name.toLowerCase())) {
        const e = fileExt(name)
        const b = e ? name.slice(0, name.length - e.length - 1) : name
        let n = 1, cand: string
        do { cand = e ? `${b}_${n}.${e}` : `${b}_${n}`; n++ } while (taken.has(cand.toLowerCase()))
        name = cand
      }
      taken.add(name.toLowerCase())
      accepted.push(name === file.name ? file : new File([file], name, { type: file.type }))
    }

    if (accepted.length) {
      // Single mode keeps only the latest accepted file (replaces any prior one).
      onFilesChange(single ? [accepted[accepted.length - 1]] : [...files, ...accepted])
      toast.success(`${accepted.length} file${accepted.length > 1 ? 's' : ''} attached`)
    }
    if (rejected.length) toast.error(`Skipped ${rejected.length}: ${rejected.join(', ')}`)
  }

  // Paste (Ctrl+V) a screenshot/file while this dropzone is mounted -> attach it. Pasted
  // images arrive with no real name, so give them a short, safe one. Text pastes are ignored
  // so the focused field still handles them. Only mounted while the modal is open, so there
  // is no stray page-wide listener.
  useEffect(() => {
    if (!enablePaste || disabled) return
    const onPaste = (e: ClipboardEvent) => {
      const dt = e.clipboardData
      if (!dt) return
      let picked = Array.from(dt.files || []).filter(f => f && f.size > 0)
      if (!picked.length) {
        picked = Array.from(dt.items || [])
          .filter(i => i.kind === 'file')
          .map(i => i.getAsFile())
          .filter((f): f is File => !!f && f.size > 0)
      }
      if (!picked.length) return // plain text paste -> ignore
      e.preventDefault()
      const named = picked.map(f => {
        if (f.name && f.name !== 'image.png' && f.name !== 'blob') return f
        const ext = (f.type.split('/')[1] || 'png').replace('jpeg', 'jpg')
        return new File([f], `screenshot_${Date.now()}.${ext}`, { type: f.type })
      })
      void addFiles(named)
    }
    window.addEventListener('paste', onPaste)
    return () => window.removeEventListener('paste', onPaste)
  }, [files, single, disabled, enablePaste, exts]) // eslint-disable-line react-hooks/exhaustive-deps

  return (
    <div>
      <div
        role="button" tabIndex={disabled ? -1 : 0}
        aria-disabled={disabled}
        onClick={() => { if (!disabled) inputRef.current?.click() }}
        onKeyDown={e => { if (!disabled && (e.key === 'Enter' || e.key === ' ')) { e.preventDefault(); inputRef.current?.click() } }}
        onDragEnter={e => { if (disabled) return; e.preventDefault(); e.stopPropagation(); setDragActive(true) }}
        onDragOver={e => { if (disabled) return; e.preventDefault(); e.stopPropagation(); setDragActive(true) }}
        onDragLeave={e => { e.preventDefault(); e.stopPropagation(); setDragActive(false) }}
        onDrop={e => { if (disabled) return; e.preventDefault(); e.stopPropagation(); setDragActive(false); void addFiles(e.dataTransfer.files) }}
        className={`flex flex-col items-center gap-1.5 rounded-lg border border-dashed transition-colors ${compact ? 'py-4' : 'py-6'} ${disabled ? 'opacity-50 cursor-not-allowed' : 'cursor-pointer'} ${dragActive ? 'border-gold bg-gold/10 ring-1 ring-gold/40' : 'hover:border-gold/40 hover:bg-gold/5'}`}>
        <Upload className="h-5 w-5 text-muted-foreground/40" />
        <span className="text-[12px] text-muted-foreground">{dragActive ? 'Drop files to attach' : 'Click, drag & drop, or paste (Ctrl+V) a screenshot'}</span>
        <span className="text-[10.5px] text-muted-foreground/70 text-center px-3">{hint}</span>
        <input ref={inputRef} type="file" multiple={!single} className="hidden" accept={acceptAttr} disabled={disabled}
          onChange={e => { void addFiles(e.target.files); e.currentTarget.value = '' }} />
      </div>
      {files.length > 0 && (
        <div className="mt-3 space-y-1.5">
          {files.map((f, i) => (
            <div key={`${f.name}-${i}`} className="flex items-center gap-2 rounded-lg border px-3 py-1.5">
              <FileText className="h-3.5 w-3.5 text-muted-foreground shrink-0" />
              <span className="text-[12px] text-foreground flex-1 truncate">{f.name}</span>
              <span className="text-[11px] text-muted-foreground tabular-nums shrink-0">{formatBytes(f.size)}</span>
              <button type="button" onClick={() => onFilesChange(files.filter((_, j) => j !== i))}
                className="text-muted-foreground hover:text-destructive cursor-pointer shrink-0">
                <X className="h-3 w-3" />
              </button>
            </div>
          ))}
        </div>
      )}
    </div>
  )
}
