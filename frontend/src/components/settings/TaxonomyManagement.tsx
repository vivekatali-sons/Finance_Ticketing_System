import { useEffect, useState, useRef, useCallback, type ReactNode } from 'react'
import { Plus, ChevronRight, ChevronDown, Check, X, Edit2, Trash2, Search, Loader2, Building2, ShieldCheck, Paperclip, Users } from 'lucide-react'
import { Input } from '@/components/ui/input'
import { Button } from '@/components/ui/button'
import { Label } from '@/components/ui/label'
import { SearchableSelect } from '@/components/ui/searchable-select'
import { useToast } from '@/components/ui/toast'
import { cn } from '@/lib/utils'
import { api } from '@/services/api'
import { taskService } from '@/services/taskService'

interface BU { id: number; name: string }
interface Section { sectionId: number; code: string; name?: string }
interface SectionBu { businessUnitId: number; code: string; name: string; isAllowed: boolean }
interface ColItem { key: string; label: string; subtitle?: string; attach?: AttachState }
// A "category" is a virtual grouping over many leaf rows (one per item x business unit),
// so its attachment flag can disagree across children. Say so rather than pretend.
type AttachState = 'all' | 'some' | 'none'
interface TaxNode { name: string; anyRequired: number; allRequired: number }
const attachOf = (n: TaxNode): AttachState => (n.allRequired === 1 ? 'all' : n.anyRequired === 1 ? 'some' : 'none')
type AddLevel = '' | 'section' | 'cat' | 'sub' | 'item'

function Row({ item, index, active, onClick, onEdit }: { item: ColItem; index: number; active: boolean; onClick: () => void; onEdit?: () => void }) {
  return (
    <div className={cn('group flex w-full items-center gap-1 rounded-md pr-1 transition-colors', active ? 'bg-gold/10 text-gold' : 'hover:bg-accent/10 text-foreground')}>
      <button onClick={onClick} className="flex flex-1 min-w-0 items-center gap-2 px-2 py-2 text-left cursor-pointer">
        <span className={cn('w-5 shrink-0 text-right text-[11px] tabular-nums', active ? 'text-gold/70' : 'text-muted-foreground')}>{index}</span>
        <span className="min-w-0 flex-1"><span className={cn('block truncate text-[13px]', active && 'font-medium')}>{item.label}</span>{item.subtitle && <span className="block truncate text-[10px] text-muted-foreground">{item.subtitle}</span>}</span>
      </button>
      {item.attach && item.attach !== 'none' && (
        <span
          className="shrink-0"
          title={item.attach === 'all' ? 'Attachment required when raising a ticket' : 'Attachment required for some items beneath this node'}
        >
          <Paperclip className={cn('h-3.5 w-3.5', item.attach === 'all' ? 'text-success' : 'text-muted-foreground/50')} />
        </span>
      )}
      {onEdit && <button onClick={e => { e.stopPropagation(); onEdit() }} title="Edit" className="opacity-0 group-hover:opacity-100 shrink-0 p-1 rounded hover:bg-accent/20 text-muted-foreground hover:text-foreground cursor-pointer"><Edit2 className="h-3.5 w-3.5" /></button>}
      <ChevronRight className="h-3.5 w-3.5 shrink-0 opacity-40" />
    </div>
  )
}
function Col({ title, count, loading, empty, items, selectedKey, onSelect, onEdit, footer }: {
  title: string; count?: number; loading?: boolean; empty: string; items: ColItem[]; selectedKey?: string; onSelect: (key: string) => void; onEdit?: (key: string) => void; footer: ReactNode
}) {
  return (
    <div className="w-[240px] shrink-0 flex flex-col border-r" style={{ borderColor: 'var(--color-border)' }}>
      <div className="px-3 py-2 border-b flex items-center justify-between bg-card" style={{ borderColor: 'var(--color-border)' }}>
        <span className="text-[11px] font-semibold uppercase tracking-wider text-muted-foreground">{title}</span>
        {count != null && <span className="text-[10px] text-muted-foreground tabular-nums rounded-full bg-accent/10 px-1.5">{count}</span>}
      </div>
      <div className="flex-1 overflow-auto p-1 space-y-0.5" style={{ maxHeight: 440 }}>
        {loading ? <p className="px-2 py-3 text-[12px] text-muted-foreground">Loading…</p>
          : items.length ? items.map((it, i) => <Row key={it.key} index={i + 1} item={it} active={selectedKey === it.key} onClick={() => onSelect(it.key)} onEdit={onEdit ? () => onEdit(it.key) : undefined} />)
          : <p className="px-2 py-6 text-center text-[12px] text-muted-foreground italic">{empty}</p>}
      </div>
      <div className="border-t p-1.5 bg-card" style={{ borderColor: 'var(--color-border)' }}>{footer}</div>
    </div>
  )
}
function AddBtn({ label, onClick }: { label: string; onClick: () => void }) {
  return <button onClick={onClick} className="flex w-full items-center gap-1.5 rounded-md px-2.5 py-1.5 text-[12px] text-gold hover:bg-gold/10 cursor-pointer"><Plus className="h-3.5 w-3.5" /> {label}</button>
}

interface PTask { predefinedTaskId: number; taskName: string; isMandatory: boolean; autoCreate: boolean; requiresApproval: boolean; attachmentsRequired: boolean; seqNo: number; slaDays: number; priority?: string; assignees?: string; assigneeIds?: string }
type TaskForm = { taskName: string; isMandatory: boolean; autoCreate: boolean; requiresApproval: boolean; attachmentsRequired: boolean; slaDays: number; priority: string; assigneeIds: number[]; approverIds: number[] }
interface AUser { userId: number; fullName: string }

// Avatar helpers for the people-picker chips.
const initialsOf = (name: string) => name.trim().split(/\s+/).slice(0, 2).map(w => w[0]?.toUpperCase() || '').join('') || '?'
const AV_HUES = ['bg-slate-500', 'bg-emerald-600', 'bg-indigo-500', 'bg-amber-600', 'bg-rose-500', 'bg-cyan-600', 'bg-violet-500', 'bg-teal-600']
const hueFor = (s: string) => AV_HUES[[...s].reduce((a, c) => a + c.charCodeAt(0), 0) % AV_HUES.length]

// Multi-user picker: fetches the assignable-users list once, filters client-side, and shows
// the chosen people as avatar chips. Used for both the task Assignees and the task Approvers.
function AssigneePicker({ value, onChange, seedNames, dropUp, disabled }: {
  value: number[]; onChange: (v: number[]) => void; seedNames?: Record<number, string>; dropUp?: boolean; disabled?: boolean
}) {
  const [open, setOpen] = useState(false)
  const [query, setQuery] = useState('')
  const [all, setAll] = useState<AUser[]>([])
  const [cache, setCache] = useState<Record<number, string>>({})
  const ref = useRef<HTMLDivElement>(null)
  const nameOf = (id: number) => cache[id] || seedNames?.[id] || `#${id}`

  useEffect(() => {
    if (!open || all.length) return
    taskService.assignableUsers()
      .then(r => { const list = (r.data || []).map(u => ({ userId: u.userId, fullName: u.fullName }))
        setAll(list); setCache(c => { const n = { ...c }; for (const u of list) n[u.userId] = u.fullName; return n }) })
      .catch(() => setAll([]))
  }, [open, all.length])

  useEffect(() => {
    if (!open) return
    const h = (e: MouseEvent) => { if (ref.current && !ref.current.contains(e.target as Node)) { setOpen(false); setQuery('') } }
    document.addEventListener('mousedown', h)
    return () => document.removeEventListener('mousedown', h)
  }, [open])

  const q = query.trim().toLowerCase()
  const opts = q ? all.filter(u => u.fullName.toLowerCase().includes(q)) : all.slice(0, 12)
  const toggle = (id: number) => onChange(value.includes(id) ? value.filter(x => x !== id) : [...value, id])

  if (disabled) {
    return (
      <div className="flex flex-wrap items-center gap-1.5">
        {value.length === 0
          ? <span className="text-[12px] italic text-muted-foreground">None selected</span>
          : value.map(id => { const nm = nameOf(id); return (
            <span key={id} className="inline-flex items-center gap-1.5 rounded-full border py-0.5 pl-0.5 pr-2 text-[11px] opacity-70" style={{ borderColor: 'var(--color-border)' }}>
              <span className={cn('inline-flex h-5 w-5 items-center justify-center rounded-full text-[9px] font-semibold text-white', hueFor(nm))}>{initialsOf(nm)}</span>
              <span className="max-w-[150px] truncate text-foreground">{nm}</span>
            </span>) })}
      </div>
    )
  }

  return (
    <div ref={ref} className="relative">
      <button type="button" onClick={() => setOpen(o => !o)}
        className="flex h-9 w-full items-center justify-between gap-2 rounded-lg border border-input bg-card px-3 text-[13px] shadow-sm transition-all hover:border-muted-foreground/30 focus:outline-none focus:ring-2 focus:ring-gold/20 focus:border-gold cursor-pointer">
        <span className={cn('truncate text-left', value.length ? 'text-foreground' : 'text-muted-foreground')}>{value.length ? `${value.length} selected` : 'Select users…'}</span>
        <span className="flex items-center gap-1 shrink-0">
          {value.length > 0 && <span className="rounded-full bg-gold/15 text-gold text-[10px] font-semibold px-1.5 py-0.5 tabular-nums">{value.length}</span>}
          <ChevronDown className={cn('h-3.5 w-3.5 text-muted-foreground transition-transform', open && 'rotate-180')} />
        </span>
      </button>
      {open && (
        <div className={cn('absolute z-50 w-full rounded-lg border bg-card shadow-lg overflow-hidden', dropUp ? 'bottom-full mb-1' : 'mt-1')} style={{ borderColor: 'var(--color-border)' }}>
          <div className="flex items-center gap-2 px-3 py-2 border-b" style={{ borderColor: 'var(--color-border)' }}>
            <Search className="h-3.5 w-3.5 text-muted-foreground shrink-0" />
            <input autoFocus type="text" value={query} onChange={e => setQuery(e.target.value)} placeholder="Search users…"
              className="flex-1 bg-transparent text-[13px] outline-none placeholder:text-muted-foreground/60 text-foreground" />
          </div>
          <div className="max-h-56 overflow-auto py-1">
            {opts.length === 0
              ? <div className="px-3 py-3 text-center text-[12px] text-muted-foreground">No matches</div>
              : opts.map(u => { const sel = value.includes(u.userId); return (
                <button key={u.userId} type="button" onClick={() => toggle(u.userId)}
                  className={cn('flex w-full items-center gap-2 px-3 py-1.5 text-left text-[13px] transition-colors cursor-pointer hover:bg-accent/10', sel && 'text-gold font-medium')}>
                  <span className={cn('flex h-4 w-4 items-center justify-center rounded border shrink-0', sel ? 'bg-gold border-gold text-white' : 'border-input')}>{sel && <Check className="h-3 w-3" />}</span>
                  <span className={cn('inline-flex h-5 w-5 shrink-0 items-center justify-center rounded-full text-[9px] font-semibold text-white', hueFor(u.fullName))}>{initialsOf(u.fullName)}</span>
                  <span className="truncate">{u.fullName}</span>
                </button>) })}
            {q === '' && all.length > 12 && <div className="px-3 py-1.5 text-[10px] italic text-muted-foreground">Showing first 12 — type to search all</div>}
          </div>
        </div>
      )}
      {value.length > 0 && (
        <div className="mt-2 flex flex-wrap gap-1.5">
          {value.map(id => { const nm = nameOf(id); return (
            <span key={id} className="inline-flex items-center gap-1.5 rounded-full border py-0.5 pl-0.5 pr-2 text-[11px]" style={{ borderColor: 'var(--color-border)' }}>
              <span className={cn('inline-flex h-5 w-5 items-center justify-center rounded-full text-[9px] font-semibold text-white', hueFor(nm))}>{initialsOf(nm)}</span>
              <span className="max-w-[150px] truncate text-foreground">{nm}</span>
              <button type="button" onClick={() => onChange(value.filter(x => x !== id))} className="text-muted-foreground hover:text-destructive cursor-pointer"><X className="h-3 w-3" /></button>
            </span>) })}
        </div>
      )}
    </div>
  )
}

function ModalToggle({ label, hint, on, set }: { label: string; hint: string; on: boolean; set: (v: boolean) => void }) {
  return (
    <div className="flex items-center justify-between rounded-lg border p-3" style={{ borderColor: 'var(--color-border)' }}>
      <div><p className="text-[12px] font-medium text-foreground">{label}</p><p className="text-[10px] text-muted-foreground">{hint}</p></div>
      <button onClick={() => set(!on)} className={cn('w-9 h-5 rounded-full relative cursor-pointer transition-colors shrink-0', on ? 'bg-success' : 'bg-muted-foreground/30')}>
        <div className={cn('absolute top-0.5 w-4 h-4 rounded-full bg-white shadow transition-transform', on ? 'translate-x-4' : 'translate-x-0.5')} />
      </button>
    </div>
  )
}

// Add/Edit a predefined task. Auto-create + requires-approval are per-task flags
// (fine-grained, set here — no longer "first task always needs approval").
function TaskModal({ open, task, path, onSave, onClose, busy }: {
  open: boolean; task: PTask | null; path: { sectionId: number; mainCat: string; subCat: string; item: string } | null
  onSave: (f: TaskForm) => void; onClose: () => void; busy: boolean
}) {
  const toast = useToast()
  // Seed id→name for the currently-assigned users so their chips show real names before any fetch.
  const seed: Record<number, string> = {}
  if (task?.assigneeIds && task?.assignees) {
    const ids = task.assigneeIds.split(',').map(Number)
    const nms = task.assignees.split(',').map(s => s.trim())
    ids.forEach((id, i) => { if (!Number.isNaN(id) && nms[i]) seed[id] = nms[i] })
  }
  const empty: TaskForm = { taskName: '', isMandatory: true, autoCreate: false, requiresApproval: false, attachmentsRequired: false, slaDays: 1, priority: 'Normal', assigneeIds: [], approverIds: [] }
  const [f, setF] = useState<TaskForm>(empty)
  // Approvers are per-ITEM (shared by all approval tasks of the item); loaded on open.
  const [apprSeed, setApprSeed] = useState<Record<number, string>>({})
  useEffect(() => {
    if (!open) return
    setF(task
      ? { taskName: task.taskName, isMandatory: task.isMandatory, autoCreate: task.autoCreate, requiresApproval: task.requiresApproval, attachmentsRequired: task.attachmentsRequired, slaDays: task.slaDays || 1, priority: task.priority || 'Normal', assigneeIds: task.assigneeIds ? task.assigneeIds.split(',').map(Number).filter(n => !Number.isNaN(n)) : [], approverIds: [] }
      : empty)
    // Load the item's current approver pool.
    if (path) {
      const q = new URLSearchParams({ sectionId: String(path.sectionId), mainCat: path.mainCat, subCat: path.subCat, item: path.item })
      api.get<{ data: { userId: number; fullName: string }[] }>(`/admin/finance-config/approvers/by-item?${q}`)
        .then(r => { const list = r.data || []; setF(p => ({ ...p, approverIds: list.map(x => x.userId) })); setApprSeed(Object.fromEntries(list.map(x => [x.userId, x.fullName]))) })
        .catch(() => {})
    }
  }, [open, task, path]) // eslint-disable-line
  if (!open) return null
  return (
    <div className="fixed inset-0 z-[100] flex items-center justify-center bg-black/40 p-4" onMouseDown={onClose}>
      <div className="w-full max-w-2xl rounded-2xl bg-card shadow-2xl overflow-hidden max-h-[92vh] flex flex-col" onMouseDown={e => e.stopPropagation()}>
        <div className="px-6 py-4 border-b" style={{ borderColor: 'var(--color-border)' }}>
          <p className="text-[16px] font-semibold text-foreground tracking-tight">{task ? 'Edit Task' : 'Add Task'}</p>
          {path
            ? <p className="mt-0.5 text-[11px] text-muted-foreground truncate">{path.mainCat} <span className="opacity-40">/</span> {path.subCat} <span className="opacity-40">/</span> {path.item}</p>
            : <p className="mt-0.5 text-[11px] text-muted-foreground">New tickets auto-assign this task to the people below; approval routes to the approver pool.</p>}
        </div>
        <div className="px-6 py-5 space-y-6 overflow-y-auto">
          <div><Label required>Task name</Label><Input value={f.taskName} onChange={e => setF(p => ({ ...p, taskName: e.target.value }))} placeholder="e.g. Vendor Reconciliation" /></div>

          {/* Behaviour flags — two balanced columns */}
          <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
            <ModalToggle label="Mandatory" hint="A required task for this item (vs optional one-click)" on={f.isMandatory} set={v => setF(p => ({ ...p, isMandatory: v }))} />
            <ModalToggle label="Auto-create on ticket open" hint="Spawn this task automatically when a ticket is raised" on={f.autoCreate} set={v => setF(p => ({ ...p, autoCreate: v }))} />
            <ModalToggle label="Requires approval" hint="Completing it goes for approval (by the approver pool)" on={f.requiresApproval} set={v => setF(p => ({ ...p, requiresApproval: v }))} />
            <ModalToggle label="Attachment required" hint="A file must be uploaded before it can be completed" on={f.attachmentsRequired} set={v => setF(p => ({ ...p, attachmentsRequired: v }))} />
          </div>

          <div className="grid grid-cols-2 gap-4">
            <div><Label>SLA (days)</Label><Input type="number" min={0} value={f.slaDays} onChange={e => setF(p => ({ ...p, slaDays: Number(e.target.value) }))} /></div>
            <div><Label>Priority</Label><SearchableSelect value={f.priority} onChange={v => setF(p => ({ ...p, priority: v }))} options={[{ value: 'Low', label: 'Low' }, { value: 'Normal', label: 'Normal' }, { value: 'High', label: 'High' }]} /></div>
          </div>

          {/* People — assignees and approvers side by side */}
          <div className="pt-1 border-t" style={{ borderColor: 'var(--color-border)' }}>
            <div className="grid grid-cols-1 sm:grid-cols-2 gap-x-5 gap-y-4 pt-4">
              <div>
                <div className="mb-1.5 flex items-center gap-1.5"><Users className="h-3.5 w-3.5 text-gold" /><Label className="mb-0">Assignees</Label></div>
                <AssigneePicker value={f.assigneeIds} onChange={ids => setF(p => ({ ...p, assigneeIds: ids }))} seedNames={seed} dropUp />
                <p className="mt-1.5 text-[10px] text-muted-foreground">New tickets round-robin the task across this pool.</p>
              </div>
              <div>
                <div className="mb-1.5 flex items-center gap-1.5"><ShieldCheck className="h-3.5 w-3.5 text-amber-500" /><Label className="mb-0">Approvers</Label></div>
                <AssigneePicker value={f.approverIds} onChange={ids => setF(p => ({ ...p, approverIds: ids }))} seedNames={apprSeed} dropUp disabled={!f.requiresApproval} />
                <p className="mt-1.5 text-[10px] text-muted-foreground">{f.requiresApproval ? 'Any one of them can approve on completion. At least one is required.' : 'Turn on "Requires approval" to route this task through an approver.'}</p>
              </div>
            </div>
          </div>
        </div>
        <div className="px-6 py-4 border-t flex justify-end gap-2" style={{ borderColor: 'var(--color-border)' }}>
          <Button variant="outline" size="sm" onClick={onClose}>Cancel</Button>
          <Button size="sm" disabled={busy || !f.taskName.trim()} onClick={() => {
            // Requires-approval can't stand without an approver pool — coerce it off.
            if (f.requiresApproval && f.approverIds.length === 0) {
              toast.info('Add at least one approver, or turn off "Requires approval".')
              onSave({ ...f, requiresApproval: false })
            } else onSave(f)
          }}>Save</Button>
        </div>
      </div>
    </div>
  )
}

// Edit a Category / Sub-Category / Item node: rename, enable-disable, and whether raising a
// ticket here requires an attachment. No delete (disabling hides it from ticket creation).
// Every save is audited server-side. Saving cascades to every leaf beneath the node.
function NodeEditModal({ open, levelLabel, initialName, initialAttach, onSave, onClose, busy }: {
  open: boolean; levelLabel: string; initialName: string; initialAttach: AttachState
  onSave: (newName: string, isActive: boolean, attachmentsRequired: boolean | undefined) => void; onClose: () => void; busy: boolean
}) {
  const [name, setName] = useState('')
  const [active, setActive] = useState(true)
  const [attach, setAttach] = useState(false)
  // A node can be MIXED beneath: some items require an attachment, some do not. The toggle can
  // only show on/off, so an untouched toggle must send NOTHING (the SP treats null as "not part
  // of this edit"). Otherwise renaming a mixed category would silently clear the flag on every
  // leaf under it | 232 rows for AP / PAYMENTS.
  const [attachTouched, setAttachTouched] = useState(false)
  useEffect(() => {
    if (open) { setName(initialName); setActive(true); setAttach(initialAttach === 'all'); setAttachTouched(false) }
  }, [open, initialName, initialAttach])
  if (!open) return null
  return (
    <div className="fixed inset-0 z-[100] flex items-center justify-center bg-black/40 p-4" onMouseDown={onClose}>
      <div className="w-full max-w-sm rounded-xl bg-card shadow-2xl overflow-hidden" onMouseDown={e => e.stopPropagation()}>
        <div className="px-5 py-3 border-b" style={{ borderColor: 'var(--color-border)' }}><p className="text-[15px] font-semibold text-foreground">Edit {levelLabel}</p><p className="text-[11px] text-muted-foreground">Renames apply across all business units. No delete.</p></div>
        <div className="p-5 space-y-3">
          <div><Label required>Name</Label><Input value={name} onChange={e => setName(e.target.value)} /></div>
          <ModalToggle label="Active" hint="Disabled nodes are hidden from ticket creation" on={active} set={setActive} />
          <ModalToggle
            label="Attachment required"
            hint={initialAttach === 'some' && !attachTouched
              ? 'Mixed beneath this node. Leave untouched to keep it that way, or set it to apply to all.'
              : initialAttach === 'some'
                ? `Will apply "${attach ? 'required' : 'optional'}" to every item beneath this node.`
                : 'Require a file when raising a ticket here'}
            on={attach} set={v => { setAttach(v); setAttachTouched(true) }} />
        </div>
        <div className="px-5 py-3 border-t flex justify-end gap-2" style={{ borderColor: 'var(--color-border)' }}>
          <Button variant="outline" size="sm" onClick={onClose}>Cancel</Button>
          <Button size="sm" disabled={busy || !name.trim()} onClick={() => onSave(name.trim(), active, attachTouched ? attach : undefined)}>Save</Button>
        </div>
      </div>
    </div>
  )
}

// Multi-BU picker for the "add node" flow: choose one OR MANY business units, so a new
// sub-category / item / task can be created for several BUs in one go (the add endpoint
// loops the insert per BU server-side). Dropdown with search + checkboxes + Select-all.
function BuMultiSelect({ bus, value, onChange }: { bus: BU[]; value: number[]; onChange: (v: number[]) => void }) {
  const [open, setOpen] = useState(false)
  const [query, setQuery] = useState('')
  const ref = useRef<HTMLDivElement>(null)
  useEffect(() => {
    if (!open) return
    const h = (e: MouseEvent) => { if (ref.current && !ref.current.contains(e.target as Node)) { setOpen(false); setQuery('') } }
    document.addEventListener('mousedown', h)
    return () => document.removeEventListener('mousedown', h)
  }, [open])
  const q = query.trim().toLowerCase()
  const opts = q ? bus.filter(b => b.name.toLowerCase().includes(q)) : bus
  const toggle = (id: number) => onChange(value.includes(id) ? value.filter(x => x !== id) : [...value, id])
  const label = value.length === 0 ? 'Business Unit(s) — needed only to add'
    : value.length === 1 ? (bus.find(b => b.id === value[0])?.name || '1 selected')
    : `${value.length} business units`
  return (
    <div ref={ref} className="relative w-[280px]">
      <button type="button" onClick={() => setOpen(o => !o)}
        className="flex h-9 w-full items-center justify-between gap-2 rounded-lg border border-input bg-card px-3 text-[13px] shadow-sm transition-all hover:border-muted-foreground/30 focus:outline-none focus:ring-2 focus:ring-gold/20 focus:border-gold cursor-pointer">
        <span className="flex items-center gap-2 min-w-0"><Building2 className="h-3.5 w-3.5 text-muted-foreground shrink-0" /><span className={cn('truncate text-left', value.length ? 'text-foreground' : 'text-muted-foreground')}>{label}</span></span>
        <span className="flex items-center gap-1 shrink-0">
          {value.length > 0 && <span className="rounded-full bg-gold/15 text-gold text-[10px] font-semibold px-1.5 py-0.5 tabular-nums">{value.length}</span>}
          <ChevronDown className={cn('h-3.5 w-3.5 text-muted-foreground transition-transform', open && 'rotate-180')} />
        </span>
      </button>
      {open && (
        <div className="absolute z-50 mt-1 w-full rounded-lg border bg-card shadow-lg overflow-hidden" style={{ borderColor: 'var(--color-border)' }}>
          <div className="flex items-center gap-2 px-3 py-2 border-b" style={{ borderColor: 'var(--color-border)' }}>
            <Search className="h-3.5 w-3.5 text-muted-foreground shrink-0" />
            <input autoFocus type="text" value={query} onChange={e => setQuery(e.target.value)} placeholder="Search business units…"
              className="flex-1 bg-transparent text-[13px] outline-none placeholder:text-muted-foreground/60 text-foreground" />
          </div>
          <div className="flex items-center justify-between px-3 py-1.5 border-b text-[11px]" style={{ borderColor: 'var(--color-border)' }}>
            <button type="button" onClick={() => onChange(bus.map(b => b.id))} className="text-gold hover:underline cursor-pointer">Select all ({bus.length})</button>
            {value.length > 0 && <button type="button" onClick={() => onChange([])} className="text-muted-foreground hover:text-destructive cursor-pointer">Clear</button>}
          </div>
          <div className="max-h-56 overflow-auto py-1">
            {opts.length === 0
              ? <div className="px-3 py-3 text-center text-[12px] text-muted-foreground">No matches</div>
              : opts.map(b => { const sel = value.includes(b.id); return (
                <button key={b.id} type="button" onClick={() => toggle(b.id)}
                  className={cn('flex w-full items-center gap-2 px-3 py-1.5 text-left text-[13px] transition-colors cursor-pointer hover:bg-accent/10', sel && 'text-gold font-medium')}>
                  <span className={cn('flex h-4 w-4 items-center justify-center rounded border shrink-0', sel ? 'bg-gold border-gold text-white' : 'border-input')}>{sel && <Check className="h-3 w-3" />}</span>
                  <span className="truncate">{b.name}</span>
                </button>) })}
          </div>
        </div>
      )}
    </div>
  )
}

// Recursive miller-column: only the top level (Section) shows first; clicking a
// node reveals the next level, with a placeholder for the level after. Browsing
// is BU-agnostic (union across BUs). A Business Unit is required only to ADD a
// node (a new node is written to both trees server-side).
export function TaxonomyManagement({ onChanged }: { onChanged?: () => void }) {
  const toast = useToast()
  const [bus, setBus] = useState<BU[]>([])
  const [buIds, setBuIds] = useState<number[]>([])
  const [sections, setSections] = useState<Section[]>([])
  const [sec, setSec] = useState<Section | null>(null)
  const [cats, setCats] = useState<TaxNode[]>([]); const [cat, setCat] = useState('')
  const [subs, setSubs] = useState<TaxNode[]>([]); const [sub, setSub] = useState('')
  const [items, setItems] = useState<TaxNode[]>([])
  const [load, setLoad] = useState({ cats: false, subs: false, items: false })
  const [add, setAdd] = useState<AddLevel>('')
  const [d, setD] = useState({ code: '', name: '', cat: '', sub: '', item: '' })
  const [busy, setBusy] = useState(false)
  const [item, setItem] = useState('')
  const [tasks, setTasks] = useState<PTask[]>([])
  const [tasksLoading, setTasksLoading] = useState(false)
  // Per-item flag: whether the ticket-side "Add Task" button is allowed for this item.
  const [allowTasks, setAllowTasks] = useState(true)
  const [allowBusy, setAllowBusy] = useState(false)
  const [taskModal, setTaskModal] = useState<{ open: boolean; task: PTask | null }>({ open: false, task: null })
  const [nodeEdit, setNodeEdit] = useState<{ open: boolean; level: 'cat' | 'sub' | 'item'; mainCat: string; subCat?: string; item?: string; name: string; attach: AttachState }>({ open: false, level: 'cat', mainCat: '', name: '', attach: 'none' })
  // Per-section "Allowed BUs" editor (controls which BUs see the section in Create Ticket).
  const [sbu, setSbu] = useState<{ open: boolean; section: Section | null; rows: SectionBu[]; loading: boolean; saving: number | null }>({ open: false, section: null, rows: [], loading: false, saving: null })
  const [sbuQuery, setSbuQuery] = useState('')

  const setAllSectionBUs = async (allow: boolean) => {
    const sec = sbu.section; if (!sec) return
    const toChange = sbu.rows.filter(r => r.isAllowed !== allow)
    setSbu(p => ({ ...p, rows: p.rows.map(r => ({ ...r, isAllowed: allow })) }))
    for (const b of toChange) { try { await api.post('/admin/finance-config/section-bus/set', { sectionId: sec.sectionId, businessUnitId: b.businessUnitId, isAllowed: allow }) } catch {} }
    onChanged?.()
  }

  const openSectionBUs = async (key: string) => {
    const s = sections.find(x => String(x.sectionId) === key); if (!s) return
    setSbuQuery('')
    setSbu({ open: true, section: s, rows: [], loading: true, saving: null })
    try { const r = await api.get<{ data: SectionBu[] }>(`/admin/finance-config/section-bus?sectionId=${s.sectionId}`); setSbu(p => ({ ...p, rows: r.data || [], loading: false })) }
    catch { setSbu(p => ({ ...p, loading: false })) }
  }
  const toggleSectionBU = async (bu: SectionBu) => {
    if (!sbu.section) return
    const next = !bu.isAllowed
    setSbu(p => ({ ...p, saving: bu.businessUnitId, rows: p.rows.map(r => r.businessUnitId === bu.businessUnitId ? { ...r, isAllowed: next } : r) }))
    try { await api.post('/admin/finance-config/section-bus/set', { sectionId: sbu.section.sectionId, businessUnitId: bu.businessUnitId, isAllowed: next }); onChanged?.() }
    catch { setSbu(p => ({ ...p, rows: p.rows.map(r => r.businessUnitId === bu.businessUnitId ? { ...r, isAllowed: bu.isAllowed } : r) })); toast.error('Could not update') }
    finally { setSbu(p => ({ ...p, saving: null })) }
  }

  const browse = (sectionId: number, mainCat?: string, subCat?: string) => {
    const q = new URLSearchParams({ sectionId: String(sectionId) })
    if (mainCat) q.set('mainCat', mainCat); if (subCat) q.set('subCat', subCat)
    return api.get<{ data: TaxNode[] }>(`/admin/finance-config/taxonomy/browse?${q}`).then(r => r.data || [])
  }
  const loadSections = useCallback(() => api.get<{ data: Section[] }>('/admin/finance-config/sections').then(r => setSections(r.data || [])).catch(() => {}), [])
  useEffect(() => { loadSections(); api.get<{ data: BU[] }>('/lookup/business-units').then(r => setBus(r.data || [])).catch(() => {}) }, [loadSections])

  const loadCats = useCallback(async () => {
    if (!sec) { setCats([]); return }
    setLoad(l => ({ ...l, cats: true }))
    try { setCats(await browse(sec.sectionId)) } catch { setCats([]) } finally { setLoad(l => ({ ...l, cats: false })) }
  }, [sec])
  const loadSubs = useCallback(async () => {
    if (!sec || !cat) { setSubs([]); return }
    setLoad(l => ({ ...l, subs: true }))
    try { setSubs(await browse(sec.sectionId, cat)) } catch { setSubs([]) } finally { setLoad(l => ({ ...l, subs: false })) }
  }, [sec, cat])
  const loadItems = useCallback(async () => {
    if (!sec || !cat || !sub) { setItems([]); return }
    setLoad(l => ({ ...l, items: true }))
    try { setItems(await browse(sec.sectionId, cat, sub)) } catch { setItems([]) } finally { setLoad(l => ({ ...l, items: false })) }
  }, [sec, cat, sub])

  // Tasks are item-level (BU-agnostic): one definition across all the item's BU
  // nodes. No BU needed to view/edit — only the approver varies per BU (Approvers tab).
  const loadTasks = useCallback(async () => {
    if (!sec || !cat || !sub || !item) { setTasks([]); setAllowTasks(true); return }
    setTasksLoading(true)
    try {
      const q = new URLSearchParams({ sectionId: String(sec.sectionId), mainCat: cat, subCat: sub, item })
      const [t, a] = await Promise.all([
        api.get<{ data: PTask[] }>(`/admin/finance-config/tasks-by-item?${q}`),
        api.get<{ data: boolean }>(`/admin/finance-config/taxonomy/item/allow-tasks?${q}`),
      ])
      setTasks(t.data || []); setAllowTasks(a.data !== false)
    } catch { setTasks([]) } finally { setTasksLoading(false) }
  }, [sec, cat, sub, item])

  // Toggle whether end-users see the "Add Task" button on tickets for this item.
  const toggleAllowTasks = async () => {
    if (!sec || !cat || !sub || !item) return
    const next = !allowTasks
    setAllowBusy(true)
    try {
      await api.post('/admin/finance-config/taxonomy/item/allow-tasks', { sectionId: sec.sectionId, mainCat: cat, subCat: sub, item, allow: next })
      setAllowTasks(next)
      toast.success(next ? 'Add Task enabled for this item' : 'Add Task hidden on tickets for this item')
      onChanged?.()
    } catch { toast.error('Could not update the Add Task setting') } finally { setAllowBusy(false) }
  }

  useEffect(() => { setCat(''); setSub(''); setItem(''); setSubs([]); setItems([]); setAdd(''); loadCats() }, [sec, loadCats])
  useEffect(() => { setSub(''); setItem(''); setItems([]); loadSubs() }, [cat, loadSubs])
  useEffect(() => { setItem(''); loadItems() }, [sub, loadItems])
  useEffect(() => { loadTasks() }, [item, loadTasks])

  const closeAdd = () => { setAdd(''); setD({ code: '', name: '', cat: '', sub: '', item: '' }) }
  const refresh = () => { loadCats(); loadSubs(); loadItems() }

  const saveTask = async (f: TaskForm) => {
    if (!sec || !cat || !sub || !item) return
    setBusy(true)
    try {
      await api.post('/admin/finance-config/tasks-by-item/set', {
        sectionId: sec.sectionId, mainCat: cat, subCat: sub, item,
        prevTaskName: taskModal.task?.taskName ?? null, taskName: f.taskName.trim(),
        isMandatory: f.isMandatory, autoCreate: f.autoCreate, requiresApproval: f.requiresApproval, attachmentsRequired: f.attachmentsRequired, slaDays: Number(f.slaDays) || 0, priority: f.priority,
        assigneeIds: f.assigneeIds.join(','),
      })
      // Persist the item's task-approver pool (shared by all its approval tasks, cascaded across BUs).
      try {
        await api.post('/admin/finance-config/approvers/by-item/set-many', {
          sectionId: sec.sectionId, mainCat: cat, subCat: sub, item, userIds: f.approverIds,
        })
      } catch { /* non-fatal: the task itself saved */ }
      toast.success('Task saved'); setTaskModal({ open: false, task: null }); loadTasks(); onChanged?.()
    } catch (e) { toast.error(e instanceof Error ? e.message : 'Could not save task') } finally { setBusy(false) }
  }

  // Quick inline flip of a single flag on a task chip (Requires-Approval / Attachment-required),
  // without opening the Edit modal. Re-saves the task with its current values + the flipped flag.
  const quickToggleTask = async (t: PTask, field: 'requiresApproval' | 'attachmentsRequired') => {
    if (!sec || !cat || !sub || !item) return
    setBusy(true)
    try {
      await api.post('/admin/finance-config/tasks-by-item/set', {
        sectionId: sec.sectionId, mainCat: cat, subCat: sub, item,
        prevTaskName: t.taskName, taskName: t.taskName,
        isMandatory: t.isMandatory, autoCreate: t.autoCreate,
        requiresApproval: field === 'requiresApproval' ? !t.requiresApproval : t.requiresApproval,
        attachmentsRequired: field === 'attachmentsRequired' ? !t.attachmentsRequired : t.attachmentsRequired,
        slaDays: Number(t.slaDays) || 0, priority: t.priority || 'Normal',
      })
      loadTasks(); onChanged?.()
    } catch (e) { toast.error(e instanceof Error ? e.message : 'Could not update task') } finally { setBusy(false) }
  }
  const removeTask = async (t: PTask) => {
    if (!sec || !cat || !sub || !item) return
    setBusy(true)
    try { await api.post('/admin/finance-config/tasks-by-item/remove', { sectionId: sec.sectionId, mainCat: cat, subCat: sub, item, taskName: t.taskName }); toast.success('Task removed'); loadTasks(); onChanged?.() }
    catch { toast.error('Could not remove task') } finally { setBusy(false) }
  }

  // Edit (rename / enable-disable) a category/sub/item node. No delete.
  const attachFor = (list: TaxNode[], name: string): AttachState => {
    const n = list.find(x => x.name === name)
    return n ? attachOf(n) : 'none'
  }
  const openCatEdit = (name: string) => setNodeEdit({ open: true, level: 'cat', mainCat: name, name, attach: attachFor(cats, name) })
  const openSubEdit = (name: string) => setNodeEdit({ open: true, level: 'sub', mainCat: cat, subCat: name, name, attach: attachFor(subs, name) })
  const openItemEdit = (name: string) => setNodeEdit({ open: true, level: 'item', mainCat: cat, subCat: sub, item: name, name, attach: attachFor(items, name) })
  const saveNodeEdit = async (newName: string, isActive: boolean, attachmentsRequired: boolean | undefined) => {
    if (!sec) return
    setBusy(true)
    try {
      await api.post('/admin/finance-config/taxonomy/node/edit', {
        sectionId: sec.sectionId, level: nodeEdit.level, mainCat: nodeEdit.mainCat,
        subCat: nodeEdit.subCat ?? null, item: nodeEdit.item ?? null, newName, isActive,
        // undefined => omitted from the JSON => @AttachmentsRequired stays NULL => no change.
        attachmentsRequired: attachmentsRequired ?? null,
      })
      toast.success('Saved'); setNodeEdit(p => ({ ...p, open: false }))
      // Names may have changed / node disabled — refresh and clear that level's selection.
      if (nodeEdit.level === 'cat') { setCat(''); loadCats() }
      else if (nodeEdit.level === 'sub') { setSub(''); loadSubs() }
      else { setItem(''); loadItems() }
      onChanged?.()
    } catch (e) { toast.error(e instanceof Error ? e.message : 'Could not save') } finally { setBusy(false) }
  }

  const submit = async () => {
    setBusy(true)
    try {
      if (add === 'section') {
        if (!d.code.trim()) throw new Error('Section code is required')
        await api.post('/admin/finance-config/sections/add', { code: d.code.trim(), name: d.name.trim() || null })
        toast.success('Section added'); closeAdd(); await loadSections(); onChanged?.(); return
      }
      if (!buIds.length) throw new Error('Select at least one Business Unit (top) to add')
      if (!sec) throw new Error('Select a Section first')
      const mainCat = add === 'cat' ? d.cat : cat
      const subCat = add === 'item' ? sub : d.sub
      if (!mainCat.trim() || !subCat.trim() || !d.item.trim()) throw new Error('Category, sub-category and item are all required')
      await api.post('/admin/finance-config/taxonomy/add', {
        sectionId: sec.sectionId, businessUnitIds: buIds,
        mainCatName: mainCat.trim(), subCatName: subCat.trim(), itemName: d.item.trim(), slaDays: null, attachmentsRequired: false,
      })
      toast.success(buIds.length > 1 ? `Added to taxonomy for ${buIds.length} business units` : 'Added to taxonomy'); closeAdd(); refresh(); onChanged?.()
    } catch (e) { toast.error(e instanceof Error ? e.message : 'Could not add') } finally { setBusy(false) }
  }

  const fld = (ph: string, val: string, set: (v: string) => void) => <Input value={val} onChange={e => set(e.target.value)} placeholder={ph} className="h-8 text-[12px]" />
  const saveCancel = (
    <div className="flex gap-1.5 pt-1">
      <Button size="sm" onClick={submit} disabled={busy} className="h-7 px-2 flex-1 gap-1"><Check className="h-3.5 w-3.5" /> Save</Button>
      <Button size="sm" variant="outline" onClick={closeAdd} className="h-7 px-2"><X className="h-3.5 w-3.5" /></Button>
    </div>
  )
  const buNote = buIds.length === 0 && <p className="text-[10px] text-amber-600 px-0.5">Pick at least one Business Unit above to add.</p>
  const placeholder = (text: string) => (
    <div className="flex-1 flex flex-col items-center justify-center text-center px-6" style={{ minHeight: 360 }}>
      <ChevronRight className="h-7 w-7 text-muted-foreground/30 mb-2" />
      <p className="text-[13px] text-muted-foreground">{text}</p>
    </div>
  )

  return (
    <div className="space-y-3">
      <div className="flex items-center gap-3 flex-wrap">
        <BuMultiSelect bus={bus} value={buIds} onChange={setBuIds} />
        <p className="text-[12px] text-muted-foreground">Click a Section to drill in. New nodes flow to ticket creation, assignment, approvers and the SLA modal. Pick multiple BUs to add the same node across several at once.</p>
      </div>

      <div className="flex border rounded-lg overflow-x-auto bg-card" style={{ borderColor: 'var(--color-border)', minHeight: 360 }}>
        {/* Section — always shown */}
        <Col title="Section" count={sections.length} empty="No sections"
          items={sections.map(s => ({ key: String(s.sectionId), label: s.code, subtitle: s.name }))}
          selectedKey={sec ? String(sec.sectionId) : undefined}
          onSelect={k => setSec(sections.find(s => String(s.sectionId) === k) || null)}
          onEdit={openSectionBUs}
          footer={add === 'section'
            ? <div className="space-y-1 p-0.5">{fld('Code e.g. TR', d.code, v => setD(p => ({ ...p, code: v.toUpperCase() })))}{fld('Name (optional)', d.name, v => setD(p => ({ ...p, name: v })))}{saveCancel}</div>
            : <AddBtn label="Add Section" onClick={() => { closeAdd(); setAdd('section') }} />} />

        {/* Category — only after a Section is picked */}
        {sec && <Col title="Category" count={cats.length} loading={load.cats} empty="No categories"
          items={cats.map(c => ({ key: c.name, label: c.name, attach: attachOf(c) }))} selectedKey={cat || undefined} onSelect={setCat} onEdit={openCatEdit}
          footer={add === 'cat'
            ? <div className="space-y-1 p-0.5">{buNote}{fld('New category', d.cat, v => setD(p => ({ ...p, cat: v })))}{fld('First sub-category', d.sub, v => setD(p => ({ ...p, sub: v })))}{fld('First item', d.item, v => setD(p => ({ ...p, item: v })))}{saveCancel}</div>
            : <AddBtn label="Add Category" onClick={() => { closeAdd(); setAdd('cat') }} />} />}

        {/* Sub-Category — only after a Category is picked */}
        {sec && cat && <Col title="Sub-Category" count={subs.length} loading={load.subs} empty="No sub-categories"
          items={subs.map(s => ({ key: s.name, label: s.name, attach: attachOf(s) }))} selectedKey={sub || undefined} onSelect={setSub} onEdit={openSubEdit}
          footer={add === 'sub'
            ? <div className="space-y-1 p-0.5">{buNote}{fld('New sub-category', d.sub, v => setD(p => ({ ...p, sub: v })))}{fld('First item', d.item, v => setD(p => ({ ...p, item: v })))}{saveCancel}</div>
            : <AddBtn label="Add Sub-Category" onClick={() => { closeAdd(); setAdd('sub') }} />} />}

        {/* Item — only after a Sub-Category is picked */}
        {sec && cat && sub && <Col title="Item" count={items.length} loading={load.items} empty="No items"
          items={items.map(i => ({ key: i.name, label: i.name, attach: attachOf(i) }))} selectedKey={item || undefined} onSelect={setItem} onEdit={openItemEdit}
          footer={add === 'item'
            ? <div className="space-y-1 p-0.5">{buNote}{fld('New item', d.item, v => setD(p => ({ ...p, item: v })))}{saveCancel}</div>
            : <AddBtn label="Add Item" onClick={() => { closeAdd(); setAdd('item') }} />} />}

        {/* Tasks — only after an Item is picked (per-BU; needs a BU selected) */}
        {sec && cat && sub && item && (
          <div className="flex-1 min-w-[300px] flex flex-col border-l" style={{ borderColor: 'var(--color-border)' }}>
            <div className="px-3 py-2 border-b flex items-center justify-between bg-card" style={{ borderColor: 'var(--color-border)' }}>
              <span className="text-[11px] font-semibold uppercase tracking-wider text-muted-foreground">Tasks</span>
              <span className="text-[10px] text-muted-foreground tabular-nums rounded-full bg-accent/10 px-1.5">{tasks.length}</span>
            </div>
            {/* Per-item control: show/hide the "Add Task" button on tickets for this item */}
            <div className="px-3 py-2 border-b flex items-center justify-between gap-3 bg-card/60" style={{ borderColor: 'var(--color-border)' }}>
              <div className="min-w-0">
                <p className="text-[12px] font-medium text-foreground">Allow adding tasks</p>
                <p className="text-[10px] text-muted-foreground leading-tight">Shows the “Add Task” button on tickets for this item</p>
              </div>
              <button type="button" onClick={toggleAllowTasks} disabled={allowBusy}
                title={allowTasks ? 'Disable Add Task for this item' : 'Enable Add Task for this item'}
                className={cn('relative inline-flex h-5 w-9 shrink-0 items-center rounded-full transition-colors cursor-pointer',
                  allowTasks ? 'bg-emerald-500' : 'bg-slate-300 dark:bg-slate-600', allowBusy && 'opacity-50 cursor-wait')}>
                <span className={cn('inline-block h-4 w-4 transform rounded-full bg-white shadow transition-transform', allowTasks ? 'translate-x-4' : 'translate-x-0.5')} />
              </button>
            </div>
            <div className="flex-1 overflow-auto p-2 space-y-1.5" style={{ maxHeight: 440 }}>
              {tasksLoading ? <p className="px-2 py-3 text-[12px] text-muted-foreground">Loading…</p>
                : tasks.length ? tasks.map((t, i) => (
                  <div key={t.predefinedTaskId} className="rounded-lg border p-2.5" style={{ borderColor: 'var(--color-border)' }}>
                    <div className="flex items-start justify-between gap-2">
                      <div className="min-w-0">
                        <p className="text-[13px] font-medium text-foreground">{i + 1}. {t.taskName}</p>
                        <div className="flex flex-wrap gap-1 mt-1 text-[10px]">
                          <span className={cn('rounded-full px-1.5 py-0.5', t.isMandatory ? 'bg-slate-200 text-slate-700 dark:bg-slate-700/40 dark:text-slate-200' : 'bg-slate-100 text-slate-500')}>{t.isMandatory ? 'Mandatory' : 'Optional'}</span>
                          {t.autoCreate && <span className="rounded-full px-1.5 py-0.5 bg-blue-100 text-blue-700 dark:bg-blue-950/40 dark:text-blue-300">Auto-create</span>}
                          {t.requiresApproval && <span className="rounded-full px-1.5 py-0.5 bg-amber-100 text-amber-700 dark:bg-amber-950/40 dark:text-amber-300">Needs approval</span>}
                          {t.attachmentsRequired && <span className="rounded-full px-1.5 py-0.5 bg-emerald-100 text-emerald-700 dark:bg-emerald-950/40 dark:text-emerald-300">Attachment required</span>}
                          {t.slaDays > 0 && <span className="rounded-full px-1.5 py-0.5 bg-accent/10 text-muted-foreground">{t.slaDays}d</span>}
                          {t.priority && <span className="rounded-full px-1.5 py-0.5 bg-accent/10 text-muted-foreground">{t.priority}</span>}
                        </div>
                      </div>
                      <div className="flex gap-1 shrink-0">
                        <button onClick={() => quickToggleTask(t, 'requiresApproval')} disabled={busy} title={t.requiresApproval ? 'Approval required — click to turn OFF' : 'Click to require approval'}
                          className={cn('p-1.5 rounded-md cursor-pointer transition-colors', t.requiresApproval ? 'bg-amber-100 text-amber-700 dark:bg-amber-950/40 dark:text-amber-300' : 'text-muted-foreground hover:bg-accent/10 hover:text-foreground')}><ShieldCheck className="h-3.5 w-3.5" /></button>
                        <button onClick={() => quickToggleTask(t, 'attachmentsRequired')} disabled={busy} title={t.attachmentsRequired ? 'Attachment required — click to turn OFF' : 'Click to require an attachment to complete'}
                          className={cn('p-1.5 rounded-md cursor-pointer transition-colors', t.attachmentsRequired ? 'bg-emerald-100 text-emerald-700 dark:bg-emerald-950/40 dark:text-emerald-300' : 'text-muted-foreground hover:bg-accent/10 hover:text-foreground')}><Paperclip className="h-3.5 w-3.5" /></button>
                        <button onClick={() => setTaskModal({ open: true, task: t })} title="Edit" className="p-1.5 rounded-md hover:bg-accent/10 text-muted-foreground hover:text-foreground cursor-pointer"><Edit2 className="h-3.5 w-3.5" /></button>
                        <button onClick={() => removeTask(t)} title="Remove" className="p-1.5 rounded-md hover:bg-destructive/10 text-muted-foreground hover:text-destructive cursor-pointer"><Trash2 className="h-3.5 w-3.5" /></button>
                      </div>
                    </div>
                  </div>
                ))
                : <p className="px-2 py-6 text-center text-[12px] text-muted-foreground italic">No tasks yet for this item.</p>}
            </div>
            <div className="border-t p-1.5 bg-card" style={{ borderColor: 'var(--color-border)' }}>
              <AddBtn label="Add Task" onClick={() => setTaskModal({ open: true, task: null })} />
            </div>
          </div>
        )}

        {/* Next-step placeholder fills the rest */}
        {!sec ? placeholder('Select a section')
          : !cat ? placeholder('Select a category')
          : !sub ? placeholder('Select a sub-category · items will appear here')
          : !item ? placeholder('Select an item · tasks will appear here')
          : null}
      </div>

      <TaskModal open={taskModal.open} task={taskModal.task} path={sec ? { sectionId: sec.sectionId, mainCat: cat, subCat: sub, item } : null} busy={busy} onSave={saveTask} onClose={() => setTaskModal({ open: false, task: null })} />
      <NodeEditModal open={nodeEdit.open} levelLabel={nodeEdit.level === 'cat' ? 'Category' : nodeEdit.level === 'sub' ? 'Sub-Category' : 'Item'} initialName={nodeEdit.name} initialAttach={nodeEdit.attach} busy={busy} onSave={saveNodeEdit} onClose={() => setNodeEdit(p => ({ ...p, open: false }))} />

      {/* Per-section "Allowed BUs" editor (edit icon on a Section row). */}
      {sbu.open && sbu.section && (() => {
        const allowedN = sbu.rows.filter(r => r.isAllowed).length
        const q = sbuQuery.trim().toLowerCase()
        const filtered = q ? sbu.rows.filter(b => b.name.toLowerCase().includes(q) || b.code.toLowerCase().includes(q)) : sbu.rows
        return (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/50 p-4" onClick={() => setSbu(p => ({ ...p, open: false }))}>
          <div className="bg-card rounded-xl w-full max-w-lg shadow-2xl overflow-hidden flex flex-col" style={{ maxHeight: '82vh' }} onClick={e => e.stopPropagation()}>
            {/* Header */}
            <div className="px-5 py-3.5 border-b flex items-start justify-between gap-3" style={{ borderColor: 'var(--color-border)' }}>
              <div className="min-w-0">
                <div className="flex items-center gap-2">
                  <Building2 className="h-4 w-4 text-gold shrink-0" />
                  <p className="text-[15px] font-semibold text-foreground">Allowed Business Units</p>
                  <span className="rounded-md bg-accent/15 text-foreground text-[11px] font-semibold px-1.5 py-0.5">{sbu.section.code}</span>
                </div>
                <p className="text-[11px] text-muted-foreground mt-1">Only enabled BUs can raise tickets in this section. Disabling hides it in Create Ticket for that BU.</p>
              </div>
              <span className="shrink-0 rounded-full bg-success/10 text-success text-[11px] font-semibold px-2.5 py-1 tabular-nums">{allowedN}/{sbu.rows.length}</span>
            </div>
            {/* Search + bulk */}
            <div className="px-4 py-2.5 border-b flex items-center gap-2.5" style={{ borderColor: 'var(--color-border)' }}>
              <div className="relative flex-1">
                <Search className="absolute left-2.5 top-1/2 -translate-y-1/2 h-3.5 w-3.5 text-muted-foreground/50" />
                <Input value={sbuQuery} onChange={e => setSbuQuery(e.target.value)} placeholder="Search business unit…" className="pl-8 h-8 text-[12px]" />
              </div>
              <button onClick={() => setAllSectionBUs(true)} className="text-[11px] font-medium text-success hover:underline cursor-pointer shrink-0">Enable all</button>
              <span className="text-muted-foreground/30">·</span>
              <button onClick={() => setAllSectionBUs(false)} className="text-[11px] font-medium text-muted-foreground hover:underline cursor-pointer shrink-0">None</button>
            </div>
            {/* List */}
            <div className="flex-1 overflow-auto py-1">
              {sbu.loading ? <div className="flex items-center justify-center gap-2 py-10 text-[12px] text-muted-foreground"><Loader2 className="h-4 w-4 animate-spin" /> Loading…</div>
                : filtered.length === 0 ? <p className="py-10 text-center text-[12px] text-muted-foreground">No business unit matches “{sbuQuery}”.</p>
                : filtered.map((b, i) => (
                  <button key={b.businessUnitId} onClick={() => toggleSectionBU(b)} disabled={sbu.saving === b.businessUnitId}
                    className={cn('w-full flex items-center gap-3 px-4 py-2 text-left transition-colors cursor-pointer disabled:opacity-60', b.isAllowed && 'bg-success/[0.04]', 'hover:bg-accent/10')}>
                    <span className="w-6 text-[11px] text-muted-foreground/70 tabular-nums text-right shrink-0">{i + 1}</span>
                    <div className="min-w-0 flex-1">
                      <p className={cn('text-[13px] truncate', b.isAllowed ? 'text-foreground' : 'text-muted-foreground')}>{b.name}</p>
                      <p className="text-[10px] text-muted-foreground/70 tracking-wide">{b.code}</p>
                    </div>
                    {sbu.saving === b.businessUnitId
                      ? <Loader2 className="h-4 w-4 animate-spin text-muted-foreground shrink-0" />
                      : <span className={cn('relative inline-flex h-5 w-9 items-center rounded-full transition-colors shrink-0', b.isAllowed ? 'bg-success' : 'bg-muted-foreground/30')}>
                          <span className={cn('inline-block h-4 w-4 transform rounded-full bg-white shadow transition-transform', b.isAllowed ? 'translate-x-4' : 'translate-x-0.5')} />
                        </span>}
                  </button>
                ))}
            </div>
            {/* Footer */}
            <div className="px-5 py-3 border-t flex items-center justify-between" style={{ borderColor: 'var(--color-border)' }}>
              <span className="text-[11px] text-muted-foreground"><span className="font-semibold text-foreground tabular-nums">{allowedN}</span> of {sbu.rows.length} business units allowed</span>
              <Button size="sm" onClick={() => setSbu(p => ({ ...p, open: false }))}>Done</Button>
            </div>
          </div>
        </div>
        )
      })()}
    </div>
  )
}
