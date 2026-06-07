import { useState, useEffect } from 'react'
import {
  Clock, Plus, Edit2, Trash2, Search, Calendar, Timer, X, AlertTriangle,
  Layers, Paperclip, Users,
} from 'lucide-react'
import { Button } from '@/components/ui/button'
import { Input } from '@/components/ui/input'
import { Card } from '@/components/ui/card'
import { Badge } from '@/components/ui/badge'
import { Label } from '@/components/ui/label'
import { Select } from '@/components/ui/select'
import { cn } from '@/lib/utils'
import { useDarkMode } from '@/hooks/useDarkMode'
import { useToast } from '@/components/ui/toast'
import { api, apiUrl } from '@/services/api'

// SLA list row — the API returns the joined view (Cat / SubCat / Item) so the
// table can show the full taxonomy path without extra round-trips.
interface SLAItem {
  slaId: number
  slaName: string
  categoryId: number
  categoryName: string
  subCategoryId?: number
  subCategoryName?: string
  itemId?: number
  itemName?: string
  resolutionDays: number
  resolutionHours: number
  isActive: boolean
}
interface Holiday { holidayId: number; holidayDate: string; description: string }
interface CategoryConfig {
  categoryId: number
  categoryName: string
  description?: string
  attachmentsRequired: boolean
  modifiedDate?: string
}
interface SimpleLookup { id: number; name: string }

interface AutoAssignmentRule {
  assignmentId: number
  itemId: number
  itemName: string
  subCategoryId: number
  subCategoryName: string
  categoryId: number
  categoryName: string
  technicianId: number
  technicianName: string
  isActive: boolean
}

interface Technician {
  technicianId: number
  technicianName: string
  email?: string
}

type Tab = 'sla' | 'categories' | 'autoassign' | 'holidays' | 'hours'

function Modal({
  open, onClose, title, subtitle, children, footer,
}: {
  open: boolean
  onClose: () => void
  title: string
  subtitle?: string
  children: React.ReactNode
  footer?: React.ReactNode
}) {
  const isDark = useDarkMode()
  if (!open) return null
  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center" style={{ background: 'rgba(0,0,0,0.5)' }} onClick={onClose}>
      <div className="bg-card rounded-xl w-full max-w-[480px] overflow-hidden shadow-2xl" onClick={e => e.stopPropagation()}>
        <div className="flex items-center justify-between px-5 py-3.5" style={{ background: '#0F2B5B' }}>
          <div>
            <p className="text-[15px] font-semibold text-white">{title}</p>
            {subtitle && <p className="text-[11px] text-white/50">{subtitle}</p>}
          </div>
          <button onClick={onClose} className="rounded-md p-1.5 text-white/60 hover:text-white hover:bg-white/10 transition-colors cursor-pointer"><X className="h-4 w-4" /></button>
        </div>
        <div className="p-5 space-y-4" style={{ background: isDark ? 'var(--color-card)' : '#FAFBFC', maxHeight: '60vh', overflowY: 'auto' }}>{children}</div>
        {footer && (
          <div className="flex justify-end gap-2 px-5 py-3 border-t" style={{ background: isDark ? 'var(--color-card)' : '#fff', borderColor: isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0' }}>
            {footer}
          </div>
        )}
      </div>
    </div>
  )
}

const emptySlaForm = { slaName: '', categoryId: '', subCategoryId: '', itemId: '', resolutionDays: 3, resolutionHours: 0, isActive: true }

export function SLAManagementPage() {
  const [tab, setTab] = useState<Tab>('sla')
  const [slas, setSlas] = useState<SLAItem[]>([])
  const [holidays, setHolidays] = useState<Holiday[]>([])
  const [categoryConfigs, setCategoryConfigs] = useState<CategoryConfig[]>([])
  const [autoAssignments, setAutoAssignments] = useState<AutoAssignmentRule[]>([])
  const [technicians, setTechnicians] = useState<Technician[]>([])

  // Working hours config
  const [whStart, setWhStart] = useState('09:00')
  const [whEnd, setWhEnd] = useState('18:00')
  const [workDays, setWorkDays] = useState(['Sun', 'Mon', 'Tue', 'Wed', 'Thu'])
  const [search, setSearch] = useState('')

  const isDark = useDarkMode()
  const toast = useToast()
  const authHeaders = { Authorization: `Bearer ${localStorage.getItem('token')}`, 'Content-Type': 'application/json' }

  // SLA modal state
  const [slaModal, setSlaModal] = useState<{ open: boolean; editing: SLAItem | null }>({ open: false, editing: null })
  const [slaForm, setSlaForm] = useState(emptySlaForm)
  const [modalSubCategories, setModalSubCategories] = useState<SimpleLookup[]>([])
  const [modalItems, setModalItems] = useState<SimpleLookup[]>([])

  // Holiday modal
  const [holidayModal, setHolidayModal] = useState(false)
  const [holidayForm, setHolidayForm] = useState({ holidayDate: '', description: '' })

  // Delete confirm
  const [deleteConfirm, setDeleteConfirm] = useState<{ type: 'sla' | 'holiday'; id: number; name: string } | null>(null)

  // Finance categories (sourced from the admin categories endpoint so we get
  // the AttachmentsRequired flag and the IDs-≥-1000 filter for free).
  const reloadData = () => {
    const h = { Authorization: `Bearer ${localStorage.getItem('token')}` }
    fetch(apiUrl('/sla'), { headers: h }).then(r => r.json()).then(res => { if (res.data) setSlas(res.data) }).catch(() => {})
    fetch(apiUrl('/holidays'), { headers: h }).then(r => r.json()).then(res => { if (res.data) setHolidays(res.data) }).catch(() => {})
    fetch(apiUrl('/admin/categories'), { headers: h }).then(r => r.json()).then(res => { if (res.data) setCategoryConfigs(res.data) }).catch(() => {})
    fetch(apiUrl('/admin/auto-assignment'), { headers: h }).then(r => r.json()).then(res => { if (res.data) setAutoAssignments(res.data) }).catch(() => {})
    fetch(apiUrl('/lookup/technicians'), { headers: h }).then(r => r.json()).then(res => { if (res.data) setTechnicians(res.data) }).catch(() => {})
    fetch(apiUrl('/holidays/workinghours'), { headers: h }).then(r => r.json()).then(res => {
      if (res.data) {
        setWhStart(res.data.startTime || '09:00')
        setWhEnd(res.data.endTime || '18:00')
        const days: string[] = []
        if (res.data.sundayWorking) days.push('Sun')
        if (res.data.mondayWorking) days.push('Mon')
        if (res.data.tuesdayWorking) days.push('Tue')
        if (res.data.wednesdayWorking) days.push('Wed')
        if (res.data.thursdayWorking) days.push('Thu')
        if (res.data.fridayWorking) days.push('Fri')
        if (res.data.saturdayWorking) days.push('Sat')
        setWorkDays(days)
      }
    }).catch(() => {})
  }

  useEffect(() => { reloadData() }, [])

  // ── Cascading lookups for the SLA modal ──────────────────────────────────
  const fetchModalSubCategories = async (categoryId: string) => {
    if (!categoryId) { setModalSubCategories([]); return }
    try {
      const res = await api.get<{ data: { id: number; name: string }[] }>(`/lookup/subcategories/${categoryId}`)
      setModalSubCategories(res.data || [])
    } catch { setModalSubCategories([]) }
  }

  const fetchModalItems = async (subCategoryId: string) => {
    if (!subCategoryId) { setModalItems([]); return }
    try {
      const res = await api.get<{ data: { id: number; name: string }[] }>(`/lookup/items/${subCategoryId}`)
      setModalItems(res.data || [])
    } catch { setModalItems([]) }
  }

  // ── SLA actions ──────────────────────────────────────────────────────────
  const openSlaCreate = () => {
    setSlaForm(emptySlaForm)
    setModalSubCategories([])
    setModalItems([])
    setSlaModal({ open: true, editing: null })
  }

  const openSlaEdit = async (sla: SLAItem) => {
    setSlaForm({
      slaName: sla.slaName,
      categoryId: String(sla.categoryId),
      subCategoryId: sla.subCategoryId ? String(sla.subCategoryId) : '',
      itemId: sla.itemId ? String(sla.itemId) : '',
      resolutionDays: sla.resolutionDays,
      resolutionHours: sla.resolutionHours,
      isActive: sla.isActive,
    })
    // Pre-populate the cascade so the SubCategory + Item dropdowns are
    // already populated with the right options when the modal opens.
    if (sla.categoryId)    await fetchModalSubCategories(String(sla.categoryId))
    if (sla.subCategoryId) await fetchModalItems(String(sla.subCategoryId))
    setSlaModal({ open: true, editing: sla })
  }

  const saveSla = async () => {
    if (!slaForm.itemId)   { toast.error('Item is required'); return }
    if (!slaForm.slaName.trim()) { toast.error('SLA name is required'); return }
    if (slaForm.resolutionDays <= 0 && slaForm.resolutionHours <= 0) {
      toast.error('Resolution time must be greater than 0'); return
    }
    try {
      if (slaModal.editing) {
        await fetch(apiUrl(`/sla/${slaModal.editing.slaId}`), {
          method: 'POST', headers: authHeaders,
          body: JSON.stringify({
            slaName: slaForm.slaName,
            resolutionDays: slaForm.resolutionDays,
            resolutionHours: slaForm.resolutionHours,
            isActive: slaForm.isActive,
          }),
        })
        toast.success('SLA updated successfully')
      } else {
        await fetch(apiUrl('/sla'), {
          method: 'POST', headers: authHeaders,
          body: JSON.stringify({
            itemId: Number(slaForm.itemId),
            slaName: slaForm.slaName,
            resolutionDays: slaForm.resolutionDays,
            resolutionHours: slaForm.resolutionHours,
            isActive: slaForm.isActive,
          }),
        })
        toast.success('SLA created successfully')
      }
      setSlaModal({ open: false, editing: null })
      reloadData()
    } catch (e) {
      toast.error(e instanceof Error ? e.message : 'Failed to save SLA')
    }
  }

  // ── Categories actions ──────────────────────────────────────────────────
  const toggleAttachmentsRequired = async (c: CategoryConfig) => {
    try {
      await api.post(`/admin/categories/${c.categoryId}/attachments-required`, {
        attachmentsRequired: !c.attachmentsRequired,
      })
      toast.success(!c.attachmentsRequired
        ? 'Attachments now required for this category'
        : 'Attachments now optional for this category')
      reloadData()
    } catch (e) {
      toast.error(e instanceof Error ? e.message : 'Failed to update category')
    }
  }

  // ── Holidays / Working hours / Delete (unchanged) ───────────────────────
  const saveHoliday = async () => {
    try {
      await fetch(apiUrl('/holidays'), { method: 'POST', headers: authHeaders, body: JSON.stringify({ holidayDate: holidayForm.holidayDate, description: holidayForm.description }) })
      toast.success('Holiday added successfully')
      setHolidayModal(false)
      setHolidayForm({ holidayDate: '', description: '' })
      reloadData()
    } catch { toast.error('Failed to add holiday') }
  }

  const saveWorkingHours = async () => {
    try {
      await fetch(apiUrl('/holidays/workinghours'), { method: 'POST', headers: authHeaders, body: JSON.stringify({
        startTime: whStart, endTime: whEnd,
        mondayWorking: workDays.includes('Mon'), tuesdayWorking: workDays.includes('Tue'),
        wednesdayWorking: workDays.includes('Wed'), thursdayWorking: workDays.includes('Thu'),
        fridayWorking: workDays.includes('Fri'), saturdayWorking: workDays.includes('Sat'),
        sundayWorking: workDays.includes('Sun'),
      }) })
      toast.success('Working hours updated')
    } catch { toast.error('Failed to update working hours') }
  }

  const confirmDelete = async () => {
    if (!deleteConfirm) return
    try {
      if (deleteConfirm.type === 'sla') {
        await fetch(apiUrl(`/sla/${deleteConfirm.id}`), { method: 'DELETE', headers: authHeaders })
        toast.success('SLA deleted')
      }
      if (deleteConfirm.type === 'holiday') {
        await fetch(apiUrl(`/holidays/${deleteConfirm.id}`), { method: 'DELETE', headers: authHeaders })
        toast.success('Holiday removed')
      }
      setDeleteConfirm(null)
      reloadData()
    } catch { toast.error('Failed to delete'); setDeleteConfirm(null) }
  }

  const toggleWorkDay = (day: string) => setWorkDays(prev => prev.includes(day) ? prev.filter(d => d !== day) : [...prev, day])

  // ── Derived ──────────────────────────────────────────────────────────────
  const filteredSLAs = slas.filter(s =>
    (s.slaName || '').toLowerCase().includes(search.toLowerCase()) ||
    (s.categoryName || '').toLowerCase().includes(search.toLowerCase()) ||
    (s.subCategoryName || '').toLowerCase().includes(search.toLowerCase()) ||
    (s.itemName || '').toLowerCase().includes(search.toLowerCase())
  )

  const filteredCategoryConfigs = categoryConfigs.filter(c =>
    !search || c.categoryName.toLowerCase().includes(search.toLowerCase())
  )

  const tabs = [
    { key: 'sla'        as Tab, label: 'SLA Configuration', icon: Clock },
    { key: 'categories' as Tab, label: 'Categories',        icon: Layers },
    { key: 'autoassign' as Tab, label: 'Auto-Assignment',   icon: Users },
    { key: 'holidays'   as Tab, label: 'Holidays',          icon: Calendar },
    { key: 'hours'      as Tab, label: 'Working Hours',     icon: Timer },
  ]

  // ── Auto-assignment derived/grouped data ────────────────────────────────
  // Canonical item list comes from the SLA list (every Finance item has an
  // SLA row). Existing rules are joined in. Items with no rules still show
  // up so admins can ADD eligibility without first creating an empty rule.
  // Load-balanced pick happens server-side at ticket-create time.
  type ItemRow = {
    itemId: number; itemName: string; subCategoryName: string; categoryName: string;
    rules: AutoAssignmentRule[];
  }
  const itemsWithRules: ItemRow[] = slas
    .filter(s => s.itemId)
    .map(s => ({
      itemId: s.itemId as number,
      itemName: s.itemName || '',
      subCategoryName: s.subCategoryName || '',
      categoryName: s.categoryName,
      rules: autoAssignments.filter(r => r.itemId === s.itemId),
    }))

  const filteredItemsWithRules = itemsWithRules.filter(it =>
    !search ||
    it.categoryName.toLowerCase().includes(search.toLowerCase()) ||
    it.subCategoryName.toLowerCase().includes(search.toLowerCase()) ||
    it.itemName.toLowerCase().includes(search.toLowerCase()) ||
    it.rules.some(r => r.technicianName.toLowerCase().includes(search.toLowerCase()))
  )

  const addAssignment = async (itemId: number, technicianId: number) => {
    if (!technicianId) return
    try {
      await api.post('/admin/auto-assignment', { itemId, technicianId })
      toast.success('Technician added to assignment matrix')
      reloadData()
    } catch (e) {
      toast.error(e instanceof Error ? e.message : 'Failed to add technician')
    }
  }

  const removeAssignment = async (assignmentId: number) => {
    try {
      await api.post(`/admin/auto-assignment/${assignmentId}/delete`, {})
      toast.success('Technician removed from assignment matrix')
      reloadData()
    } catch (e) {
      toast.error(e instanceof Error ? e.message : 'Failed to remove technician')
    }
  }

  // Single-source dropdown options shared by the SLA modal + Categories tab.
  const categoryOptions = categoryConfigs.map(c => ({ value: c.categoryId, label: c.categoryName }))

  return (
    <div className="space-y-5">
      <div className="flex items-center justify-between flex-wrap gap-3">
        <div>
          <h1 className="text-[22px] font-semibold text-foreground tracking-tight">SLA Management</h1>
          <p className="text-[13px] text-muted-foreground mt-0.5">
            Configure SLAs per item, attachment requirements per category, holidays, and working hours
          </p>
        </div>
        {tab === 'sla'      && <Button onClick={openSlaCreate} className="gap-2" style={{ background: 'linear-gradient(135deg, #B8962E 0%, #D4AF5A 100%)', color: '#0C1524' }}><Plus className="h-4 w-4" /> Add SLA</Button>}
        {tab === 'holidays' && <Button onClick={() => setHolidayModal(true)} className="gap-2" style={{ background: 'linear-gradient(135deg, #B8962E 0%, #D4AF5A 100%)', color: '#0C1524' }}><Plus className="h-4 w-4" /> Add Holiday</Button>}
      </div>

      <div className="flex items-center gap-1 rounded-lg p-0.5 w-fit" style={{ background: isDark ? 'rgba(255,255,255,0.05)' : '#F1F5F9' }}>
        {tabs.map(t => (
          <button key={t.key} onClick={() => setTab(t.key)} className={cn('flex items-center gap-1.5 px-3 py-1.5 rounded-md text-[12px] font-medium transition-all cursor-pointer', tab === t.key ? 'bg-card text-foreground shadow-sm' : 'text-muted-foreground hover:text-foreground')}>
            <t.icon className="h-3.5 w-3.5" /> {t.label}
          </button>
        ))}
      </div>

      {/* ──────────────── SLA Tab ──────────────── */}
      {tab === 'sla' && (
        <>
          <div className="relative max-w-xs">
            <Search className="absolute left-3 top-1/2 -translate-y-1/2 h-4 w-4 text-muted-foreground/40" />
            <Input placeholder="Search SLAs, category, item..." value={search} onChange={e => setSearch(e.target.value)} className="pl-9 h-9 text-[13px]" />
          </div>
          <Card style={{ boxShadow: '0 1px 2px rgba(0,0,0,0.04), 0 3px 10px rgba(0,0,0,0.05)' }}>
            <div className="overflow-x-auto">
              <table className="w-full">
                <thead>
                  <tr style={{ borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0'}` }}>
                    {['#', 'Category', 'Sub-Category', 'Item', 'Resolution', 'Status', ''].map(col => (
                      <th key={col || 'a'} className="text-left py-3 px-5 text-[11px] font-semibold uppercase text-muted-foreground tracking-wider">{col}</th>
                    ))}
                  </tr>
                </thead>
                <tbody>
                  {filteredSLAs.map((sla, i) => (
                    <tr key={sla.slaId} className="transition-colors duration-100 hover:bg-accent/20 cursor-pointer"
                      onClick={() => openSlaEdit(sla)}
                      style={{ borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.03)' : '#F1F5F9'}`, backgroundColor: i % 2 === 1 ? (isDark ? 'rgba(255,255,255,0.01)' : '#FAFBFD') : 'transparent' }}>
                      <td className="py-3 px-5 text-[12px] text-muted-foreground tabular-nums">{i + 1}</td>
                      <td className="py-3 px-5 text-[13px] text-foreground font-medium max-w-[200px] truncate">{sla.categoryName}</td>
                      <td className="py-3 px-5 text-[12px] text-muted-foreground max-w-[200px] truncate">{sla.subCategoryName || ''}</td>
                      <td className="py-3 px-5">
                        <div className="flex items-center gap-2">
                          <Clock className="h-3.5 w-3.5 text-info" />
                          <span className="text-[13px] text-foreground">{sla.itemName || sla.slaName}</span>
                        </div>
                      </td>
                      <td className="py-3 px-5">
                        <span className="text-[13px] font-bold tabular-nums" style={{ color: isDark ? '#FFF' : 'var(--color-foreground)' }}>
                          {sla.resolutionDays}d {sla.resolutionHours > 0 ? `${sla.resolutionHours}h` : ''}
                        </span>
                      </td>
                      <td className="py-3 px-5"><Badge variant={sla.isActive ? 'success' : 'muted'}>{sla.isActive ? 'Active' : 'Inactive'}</Badge></td>
                      <td className="py-3 px-5" onClick={e => e.stopPropagation()}>
                        <div className="flex gap-1">
                          <button onClick={() => openSlaEdit(sla)} className="p-1.5 rounded-md hover:bg-accent/10 text-muted-foreground hover:text-foreground transition-colors cursor-pointer" title="Edit"><Edit2 className="h-3.5 w-3.5" /></button>
                          <button onClick={() => setDeleteConfirm({ type: 'sla', id: sla.slaId, name: sla.itemName || sla.slaName })} className="p-1.5 rounded-md hover:bg-destructive/10 text-muted-foreground hover:text-destructive transition-colors cursor-pointer" title="Delete"><Trash2 className="h-3.5 w-3.5" /></button>
                        </div>
                      </td>
                    </tr>
                  ))}
                  {filteredSLAs.length === 0 && (
                    <tr>
                      <td colSpan={7} className="py-10 text-center text-[13px] text-muted-foreground">
                        No SLAs {search ? 'match your search.' : 'configured yet. Click Add SLA to create one.'}
                      </td>
                    </tr>
                  )}
                </tbody>
              </table>
            </div>
            <div className="px-5 py-3 text-[12px] text-muted-foreground" style={{ borderTop: `1px solid ${isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0'}` }}>
              {filteredSLAs.length} SLA rules &middot; {filteredSLAs.filter(s => s.isActive).length} active
            </div>
          </Card>
        </>
      )}

      {/* ──────────────── Categories Tab (AttachmentsRequired) ──────────────── */}
      {tab === 'categories' && (
        <>
          <div className="relative max-w-xs">
            <Search className="absolute left-3 top-1/2 -translate-y-1/2 h-4 w-4 text-muted-foreground/40" />
            <Input placeholder="Search categories..." value={search} onChange={e => setSearch(e.target.value)} className="pl-9 h-9 text-[13px]" />
          </div>
          <Card style={{ boxShadow: '0 1px 2px rgba(0,0,0,0.04), 0 3px 10px rgba(0,0,0,0.05)' }}>
            <div className="overflow-x-auto">
              <table className="w-full">
                <thead>
                  <tr style={{ borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0'}` }}>
                    {['#', 'Category', 'Description', 'Attachments Required', 'Last Modified'].map(col => (
                      <th key={col || 'a'} className="text-left py-3 px-5 text-[11px] font-semibold uppercase text-muted-foreground tracking-wider">{col}</th>
                    ))}
                  </tr>
                </thead>
                <tbody>
                  {filteredCategoryConfigs.map((c, i) => (
                    <tr key={c.categoryId} className="transition-colors duration-100 hover:bg-accent/20"
                      style={{ borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.03)' : '#F1F5F9'}`, backgroundColor: i % 2 === 1 ? (isDark ? 'rgba(255,255,255,0.01)' : '#FAFBFD') : 'transparent' }}>
                      <td className="py-3 px-5 text-[12px] text-muted-foreground tabular-nums">{i + 1}</td>
                      <td className="py-3 px-5">
                        <div className="flex items-center gap-2">
                          <Layers className="h-3.5 w-3.5 text-info" />
                          <span className="text-[13px] font-medium text-foreground">{c.categoryName}</span>
                        </div>
                      </td>
                      <td className="py-3 px-5 text-[12px] text-muted-foreground max-w-[400px] truncate">{c.description}</td>
                      <td className="py-3 px-5">
                        <div className="flex items-center gap-3">
                          <button
                            onClick={() => toggleAttachmentsRequired(c)}
                            className={cn('w-9 h-5 rounded-full relative cursor-pointer transition-colors', c.attachmentsRequired ? 'bg-success' : 'bg-muted-foreground/30')}
                            title={c.attachmentsRequired ? 'Click to make optional' : 'Click to make required'}
                          >
                            <div className={cn('absolute top-0.5 w-4 h-4 rounded-full bg-white shadow transition-transform', c.attachmentsRequired ? 'translate-x-4' : 'translate-x-0.5')} />
                          </button>
                          <Badge variant={c.attachmentsRequired ? 'success' : 'muted'}>
                            <Paperclip className="h-3 w-3 mr-1" />
                            {c.attachmentsRequired ? 'Required' : 'Optional'}
                          </Badge>
                        </div>
                      </td>
                      <td className="py-3 px-5 text-[12px] text-muted-foreground tabular-nums">
                        {c.modifiedDate ? new Date(c.modifiedDate).toLocaleDateString('en-GB', { day: '2-digit', month: 'short', year: 'numeric' }) : 'Never'}
                      </td>
                    </tr>
                  ))}
                  {filteredCategoryConfigs.length === 0 && (
                    <tr><td colSpan={5} className="py-10 text-center text-[13px] text-muted-foreground">No categories found.</td></tr>
                  )}
                </tbody>
              </table>
            </div>
            <div className="px-5 py-3 text-[12px] text-muted-foreground" style={{ borderTop: `1px solid ${isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0'}` }}>
              {filteredCategoryConfigs.length} categories &middot; {filteredCategoryConfigs.filter(c => c.attachmentsRequired).length} require attachments
            </div>
          </Card>
        </>
      )}

      {/* ──────────────── Auto-Assignment Tab ──────────────── */}
      {/*
        Per Item, a many-to-many list of eligible Technicians. At ticket
        create time, the SP picks the eligible tech with the fewest currently
        open tickets so workload stays balanced. Admins manage the matrix
        here by adding/removing chips.
      */}
      {tab === 'autoassign' && (
        <>
          <div className="flex items-center gap-3 flex-wrap">
            <div className="relative flex-1 min-w-[200px] max-w-[360px]">
              <Search className="absolute left-3 top-1/2 -translate-y-1/2 h-4 w-4 text-muted-foreground/40" />
              <Input
                placeholder="Search by category, item, or technician..."
                value={search}
                onChange={e => setSearch(e.target.value)}
                className="pl-9 h-9 text-[13px]"
              />
            </div>
            <p className="text-[11px] text-muted-foreground">
              New tickets auto-assign to the eligible technician with the fewest open tickets.
            </p>
          </div>
          <Card style={{ boxShadow: '0 1px 2px rgba(0,0,0,0.04), 0 3px 10px rgba(0,0,0,0.05)' }}>
            <div className="overflow-x-auto">
              <table className="w-full">
                <thead>
                  <tr style={{ borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0'}` }}>
                    {['Category', 'Sub-Category', 'Item', 'Eligible Technicians', 'Add'].map(col => (
                      <th key={col} className="text-left py-3 px-5 text-[11px] font-semibold uppercase text-muted-foreground tracking-wider">{col}</th>
                    ))}
                  </tr>
                </thead>
                <tbody>
                  {filteredItemsWithRules.map((it, i) => {
                    const assignedIds = new Set(it.rules.map(r => r.technicianId))
                    const eligibleToAdd = technicians.filter(t => !assignedIds.has(t.technicianId))
                    return (
                      <tr
                        key={it.itemId}
                        style={{ borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.03)' : '#F1F5F9'}`, backgroundColor: i % 2 === 1 ? (isDark ? 'rgba(255,255,255,0.01)' : '#FAFBFD') : 'transparent' }}
                      >
                        <td className="py-3 px-5 text-[13px] text-foreground font-medium max-w-[200px] truncate">{it.categoryName}</td>
                        <td className="py-3 px-5 text-[12px] text-muted-foreground max-w-[200px] truncate">{it.subCategoryName}</td>
                        <td className="py-3 px-5 text-[13px] text-foreground">{it.itemName}</td>
                        <td className="py-3 px-5">
                          <div className="flex flex-wrap gap-1.5">
                            {it.rules.map(r => (
                              <span
                                key={r.assignmentId}
                                className="inline-flex items-center gap-1.5 rounded-full px-2.5 py-1 text-[11px] font-medium"
                                style={{ background: isDark ? 'rgba(124,58,237,0.15)' : '#F5F3FF', color: isDark ? '#C4B5FD' : '#5B21B6', border: `1px solid ${isDark ? 'rgba(124,58,237,0.25)' : '#DDD6FE'}` }}
                              >
                                {r.technicianName}
                                <button
                                  onClick={() => removeAssignment(r.assignmentId)}
                                  className="rounded-full hover:bg-destructive/15 hover:text-destructive p-0.5 cursor-pointer"
                                  title="Remove"
                                >
                                  <X className="h-3 w-3" />
                                </button>
                              </span>
                            ))}
                          </div>
                        </td>
                        <td className="py-3 px-5">
                          <select
                            value=""
                            onChange={e => {
                              const tid = Number(e.target.value)
                              if (tid) addAssignment(it.itemId, tid)
                            }}
                            disabled={eligibleToAdd.length === 0}
                            className="rounded-md border bg-card px-2.5 py-1 text-[12px] cursor-pointer focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-gold/20 focus-visible:border-gold disabled:opacity-50 disabled:cursor-not-allowed"
                            style={{ borderColor: isDark ? 'rgba(255,255,255,0.08)' : '#E2E8F0', minWidth: '140px' }}
                          >
                            <option value="">
                              {eligibleToAdd.length === 0 ? 'All added' : '+ Add technician'}
                            </option>
                            {eligibleToAdd.map(t => (
                              <option key={t.technicianId} value={t.technicianId}>{t.technicianName}</option>
                            ))}
                          </select>
                        </td>
                      </tr>
                    )
                  })}
                  {/* Items that have NO rules yet — show in muted style so admins know they need configuration. */}
                  {(() => {
                    const configuredIds = new Set(itemsWithRules.map(it => it.itemId))
                    // We don't have a separate flat items list in this page;
                    // surface a tip when ALL items already have at least one rule.
                    if (filteredItemsWithRules.length === 0 && configuredIds.size === 0) {
                      return (
                        <tr><td colSpan={5} className="py-10 text-center text-[13px] text-muted-foreground">
                          No assignment rules configured yet. Pick a technician from the dropdown on any item to start routing tickets automatically.
                        </td></tr>
                      )
                    }
                    if (filteredItemsWithRules.length === 0) {
                      return (
                        <tr><td colSpan={5} className="py-10 text-center text-[13px] text-muted-foreground">
                          No items match your search.
                        </td></tr>
                      )
                    }
                    return null
                  })()}
                </tbody>
              </table>
            </div>
            <div className="px-5 py-3 text-[12px] text-muted-foreground" style={{ borderTop: `1px solid ${isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0'}` }}>
              {filteredItemsWithRules.length} item{filteredItemsWithRules.length === 1 ? '' : 's'} routed &middot; {autoAssignments.length} eligibility rules
            </div>
          </Card>
        </>
      )}

      {/* ──────────────── Holidays Tab (unchanged) ──────────────── */}
      {tab === 'holidays' && (
        <Card style={{ boxShadow: '0 1px 2px rgba(0,0,0,0.04), 0 3px 10px rgba(0,0,0,0.05)' }}>
          <div className="overflow-x-auto">
            <table className="w-full">
              <thead>
                <tr style={{ borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0'}` }}>
                  {['#', 'Holiday', 'Date', 'Day', ''].map(col => (
                    <th key={col || 'a'} className="text-left py-3 px-5 text-[11px] font-semibold uppercase text-muted-foreground tracking-wider">{col}</th>
                  ))}
                </tr>
              </thead>
              <tbody>
                {holidays.sort((a, b) => new Date(a.holidayDate).getTime() - new Date(b.holidayDate).getTime()).map((h, i) => {
                  const d = new Date(h.holidayDate); const isPast = d < new Date()
                  return (
                    <tr key={h.holidayId} className="transition-colors duration-100 hover:bg-accent/20"
                      style={{ borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.03)' : '#F1F5F9'}`, backgroundColor: i % 2 === 1 ? (isDark ? 'rgba(255,255,255,0.01)' : '#FAFBFD') : 'transparent', opacity: isPast ? 0.45 : 1 }}>
                      <td className="py-3 px-5 text-[12px] text-muted-foreground tabular-nums">{i + 1}</td>
                      <td className="py-3 px-5"><div className="flex items-center gap-2"><Calendar className="h-3.5 w-3.5 text-warning" /><div><span className="text-[13px] font-medium text-foreground block">{d.toLocaleDateString('en-GB', { day: '2-digit', month: 'short', year: 'numeric' })}</span>{h.description && <span className="text-[11px] text-muted-foreground">{h.description}</span>}</div></div></td>
                      <td className="py-3 px-5 text-[13px] tabular-nums text-foreground">{d.toLocaleDateString('en-GB', { day: '2-digit', month: 'short', year: 'numeric' })}</td>
                      <td className="py-3 px-5 text-[12px] text-muted-foreground">{d.toLocaleDateString('en-US', { weekday: 'long' })}</td>
                      <td className="py-3 px-5">
                        <button onClick={() => setDeleteConfirm({ type: 'holiday', id: h.holidayId, name: h.description || d.toLocaleDateString('en-GB', { day: '2-digit', month: 'short', year: 'numeric' }) })} className="p-1.5 rounded-md hover:bg-destructive/10 text-muted-foreground hover:text-destructive transition-colors cursor-pointer"><Trash2 className="h-3.5 w-3.5" /></button>
                      </td>
                    </tr>
                  )
                })}
              </tbody>
            </table>
          </div>
          <div className="px-5 py-3 text-[12px] text-muted-foreground" style={{ borderTop: `1px solid ${isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0'}` }}>
            {holidays.length} holidays &middot; {holidays.filter(h => new Date(h.holidayDate) >= new Date()).length} upcoming
          </div>
        </Card>
      )}

      {/* ──────────────── Working Hours Tab (unchanged) ──────────────── */}
      {tab === 'hours' && (
        <div className="max-w-lg">
          <Card className="p-6" style={{ boxShadow: '0 1px 2px rgba(0,0,0,0.04), 0 3px 10px rgba(0,0,0,0.05)' }}>
            <h3 className="text-[14px] font-semibold text-foreground mb-1">Business Hours</h3>
            <p className="text-[12px] text-muted-foreground mb-6">SLA due dates are calculated based on business hours. Weekends and holidays are excluded.</p>
            <div className="space-y-5">
              <div className="grid grid-cols-2 gap-4">
                <div><Label>Start Time</Label><Input type="time" value={whStart} onChange={e => setWhStart(e.target.value)} /></div>
                <div><Label>End Time</Label><Input type="time" value={whEnd} onChange={e => setWhEnd(e.target.value)} /></div>
              </div>
              <div>
                <Label>Working Days</Label>
                <div className="flex gap-2 mt-2">
                  {['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'].map(day => (
                    <button key={day} onClick={() => toggleWorkDay(day)} className={cn('w-10 h-10 rounded-lg text-[11px] font-semibold transition-all cursor-pointer',
                      workDays.includes(day) ? 'bg-primary text-primary-foreground shadow-sm' : 'border text-muted-foreground hover:text-foreground')}
                      style={workDays.includes(day) ? {} : { borderColor: isDark ? 'rgba(255,255,255,0.1)' : '#E2E8F0' }}>{day}</button>
                  ))}
                </div>
              </div>
              <div className="pt-3 border-t space-y-2" style={{ borderColor: isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0' }}>
                {(() => {
                  const [sh, sm] = whStart.split(':').map(Number); const [eh, em] = whEnd.split(':').map(Number)
                  const hrsPerDay = (eh + em / 60) - (sh + sm / 60); const daysPerWeek = workDays.length
                  return [['Hours per day', `${hrsPerDay} hours`], ['Working days/week', `${daysPerWeek} days`], ['Hours per week', `${hrsPerDay * daysPerWeek} hours`]]
                })().map(([l, v]) => (
                  <div key={l} className="flex justify-between text-[12px]"><span className="text-muted-foreground">{l}</span><span className="font-semibold text-foreground tabular-nums">{v}</span></div>
                ))}
              </div>
              <Button className="w-full" style={{ background: 'linear-gradient(135deg, #B8962E 0%, #D4AF5A 100%)', color: '#0C1524' }} onClick={saveWorkingHours}>Save Working Hours</Button>
            </div>
          </Card>
        </div>
      )}

      {/* ──────────────── SLA Edit/Create Modal (Cat → SubCat → Item cascade) ──────────────── */}
      <Modal
        open={slaModal.open}
        onClose={() => setSlaModal({ open: false, editing: null })}
        title={slaModal.editing ? 'Edit SLA' : 'Create SLA'}
        subtitle={slaModal.editing ? `${slaModal.editing.categoryName} / ${slaModal.editing.itemName || slaModal.editing.slaName}` : 'Set the SLA for a single Item'}
        footer={
          <>
            <Button variant="outline" size="sm" onClick={() => setSlaModal({ open: false, editing: null })}>Cancel</Button>
            <Button size="sm" onClick={saveSla}>{slaModal.editing ? 'Save Changes' : 'Create SLA'}</Button>
          </>
        }
      >
        <div>
          <Label required>Category</Label>
          <Select
            value={slaForm.categoryId}
            onChange={async e => {
              const v = e.target.value
              setSlaForm(p => ({ ...p, categoryId: v, subCategoryId: '', itemId: '' }))
              setModalItems([])
              await fetchModalSubCategories(v)
            }}
            placeholder="Select category"
            options={categoryOptions}
            disabled={!!slaModal.editing}
          />
        </div>
        <div>
          <Label required>Sub-Category</Label>
          <Select
            value={slaForm.subCategoryId}
            onChange={async e => {
              const v = e.target.value
              setSlaForm(p => ({ ...p, subCategoryId: v, itemId: '' }))
              await fetchModalItems(v)
            }}
            placeholder={slaForm.categoryId ? 'Select sub-category' : 'Select category first'}
            options={modalSubCategories.map(s => ({ value: s.id, label: s.name }))}
            disabled={!slaForm.categoryId || !!slaModal.editing}
          />
        </div>
        <div>
          <Label required>Item</Label>
          <Select
            value={slaForm.itemId}
            onChange={e => {
              const v = e.target.value
              // Default the SLA name from the selected Item so the row in the
              // list has a sensible label without admins typing it.
              const itemName = modalItems.find(i => String(i.id) === v)?.name || ''
              setSlaForm(p => ({ ...p, itemId: v, slaName: p.slaName || itemName }))
            }}
            placeholder={slaForm.subCategoryId ? 'Select item' : 'Select sub-category first'}
            options={modalItems.map(i => ({ value: i.id, label: i.name }))}
            disabled={!slaForm.subCategoryId || !!slaModal.editing}
          />
        </div>
        <div>
          <Label required>SLA Name</Label>
          <Input value={slaForm.slaName} onChange={e => setSlaForm(p => ({ ...p, slaName: e.target.value }))} placeholder="e.g. PO Based - 3 days" />
        </div>
        <div className="grid grid-cols-2 gap-3">
          <div><Label required>Resolution Days</Label><Input type="number" min={0} value={slaForm.resolutionDays} onChange={e => setSlaForm(p => ({ ...p, resolutionDays: Number(e.target.value) }))} /></div>
          <div><Label>Additional Hours</Label><Input type="number" min={0} max={23} value={slaForm.resolutionHours} onChange={e => setSlaForm(p => ({ ...p, resolutionHours: Number(e.target.value) }))} /></div>
        </div>
        <div className="flex items-center justify-between rounded-lg border p-3" style={{ background: isDark ? 'rgba(255,255,255,0.02)' : '#fff', borderColor: isDark ? 'rgba(255,255,255,0.08)' : '#E2E8F0' }}>
          <div><p className="text-[12px] font-medium text-foreground">Active</p><p className="text-[10px] text-muted-foreground">Enable this SLA rule</p></div>
          <button onClick={() => setSlaForm(p => ({ ...p, isActive: !p.isActive }))} className={cn('w-9 h-5 rounded-full relative cursor-pointer transition-colors', slaForm.isActive ? 'bg-success' : 'bg-muted-foreground/30')}>
            <div className={cn('absolute top-0.5 w-4 h-4 rounded-full bg-white shadow transition-transform', slaForm.isActive ? 'translate-x-4' : 'translate-x-0.5')} />
          </button>
        </div>
      </Modal>

      {/* Holiday Create Modal */}
      <Modal open={holidayModal} onClose={() => setHolidayModal(false)} title="Add Holiday" subtitle="Add a new public holiday"
        footer={<><Button variant="outline" size="sm" onClick={() => setHolidayModal(false)}>Cancel</Button><Button size="sm" onClick={saveHoliday} disabled={!holidayForm.holidayDate}>Add Holiday</Button></>}
      >
        <div><Label required>Date</Label><Input type="date" value={holidayForm.holidayDate} onChange={e => setHolidayForm(p => ({ ...p, holidayDate: e.target.value }))} /></div>
        <div><Label>Description</Label><Input value={holidayForm.description} onChange={e => setHolidayForm(p => ({ ...p, description: e.target.value }))} placeholder="e.g. Eid Al Fitr" /></div>
      </Modal>

      {/* Delete Confirmation */}
      <Modal open={!!deleteConfirm} onClose={() => setDeleteConfirm(null)} title="Confirm Delete"
        footer={<><Button variant="outline" size="sm" onClick={() => setDeleteConfirm(null)}>Cancel</Button><Button size="sm" onClick={confirmDelete} className="bg-destructive text-destructive-foreground hover:bg-destructive/90">Delete</Button></>}
      >
        <div className="flex items-start gap-3">
          <div className="rounded-full p-2 bg-destructive/10"><AlertTriangle className="h-5 w-5 text-destructive" /></div>
          <div>
            <p className="text-[14px] font-medium text-foreground">Are you sure?</p>
            <p className="text-[13px] text-muted-foreground mt-1">This will permanently delete <strong>{deleteConfirm?.name}</strong>. This action cannot be undone.</p>
          </div>
        </div>
      </Modal>
    </div>
  )
}
