import { useEffect, useState } from 'react'
import { Building2, Plus, Edit2, Trash2, Search, X, AlertCircle } from 'lucide-react'
import { Button } from '@/components/ui/button'
import { Input } from '@/components/ui/input'
import { Card } from '@/components/ui/card'
import { Badge } from '@/components/ui/badge'
import { Label } from '@/components/ui/label'
import { cn } from '@/lib/utils'
import { useDarkMode } from '@/hooks/useDarkMode'
import { useBodyScrollLock } from '@/hooks/useBodyScrollLock'
import { useToast } from '@/components/ui/toast'
import { businessUnitService } from '@/services/businessUnitService'
import type { BusinessUnit } from '@/services/businessUnitService'

// Reused modal shell — mirrors UserManagementPage's local modal so the admin
// section feels consistent. Kept inline rather than promoted to a shared
// component because the modal styling has page-specific tweaks (footer
// alignment, header colour) and pulling it out would require parameterising
// half of it.
function Modal({
  open, onClose, title, subtitle, children, footer, wide,
}: {
  open: boolean
  onClose: () => void
  title: string
  subtitle?: string
  children: React.ReactNode
  footer?: React.ReactNode
  wide?: boolean
}) {
  const isDark = useDarkMode()
  useBodyScrollLock(open)
  if (!open) return null
  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center" style={{ background: 'rgba(0,0,0,0.5)' }} onClick={onClose}>
      <div className={cn('bg-card rounded-xl w-full overflow-hidden shadow-2xl', wide ? 'max-w-[600px]' : 'max-w-[480px]')} onClick={e => e.stopPropagation()}>
        <div className="flex items-center justify-between px-5 py-3.5" style={{ background: '#0F2B5B' }}>
          <div>
            <p className="text-[15px] font-semibold text-white">{title}</p>
            {subtitle && <p className="text-[11px] text-white/50">{subtitle}</p>}
          </div>
          <button onClick={onClose} className="rounded-md p-1.5 text-white/60 hover:text-white hover:bg-white/10 transition-colors cursor-pointer">
            <X className="h-4 w-4" />
          </button>
        </div>
        <div className="p-5 space-y-4" style={{ background: isDark ? 'var(--color-card)' : '#FAFBFC', maxHeight: '60vh', overflowY: 'auto' }}>
          {children}
        </div>
        {footer && (
          <div className="flex justify-end gap-2 px-5 py-3 border-t" style={{ borderColor: isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0' }}>
            {footer}
          </div>
        )}
      </div>
    </div>
  )
}

const BU_GROUPS: { value: string; label: string }[] = [
  { value: '',  label: 'None' },
  { value: 'A', label: 'Group A' },
  { value: 'B', label: 'Group B' },
  { value: 'C', label: 'Group C' },
  { value: 'D', label: 'Group D' },
]

const emptyForm = { name: '', buGroup: '', isActive: true }

export function BusinessUnitsPage() {
  const isDark = useDarkMode()
  const toast = useToast()

  const [bus, setBus] = useState<BusinessUnit[]>([])
  const [search, setSearch] = useState('')
  const [loading, setLoading] = useState(false)

  const [createOpen, setCreateOpen] = useState(false)
  const [editing, setEditing] = useState<BusinessUnit | null>(null)
  const [deleting, setDeleting] = useState<BusinessUnit | null>(null)
  const [form, setForm] = useState(emptyForm)

  const reload = async () => {
    setLoading(true)
    try {
      const res = await businessUnitService.list()
      if (res.data) setBus(res.data)
    } catch (e) {
      toast.error(e instanceof Error ? e.message : 'Failed to load business units')
    } finally {
      setLoading(false)
    }
  }

  useEffect(() => { reload() }, [])

  const filtered = bus.filter(b =>
    !search ||
    b.name.toLowerCase().includes(search.toLowerCase()) ||
    (b.buGroup || '').toLowerCase().includes(search.toLowerCase())
  )
  const activeCount = bus.filter(b => b.isActive).length

  const openCreate = () => { setForm(emptyForm); setCreateOpen(true) }
  const openEdit = (b: BusinessUnit) => {
    setForm({ name: b.name, buGroup: b.buGroup || '', isActive: b.isActive })
    setEditing(b)
  }

  const saveCreate = async () => {
    try {
      await businessUnitService.create({ name: form.name.trim(), buGroup: form.buGroup || undefined, isActive: form.isActive })
      toast.success('Business unit created')
      setCreateOpen(false)
      reload()
    } catch (e) {
      toast.error(e instanceof Error ? e.message : 'Failed to create business unit')
    }
  }

  const saveEdit = async () => {
    if (!editing) return
    try {
      await businessUnitService.update(editing.id, { name: form.name.trim(), buGroup: form.buGroup || undefined, isActive: form.isActive })
      toast.success('Business unit updated')
      setEditing(null)
      reload()
    } catch (e) {
      toast.error(e instanceof Error ? e.message : 'Failed to update business unit')
    }
  }

  const toggleActive = async (b: BusinessUnit) => {
    try {
      await businessUnitService.setActive(b.id, !b.isActive)
      toast.success(b.isActive ? 'Deactivated' : 'Activated')
      reload()
    } catch (e) {
      toast.error(e instanceof Error ? e.message : 'Failed to update status')
    }
  }

  const confirmDelete = async () => {
    if (!deleting) return
    try {
      await businessUnitService.remove(deleting.id)
      toast.success('Business unit deleted')
      setDeleting(null)
      reload()
    } catch (e) {
      toast.error(e instanceof Error ? e.message : 'Failed to delete business unit')
    }
  }

  // Form is valid when a non-empty name is provided. BUGroup is optional.
  const formValid = form.name.trim().length > 0

  return (
    <div className="space-y-5">
      <div className="flex items-center justify-between flex-wrap gap-3">
        <div>
          <h1 className="text-[22px] font-semibold text-foreground tracking-tight">Business Units</h1>
          <p className="text-[13px] text-muted-foreground mt-0.5">
            {bus.length} total &middot; {activeCount} active
          </p>
        </div>
        <Button
          onClick={openCreate}
          className="gap-2"
          style={{ background: 'linear-gradient(135deg, #B8962E 0%, #D4AF5A 100%)', color: '#0C1524' }}
        >
          <Plus className="h-4 w-4" /> Add Business Unit
        </Button>
      </div>

      <div className="flex items-center gap-3 flex-wrap">
        <div className="relative flex-1 min-w-[200px] max-w-[320px]">
          <Search className="absolute left-3 top-1/2 -translate-y-1/2 h-4 w-4 text-muted-foreground/40" />
          <Input
            placeholder="Search business units..."
            value={search}
            onChange={e => setSearch(e.target.value)}
            className="pl-9 h-9 text-[13px]"
          />
        </div>
      </div>

      <Card style={{ boxShadow: '0 1px 2px rgba(0,0,0,0.04), 0 3px 10px rgba(0,0,0,0.05)' }}>
        <div className="overflow-x-auto">
          <table className="w-full">
            <thead>
              <tr style={{ borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0'}` }}>
                {['#', 'Business Unit', 'Group', 'Status', ''].map(col => (
                  <th key={col || 'a'} className="text-left py-2.5 px-4 text-[10px] font-semibold uppercase text-muted-foreground tracking-wider first:pl-5">
                    {col}
                  </th>
                ))}
              </tr>
            </thead>
            <tbody>
              {filtered.map((b, i) => (
                <tr
                  key={b.id}
                  className="transition-colors duration-100 hover:bg-accent/20"
                  style={{
                    borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.03)' : '#F1F5F9'}`,
                    backgroundColor: i % 2 === 1 ? (isDark ? 'rgba(255,255,255,0.01)' : '#FAFBFD') : 'transparent',
                  }}
                >
                  <td className="py-3 px-4 pl-5 text-[12px] text-muted-foreground tabular-nums">{i + 1}</td>
                  <td className="py-3 px-4">
                    <div className="flex items-center gap-3">
                      <Building2 className="h-3.5 w-3.5 text-info" />
                      <div>
                        <p className="text-[13px] font-medium text-foreground">{b.name}</p>
                        <p className="text-[10px] text-muted-foreground tabular-nums">ID {b.id}</p>
                      </div>
                    </div>
                  </td>
                  <td className="py-3 px-4">
                    {b.buGroup
                      ? <Badge variant="info">Group {b.buGroup}</Badge>
                      : <span className="text-[12px] text-muted-foreground/60">None</span>}
                  </td>
                  <td className="py-3 px-4">
                    <button
                      onClick={() => toggleActive(b)}
                      className={cn(
                        'w-9 h-5 rounded-full relative cursor-pointer transition-colors',
                        b.isActive ? 'bg-success' : 'bg-muted-foreground/30'
                      )}
                      title={b.isActive ? 'Click to deactivate' : 'Click to activate'}
                    >
                      <div
                        className={cn(
                          'absolute top-0.5 w-4 h-4 rounded-full bg-white shadow transition-transform',
                          b.isActive ? 'translate-x-4' : 'translate-x-0.5'
                        )}
                      />
                    </button>
                  </td>
                  <td className="py-3 px-4">
                    <div className="flex items-center gap-1">
                      <button
                        onClick={() => openEdit(b)}
                        className="p-1.5 rounded-md hover:bg-accent/10 text-muted-foreground hover:text-foreground transition-colors cursor-pointer"
                        title="Edit"
                      >
                        <Edit2 className="h-3.5 w-3.5" />
                      </button>
                      <button
                        onClick={() => setDeleting(b)}
                        className="p-1.5 rounded-md hover:bg-destructive/10 text-muted-foreground hover:text-destructive transition-colors cursor-pointer"
                        title="Delete"
                      >
                        <Trash2 className="h-3.5 w-3.5" />
                      </button>
                    </div>
                  </td>
                </tr>
              ))}
              {!loading && filtered.length === 0 && (
                <tr>
                  <td colSpan={5} className="py-10 text-center text-[13px] text-muted-foreground">
                    No business units {search ? 'match your search.' : 'yet. Click Add Business Unit to create one.'}
                  </td>
                </tr>
              )}
            </tbody>
          </table>
        </div>
        <div className="px-5 py-3 text-[12px] text-muted-foreground" style={{ borderTop: `1px solid ${isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0'}` }}>
          {filtered.length} of {bus.length}
        </div>
      </Card>

      {/* Create modal */}
      <Modal
        open={createOpen}
        onClose={() => setCreateOpen(false)}
        title="Create Business Unit"
        subtitle="Add a new business unit"
        footer={
          <>
            <Button variant="outline" size="sm" onClick={() => setCreateOpen(false)}>Cancel</Button>
            <Button size="sm" disabled={!formValid} onClick={saveCreate}>Create</Button>
          </>
        }
      >
        <BusinessUnitForm form={form} setForm={setForm} />
      </Modal>

      {/* Edit modal */}
      <Modal
        open={!!editing}
        onClose={() => setEditing(null)}
        title="Edit Business Unit"
        subtitle={editing?.name}
        footer={
          <>
            <Button variant="outline" size="sm" onClick={() => setEditing(null)}>Cancel</Button>
            <Button size="sm" disabled={!formValid} onClick={saveEdit}>Save Changes</Button>
          </>
        }
      >
        <BusinessUnitForm form={form} setForm={setForm} />
      </Modal>

      {/* Delete confirmation */}
      <Modal
        open={!!deleting}
        onClose={() => setDeleting(null)}
        title="Delete Business Unit?"
        subtitle="This cannot be undone"
        footer={
          <>
            <Button variant="outline" size="sm" onClick={() => setDeleting(null)}>Cancel</Button>
            <Button size="sm" onClick={confirmDelete} style={{ background: 'var(--color-destructive)', color: 'white' }}>Delete</Button>
          </>
        }
      >
        <div className="flex items-start gap-3 rounded-lg p-3" style={{ background: isDark ? 'rgba(239,68,68,0.08)' : '#FEF2F2', border: `1px solid ${isDark ? 'rgba(239,68,68,0.2)' : '#FECACA'}` }}>
          <AlertCircle className="h-4 w-4 text-destructive shrink-0 mt-0.5" />
          <div className="text-[12px] text-foreground">
            <p className="font-medium">{deleting?.name}</p>
            <p className="text-muted-foreground mt-1">
              If this business unit has ever been used on a ticket, prefer deactivating instead. Deletion is permanent.
            </p>
          </div>
        </div>
      </Modal>
    </div>
  )
}

// Shared form body — used by both Create and Edit modals.
function BusinessUnitForm({
  form, setForm,
}: {
  form: typeof emptyForm
  setForm: (updater: (prev: typeof emptyForm) => typeof emptyForm) => void
}) {
  const isDark = useDarkMode()
  return (
    <>
      <div>
        <Label required>Business Unit Name</Label>
        <Input
          value={form.name}
          onChange={e => setForm(p => ({ ...p, name: e.target.value }))}
          placeholder="e.g. Ali and Sons Holding LLC"
          maxLength={100}
        />
      </div>
      <div>
        <Label>BU Group</Label>
        <select
          value={form.buGroup}
          onChange={e => setForm(p => ({ ...p, buGroup: e.target.value }))}
          className="flex h-9 w-full rounded-lg border border-input bg-card px-3 py-1 text-sm transition-all focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-gold/20 focus-visible:border-gold"
        >
          {BU_GROUPS.map(g => <option key={g.value} value={g.value}>{g.label}</option>)}
        </select>
        <p className="text-[11px] text-muted-foreground mt-1">
          Used by AP/FA assignment routing once Finance's matrix is loaded.
        </p>
      </div>
      <div className="flex items-center justify-between rounded-lg border p-3" style={{ background: isDark ? 'rgba(255,255,255,0.02)' : '#fff', borderColor: isDark ? 'rgba(255,255,255,0.08)' : '#E2E8F0' }}>
        <div>
          <p className="text-[12px] font-medium text-foreground">Active</p>
          <p className="text-[10px] text-muted-foreground">Available on ticket creation form</p>
        </div>
        <button
          onClick={() => setForm(p => ({ ...p, isActive: !p.isActive }))}
          className={cn('w-9 h-5 rounded-full relative cursor-pointer transition-colors', form.isActive ? 'bg-success' : 'bg-muted-foreground/30')}
        >
          <div className={cn('absolute top-0.5 w-4 h-4 rounded-full bg-white shadow transition-transform', form.isActive ? 'translate-x-4' : 'translate-x-0.5')} />
        </button>
      </div>
    </>
  )
}
