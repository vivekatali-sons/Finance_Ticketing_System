import { useState, useEffect } from 'react'
import {
  Clock, Plus, Edit2, Trash2, Search, Calendar, Timer, X, AlertTriangle, ChevronLeft, ChevronRight,
  Users, ShieldCheck, FolderTree, Building2, Download,
} from 'lucide-react'
import { useAuth } from '@/context/AuthContext'
import { Button } from '@/components/ui/button'
import { Input } from '@/components/ui/input'
import { Card } from '@/components/ui/card'
import { Badge } from '@/components/ui/badge'
import { Label } from '@/components/ui/label'
import { Select } from '@/components/ui/select'
import { SearchableSelect } from '@/components/ui/searchable-select'
import { TaxonomyManagement } from '@/components/settings/TaxonomyManagement'
import { BusinessUnitsPage } from '@/pages/BusinessUnitsPage'
import { cn } from '@/lib/utils'
import { useDarkMode } from '@/hooks/useDarkMode'
import { useToast } from '@/components/ui/toast'
import { HolidayCalendar } from '@/components/HolidayCalendar'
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
interface TechnicianLeave { leaveId: number; userId: number; userName?: string; fromDate: string; toDate: string; reason?: string; isCurrent: boolean }
interface AssignableUser { userId: number; fullName: string }
interface CategoryConfig {
  categoryId: number
  categoryName: string
  description?: string
  attachmentsRequired: boolean
  modifiedDate?: string
}
interface SimpleLookup { id: number; name: string }

// Real assignment matrix: AP/AR are per-node (editScope 'node'); BRS/FA are
// per-BU (editScope 'bu'). Primary/Backup reflect what the system resolves.
interface AssignRow {
  editScope: 'node' | 'bu' | 'pool'
  taxonomyId?: number
  sectionId: number
  sectionCode: string
  businessUnitId?: number
  buCode?: string
  businessUnitName?: string
  mainCatName?: string
  subCatName?: string
  itemName?: string
  primaryUserId?: number
  primaryName?: string
  backupUserId?: number
  backupName?: string
  source: string // 'node' | 'bu' | 'pool' | 'none'
  poolMembers?: string // "uid:name|uid:name" for AP pool rows
}
interface ApproverRow {
  taxonomyId: number
  sectionId: number
  sectionCode: string
  buCode?: string
  mainCatName?: string
  subCatName?: string
  itemName?: string
  approverUserId?: number
  approverName?: string
  source: string // 'node' | 'section' | 'none'
  approverMembers?: string // "uid:name|uid:name" set (node override set, else section set)
}
interface SectionApprover { sectionId: number; sectionCode: string; approverUserId?: number; approverName?: string; email?: string; approvers?: string }

type Tab = 'sla' | 'autoassign' | 'approvers' | 'holidays' | 'hours' | 'taxonomy' | 'businessunits'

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

const emptySlaForm = { slaName: '', sectionCode: '', categoryId: '', subCategoryId: '', itemId: '', resolutionDays: 3, resolutionHours: 0, isActive: true, attachmentsRequired: false }

// Split a "AP - Invoice Booking" style category into its Section + Category so the
// SLA table can show Section as its own column (for clean section-wise scanning).
function splitSection(categoryName?: string): { sec: string; cat: string } {
  // "AP - Invoice Booking" -> { sec:'AP', cat:'Invoice Booking' }. Matches any
  // uppercase 2-6 letter code before a dash, so newly-added sections split too.
  const m = categoryName?.match(/^\s*([A-Z]{2,6})\s*-\s*(.+)$/)
  if (m) return { sec: m[1], cat: m[2].trim() }
  return { sec: '', cat: categoryName || '' }
}

export function SLAManagementPage() {
  const { hasPermission, user } = useAuth()
  const canManageWorkingHours = hasPermission('workinghours.manage')
  // Task Assignment is editable for Admin / Manager / Supervisor only (backend enforces the same).
  const canEditTaskAssign = !!user && ['Admin', 'Manager', 'Supervisor'].includes(user.role)
  const [tab, setTab] = useState<Tab>('sla')
  const [slas, setSlas] = useState<SLAItem[]>([])
  // Server-side paging/filtering for the SLA Configuration tab.
  const SLA_PAGE_SIZE = 25
  const [slaSection, setSlaSection] = useState('')   // '' = All, else AP/AR/BRS/FA
  const [slaPage, setSlaPage] = useState(1)
  const [slaTotal, setSlaTotal] = useState(0)
  const [slaBlankCount, setSlaBlankCount] = useState(0)
  const [slaSearchDebounced, setSlaSearchDebounced] = useState('')
  const [holidays, setHolidays] = useState<Holiday[]>([])
  const [categoryConfigs, setCategoryConfigs] = useState<CategoryConfig[]>([])
  const [assignRows, setAssignRows] = useState<AssignRow[]>([])
  const [assigneeHealth, setAssigneeHealth] = useState<{ sectionId: number; sectionCode: string; total: number; unmapped: number }[]>([])
  const [approverRows, setApproverRows] = useState<ApproverRow[]>([])
  const [sectionApprovers, setSectionApprovers] = useState<SectionApprover[]>([])
  // Sections drive the section pickers dynamically (so a newly-added section
  // shows up everywhere). The Taxonomy add UI lives in its own component.
  const [sectionsList, setSectionsList] = useState<{ sectionId: number; code: string; name?: string }[]>([])
  const [cfgSection, setCfgSection] = useState(2)   // Assignment tab section filter (2=AR)
  const [cfgBU, setCfgBU] = useState('')
  const [assignView, setAssignView] = useState<'ticket' | 'task'>('ticket') // Assignment tab sub-view
  const [taskAssignRows, setTaskAssignRows] = useState<any[]>([])            // predefined task assignees
  const [apprSection, setApprSection] = useState(2) // Approvers tab section filter
  const [apprBU, setApprBU] = useState('')
  const [apprTab, setApprTab] = useState<'section' | 'item'>('section') // Approvers sub-tab
  const [apprPage, setApprPage] = useState(1)
  const APPR_PAGE_SIZE = 25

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
  const [slaStep, setSlaStep] = useState<1 | 2>(1) // Create flow: 1=Scope, 2=SLA & rules
  const [modalSubCategories, setModalSubCategories] = useState<SimpleLookup[]>([])
  const [modalItems, setModalItems] = useState<SimpleLookup[]>([])
  const [modalSubLoading, setModalSubLoading] = useState(false)
  const [modalItemLoading, setModalItemLoading] = useState(false)

  // Holiday modal
  const [holidayModal, setHolidayModal] = useState(false)
  const [holidayForm, setHolidayForm] = useState({ holidayDate: '', description: '' })

  // Technician leaves (date ranges) — drive the BRS/FA primary→backup fallback.
  const [leaves, setLeaves] = useState<TechnicianLeave[]>([])
  const [leaveModal, setLeaveModal] = useState(false)
  const [leaveForm, setLeaveForm] = useState({ userId: '', fromDate: '', toDate: '', reason: '' })
  // Broader than /lookup/technicians (which omits some finance staff like Fida/Yashora).
  const [assignableUsers, setAssignableUsers] = useState<AssignableUser[]>([])

  // Delete confirm
  const [deleteConfirm, setDeleteConfirm] = useState<{ type: 'sla' | 'holiday' | 'leave'; id: number; name: string } | null>(null)

  // Finance categories (sourced from the admin categories endpoint so we get
  // the AttachmentsRequired flag and the IDs-≥-1000 filter for free).
  const reloadData = () => {
    const h = { Authorization: `Bearer ${localStorage.getItem('token')}` }
    // SLA list is loaded server-side (paged/filtered) by loadSlas() below.
    fetch(apiUrl('/holidays'), { headers: h }).then(r => r.json()).then(res => { if (res.data) setHolidays(res.data) }).catch(() => {})
    fetch(apiUrl('/admin/categories'), { headers: h }).then(r => r.json()).then(res => { if (res.data) setCategoryConfigs(res.data) }).catch(() => {})
    fetch(apiUrl('/admin/finance-config/assignment'), { headers: h }).then(r => r.json()).then(res => { if (res.data) setAssignRows(res.data) }).catch(() => {})
    fetch(apiUrl('/admin/task-assignment'), { headers: h }).then(r => r.json()).then(res => { if (res.data) setTaskAssignRows(res.data) }).catch(() => {})
    fetch(apiUrl('/admin/finance-config/assignee-health'), { headers: h }).then(r => r.json()).then(res => { if (res.data) setAssigneeHealth(res.data) }).catch(() => {})
    fetch(apiUrl('/admin/finance-config/approvers'), { headers: h }).then(r => r.json()).then(res => { if (res.data) setApproverRows(res.data) }).catch(() => {})
    fetch(apiUrl('/admin/finance-config/approvers/sections'), { headers: h }).then(r => r.json()).then(res => { if (res.data) setSectionApprovers(res.data) }).catch(() => {})
    fetch(apiUrl('/admin/finance-config/sections'), { headers: h }).then(r => r.json()).then(res => { if (res.data) setSectionsList(res.data) }).catch(() => {})
    fetch(apiUrl('/holidays/technician-leaves'), { headers: h }).then(r => r.json()).then(res => { if (res.data) setLeaves(res.data) }).catch(() => {})
    fetch(apiUrl('/tasks/assignable-users'), { headers: h }).then(r => r.json()).then(res => { if (res.data) setAssignableUsers(res.data) }).catch(() => {})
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

  // Resilient on-demand load: if the initial reloadData fetch failed (e.g. backend
  // momentarily unreachable), (re)fetch the assignment maps when the tab/view opens
  // and the data is still empty — so a stale session self-heals without a hard refresh.
  useEffect(() => {
    if (tab !== 'autoassign') return
    const h = { Authorization: `Bearer ${localStorage.getItem('token')}` }
    if (assignView === 'task' && taskAssignRows.length === 0)
      fetch(apiUrl('/admin/task-assignment'), { headers: h }).then(r => r.json()).then(res => { if (res.data) setTaskAssignRows(res.data) }).catch(() => {})
    if (assignView === 'ticket' && assignRows.length === 0)
      fetch(apiUrl('/admin/finance-config/assignment'), { headers: h }).then(r => r.json()).then(res => { if (res.data) setAssignRows(res.data) }).catch(() => {})
  }, [tab, assignView]) // eslint-disable-line react-hooks/exhaustive-deps

  // ── Server-side SLA list (paged + section/search filtered) ──────────────────
  const loadSlas = () => {
    const p = new URLSearchParams()
    if (slaSection) p.set('section', slaSection)
    if (slaSearchDebounced) p.set('search', slaSearchDebounced)
    p.set('page', String(slaPage))
    p.set('pageSize', String(SLA_PAGE_SIZE))
    fetch(apiUrl(`/sla?${p.toString()}`), { headers: { Authorization: `Bearer ${localStorage.getItem('token')}` } })
      .then(r => r.json())
      .then(res => {
        const d = res.data
        if (d) { setSlas(d.items || []); setSlaTotal(d.totalCount || 0); setSlaBlankCount(d.blankCount || 0) }
      }).catch(() => {})
  }
  // Debounce the shared search box into the SLA query, and reset to page 1 on change.
  useEffect(() => {
    const t = setTimeout(() => { setSlaSearchDebounced(search); setSlaPage(1) }, 300)
    return () => clearTimeout(t)
  }, [search])
  // (Re)load whenever the section, page, or debounced search changes.
  useEffect(() => { if (tab === 'sla') loadSlas() }, [slaSection, slaPage, slaSearchDebounced, tab]) // eslint-disable-line react-hooks/exhaustive-deps

  // Flip an item's SLA active state straight from the row (enable/disable switch).
  const toggleSlaActive = async (sla: SLAItem) => {
    try {
      await fetch(apiUrl(`/sla/${sla.slaId}`), {
        method: 'POST', headers: authHeaders,
        body: JSON.stringify({ isActive: !sla.isActive }),
      })
      toast.success(sla.isActive ? 'Item disabled' : 'Item enabled')
      loadSlas()
    } catch { toast.error('Failed to update') }
  }

  // ── Cascading lookups for the SLA modal ──────────────────────────────────
  // Clear the child options up-front and flag loading, so the dependent dropdown
  // never shows stale/wrong options from the previous parent while fetching.
  const fetchModalSubCategories = async (categoryId: string) => {
    setModalSubCategories([])
    if (!categoryId) return
    setModalSubLoading(true)
    try {
      const res = await api.get<{ data: { id: number; name: string }[] }>(`/lookup/subcategories/${categoryId}`)
      setModalSubCategories(res.data || [])
    } catch { setModalSubCategories([]) }
    finally { setModalSubLoading(false) }
  }

  const fetchModalItems = async (subCategoryId: string) => {
    setModalItems([])
    if (!subCategoryId) return
    setModalItemLoading(true)
    try {
      const res = await api.get<{ data: { id: number; name: string }[] }>(`/lookup/items/${subCategoryId}`)
      setModalItems(res.data || [])
    } catch { setModalItems([]) }
    finally { setModalItemLoading(false) }
  }

  // ── SLA actions ──────────────────────────────────────────────────────────

  const openSlaEdit = async (sla: SLAItem) => {
    setSlaForm({
      ...emptySlaForm,
      slaName: sla.slaName,
      sectionCode: splitSection(sla.categoryName).sec,
      categoryId: String(sla.categoryId),
      subCategoryId: sla.subCategoryId ? String(sla.subCategoryId) : '',
      itemId: sla.itemId ? String(sla.itemId) : '',
      resolutionDays: sla.resolutionDays,
      resolutionHours: sla.resolutionHours,
      isActive: sla.isActive,
      // Reflect the category's current attachments-required flag so editing the
      // SLA can also flip it (it's a category-level rule).
      attachmentsRequired: categoryConfigs.find(c => c.categoryId === sla.categoryId)?.attachmentsRequired ?? false,
    })
    setSlaStep(2)
    // Pre-populate the cascade so the SubCategory + Item dropdowns are
    // already populated with the right options when the modal opens.
    if (sla.categoryId)    await fetchModalSubCategories(String(sla.categoryId))
    if (sla.subCategoryId) await fetchModalItems(String(sla.subCategoryId))
    setSlaModal({ open: true, editing: sla })
  }

  const saveSla = async () => {
    if (!slaForm.itemId)   { toast.error('Item is required'); return }
    if (!slaModal.editing && slas.some(s => String(s.itemId) === String(slaForm.itemId))) {
      toast.error('An SLA already exists for this item. Edit the existing one instead.'); return
    }
    if (!slaForm.slaName.trim()) { toast.error('SLA name is required'); return }
    if (slaForm.resolutionDays <= 0) {
      toast.error('Resolution must be at least 1 business day'); return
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
      // Persist the attachments-required rule (best-effort; it's a category-level
      // flag and must never block the SLA save).
      try {
        const catId = Number(slaForm.categoryId)
        const currentReq = categoryConfigs.find(c => c.categoryId === catId)?.attachmentsRequired ?? false
        if (catId && slaForm.attachmentsRequired !== currentReq)
          await api.post(`/admin/categories/${catId}/attachments-required`, { attachmentsRequired: slaForm.attachmentsRequired })
      } catch { /* non-critical */ }
      setSlaModal({ open: false, editing: null })
      loadSlas()
    } catch (e) {
      toast.error(e instanceof Error ? e.message : 'Failed to save SLA')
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

  const saveLeave = async () => {
    if (!leaveForm.userId || !leaveForm.fromDate) return
    try {
      await fetch(apiUrl('/holidays/technician-leaves'), { method: 'POST', headers: authHeaders, body: JSON.stringify({
        userId: Number(leaveForm.userId), fromDate: leaveForm.fromDate,
        toDate: leaveForm.toDate || leaveForm.fromDate, reason: leaveForm.reason || null,
      }) })
      toast.success('Leave added')
      setLeaveModal(false)
      setLeaveForm({ userId: '', fromDate: '', toDate: '', reason: '' })
      reloadData()
    } catch { toast.error('Failed to add leave') }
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
        // POST (not DELETE): IIS blocks DELETE/PUT/PATCH in this deployment.
        // Soft-disable: hides the item from ticket creation without destroying the node.
        await fetch(apiUrl(`/sla/${deleteConfirm.id}/delete`), { method: 'POST', headers: authHeaders })
        toast.success('Item disabled')
        loadSlas()
      }
      if (deleteConfirm.type === 'holiday') {
        await fetch(apiUrl(`/holidays/${deleteConfirm.id}/delete`), { method: 'POST', headers: authHeaders })
        toast.success('Holiday removed')
      }
      if (deleteConfirm.type === 'leave') {
        await fetch(apiUrl(`/holidays/technician-leaves/${deleteConfirm.id}/delete`), { method: 'POST', headers: authHeaders })
        toast.success('Leave removed')
      }
      setDeleteConfirm(null)
      reloadData()
    } catch { toast.error('Failed to delete'); setDeleteConfirm(null) }
  }

  const toggleWorkDay = (day: string) => setWorkDays(prev => prev.includes(day) ? prev.filter(d => d !== day) : [...prev, day])

  // ── Derived ──────────────────────────────────────────────────────────────
  // The SLA list is section/search-filtered + paged by the server (slas = current page).
  const isBlankSla = (s: SLAItem) => s.resolutionDays === 0 && s.resolutionHours === 0
  const slaTotalPages = Math.max(1, Math.ceil(slaTotal / SLA_PAGE_SIZE))

  // NOTE: `categoryConfigs` and the /admin/categories endpoint stay. The standalone Categories
  // tab is gone (attachments-required now lives on the taxonomy node, which is the flag that is
  // actually enforced), but the SLA create/edit modal still builds its Category dropdown from
  // categoryConfigs and still POSTs /admin/categories/{id}/attachments-required on save.

  const tabs = [
    { key: 'sla'        as Tab, label: 'SLA Configuration', icon: Clock },
    { key: 'autoassign' as Tab, label: 'Assignment',        icon: Users },
    { key: 'approvers'  as Tab, label: 'Approvers',         icon: ShieldCheck },
    { key: 'taxonomy'   as Tab, label: 'Taxonomy',          icon: FolderTree },
    { key: 'holidays'   as Tab, label: 'Holidays',          icon: Calendar },
    { key: 'hours'      as Tab, label: 'Working Hours',     icon: Timer },
    { key: 'businessunits' as Tab, label: 'Business Units', icon: Building2 },
  ]

  // ── Assignment + approver config (real BU-based model) ──────────────────
  // Dynamic: driven by the DB so a newly-added section appears in every picker.
  const SECTIONS = sectionsList.length
    ? sectionsList.map(s => ({ id: s.sectionId, code: s.code }))
    : [{ id: 1, code: 'AP' }, { id: 2, code: 'AR' }, { id: 3, code: 'BRS' }, { id: 4, code: 'FA' }]
  // Clearable person picker options (0 = Unassigned).
  const personOpts = [{ value: 0, label: 'Unassigned' }, ...assignableUsers.map(u => ({ value: u.userId, label: u.fullName, keywords: u.fullName }))]
  const ROW_CAP = 200
  const matchSearch = (s: string, ...fields: (string | undefined)[]) => !s || fields.some(f => f?.toLowerCase().includes(s.toLowerCase()))

  const assignFiltered = assignRows.filter(r => r.sectionId === cfgSection)
    .filter(r => !cfgBU || r.buCode === cfgBU)
    .filter(r => matchSearch(search, r.mainCatName, r.subCatName, r.itemName, r.buCode, r.primaryName, r.backupName))
  const assignBUs = [...new Set(assignRows.filter(r => r.sectionId === cfgSection).map(r => r.buCode).filter(Boolean))] as string[]

  const taskAssignFiltered = taskAssignRows.filter(r => r.sectionId === cfgSection)
    .filter(r => !cfgBU || r.buCode === cfgBU)
    .filter(r => matchSearch(search, r.mainCatName, r.subCatName, r.itemName, r.buCode, r.taskName, r.assignees))

  // Export the FULL assignment map (all sections + all BUs, not just the current filter).
  // AP uses a round-robin POOL (primaryName/backupName are null); the assignees live in
  // poolMembers as "uid:name|uid:name" — surface those names in the Primary column so the
  // export never looks empty for a configured AP item.
  const poolNames = (poolMembers?: string) =>
    (poolMembers || '').split('|').map(p => p.split(':').slice(1).join(':').trim()).filter(Boolean).join(' | ')
  const exportAssignments = () => {
    const esc = (v: unknown) => `"${String(v ?? '').replace(/"/g, '""')}"`
    const headers = ['Section', 'Business Unit', 'Category', 'Sub-Category', 'Item', 'Primary / Pool Assignees', 'Backup Assignee', 'Source']
    const lines = [...assignRows]
      .sort((a, b) => a.sectionId - b.sectionId || (a.buCode || '').localeCompare(b.buCode || '') || (a.mainCatName || '').localeCompare(b.mainCatName || ''))
      .map(r => {
        const primary = r.primaryName || (r.source === 'pool' ? poolNames(r.poolMembers) : '')
        return [r.sectionCode, r.buCode, r.mainCatName, r.subCatName, r.itemName, primary, r.backupName, r.source].map(esc).join(',')
      })
    const csv = '﻿' + [headers.map(esc).join(','), ...lines].join('\r\n')
    const url = URL.createObjectURL(new Blob([csv], { type: 'text/csv;charset=utf-8' }))
    const a = document.createElement('a')
    a.href = url; a.download = `assignment-map_${new Date().toISOString().split('T')[0]}.csv`
    a.click(); URL.revokeObjectURL(url)
  }

  // Export the FULL task-assignment map (every predefined task + its assignee pool).
  const exportTaskAssignments = () => {
    const esc = (v: unknown) => `"${String(v ?? '').replace(/"/g, '""')}"`
    const headers = ['Section', 'Business Unit', 'Category', 'Sub-Category', 'Item', 'Task', 'Seq', 'Mandatory', 'Requires Approval', 'Auto-Create', 'SLA', 'Priority', 'Task Assignees']
    const lines = [...taskAssignRows]
      .sort((a, b) => a.sectionId - b.sectionId || (a.buCode || '').localeCompare(b.buCode || '') || (a.mainCatName || '').localeCompare(b.mainCatName || '') || (a.seqNo - b.seqNo))
      .map(r => [r.sectionCode, r.buCode, r.mainCatName, r.subCatName, r.itemName, r.taskName, r.seqNo,
        r.isMandatory ? 'Yes' : 'No', r.requiresApproval ? 'Yes' : 'No', r.autoCreate ? 'Yes' : 'No', r.slaText, r.priority, r.assignees].map(esc).join(','))
    const csv = '﻿' + [headers.map(esc).join(','), ...lines].join('\r\n')
    const url = URL.createObjectURL(new Blob([csv], { type: 'text/csv;charset=utf-8' }))
    const a = document.createElement('a')
    a.href = url; a.download = `task-assignment-map_${new Date().toISOString().split('T')[0]}.csv`
    a.click(); URL.revokeObjectURL(url)
  }

  // --- Editable Task Assignment (Admin/Manager/Supervisor) ---
  // Parse a task row's current pool into [{userId, name}] from the CSV ids + " | "-joined names.
  const parseTaskAssignees = (r: any): { userId: number; name: string }[] => {
    const ids = String(r.assigneeIds || '').split(',').map((s: string) => Number(s.trim())).filter(Boolean)
    const names = String(r.assignees || '').split(' | ').map((s: string) => s.trim())
    return ids.map((id, i) => ({ userId: id, name: names[i] || assignableUsers.find(u => u.userId === id)?.fullName || `#${id}` }))
  }
  // Save a task's assignee pool. Never-blank: an empty pool is rejected (client + server).
  const saveTaskAssignees = async (r: any, ids: number[]) => {
    if (ids.length === 0) { toast.error('A task must keep at least one assignee.'); return }
    try {
      await api.post('/admin/task-assignment/set-assignees', {
        predefinedTaskId: r.predefinedTaskId, sectionId: r.sectionId, mainCat: r.mainCatName, subCat: r.subCatName || '', item: r.itemName, taskName: r.taskName, assigneeIds: ids,
      })
      toast.success('Task assignees updated'); reloadData()
    } catch { toast.error('Could not update task assignees') }
  }

  const apprFiltered = approverRows.filter(r => r.sectionId === apprSection)
    .filter(r => !apprBU || r.buCode === apprBU)
    .filter(r => matchSearch(search, r.mainCatName, r.subCatName, r.itemName, r.buCode, r.approverName))
  const apprBUs = [...new Set(approverRows.filter(r => r.sectionId === apprSection).map(r => r.buCode).filter(Boolean))] as string[]
  const apprTotalPages = Math.max(1, Math.ceil(apprFiltered.length / APPR_PAGE_SIZE))
  const apprPageRows = apprFiltered.slice((apprPage - 1) * APPR_PAGE_SIZE, apprPage * APPR_PAGE_SIZE)
  // Reset to page 1 whenever the item-override filters change.
  useEffect(() => { setApprPage(1) }, [apprSection, apprBU, search, apprTab])

  // Save a Primary/Backup change. Node rows write a node override; BU rows write
  // the Section+BU owner. Clearing the primary clears the whole override/owner.
  const saveAssign = async (row: AssignRow, field: 'primary' | 'backup', userId: number | null) => {
    try {
      const primary = field === 'primary' ? userId : (row.primaryUserId ?? null)
      const backup = field === 'backup' ? userId : (row.backupUserId ?? null)
      if (row.editScope === 'node')
        await api.post('/admin/finance-config/assignment/node', { taxonomyId: row.taxonomyId, assigneeUserId: primary, backupUserId: backup })
      else
        await api.post('/admin/finance-config/assignment/bu', { sectionId: row.sectionId, businessUnitId: row.businessUnitId, primaryUserId: primary, backupUserId: backup })
      toast.success('Assignment updated'); reloadData()
    } catch { toast.error('Could not update assignment') }
  }
  // AP pool rows: "uid:name|uid:name" -> [{userId, name}]
  const parsePool = (s?: string) => !s ? [] : s.split('|').map(p => { const i = p.indexOf(':'); return { userId: Number(p.slice(0, i)), name: p.slice(i + 1) } })
  const addPoolMember = async (taxonomyId: number, userId: number) => {
    try { await api.post('/admin/finance-config/assignment/pool/add', { taxonomyId, userId }); toast.success('Added to pool'); reloadData() }
    catch { toast.error('Could not add to pool') }
  }
  const removePoolMember = async (taxonomyId: number, userId: number) => {
    try { await api.post('/admin/finance-config/assignment/pool/remove', { taxonomyId, userId }); toast.success('Removed from pool'); reloadData() }
    catch { toast.error('Could not remove from pool') }
  }
  // Multi-approver: any one of the listed people can approve a task in that
  // section/item. Add/remove individual members (set-based, not single dropdown).
  const addSectionApprover = async (sectionId: number, userId: number) => {
    try { await api.post('/admin/finance-config/approvers/section/add', { sectionId, userId }); toast.success('Approver added'); reloadData() }
    catch { toast.error('Could not add approver') }
  }
  const removeSectionApprover = async (sectionId: number, userId: number) => {
    try { await api.post('/admin/finance-config/approvers/section/remove', { sectionId, userId }); toast.success('Approver removed'); reloadData() }
    catch { toast.error('Could not remove approver') }
  }
  // When a node still inherits the section default, the first per-item add seeds
  // the override with the inherited people first, so adding is additive (the
  // section approvers are kept) rather than silently replacing them with one.
  const addNodeApprover = async (taxonomyId: number, userId: number, seed?: { userId: number }[]) => {
    try {
      for (const m of seed ?? []) if (m.userId !== userId) await api.post('/admin/finance-config/approvers/node/add', { taxonomyId, userId: m.userId })
      await api.post('/admin/finance-config/approvers/node/add', { taxonomyId, userId })
      toast.success('Approver added'); reloadData()
    } catch { toast.error('Could not add approver') }
  }
  const removeNodeApprover = async (taxonomyId: number, userId: number) => {
    try { await api.post('/admin/finance-config/approvers/node/remove', { taxonomyId, userId }); toast.success('Approver removed'); reloadData() }
    catch { toast.error('Could not remove approver') }
  }

  // SLA create stepper: Section drives which categories show; the selected
  // category carries its attachments-required default (a category-level rule).
  const slaSectionOptions = SECTIONS.map(s => ({ value: s.code, label: s.code }))
  const slaCategoryOptions = categoryConfigs
    .filter(c => !slaForm.sectionCode || splitSection(c.categoryName).sec === slaForm.sectionCode)
    .map(c => ({ value: c.categoryId, label: splitSection(c.categoryName).cat || c.categoryName }))
  const slaSelectedCategory = categoryConfigs.find(c => String(c.categoryId) === slaForm.categoryId)
  const slaCanLeaveScope = !!slaForm.itemId
  const slaScopeSummary = [slaForm.sectionCode, slaSelectedCategory ? splitSection(slaSelectedCategory.categoryName).cat : '', modalItems.find(i => String(i.id) === slaForm.itemId)?.name].filter(Boolean).join(' › ')
  // Block a second SLA for an item that already has one (creating only).
  const slaDuplicate = !slaModal.editing && !!slaForm.itemId && slas.some(s => String(s.itemId) === String(slaForm.itemId))
  const slaDetailScope = slaModal.editing ? `${slaModal.editing.categoryName} › ${slaModal.editing.itemName || '—'}` : (slaScopeSummary || '—')

  return (
    <div className="flex flex-col gap-5 min-h-0 h-[calc(100vh-6rem)] sm:h-[calc(100vh-7rem)]">
      <div className="shrink-0 flex items-center justify-between flex-wrap gap-3">
        <div>
          <h1 className="text-[22px] font-semibold text-foreground tracking-tight">Settings</h1>
          <p className="text-[13px] text-muted-foreground mt-0.5">
            Configure SLAs, auto-assignment, task approvers, attachment rules, holidays, and working hours
          </p>
        </div>
        {/* No "Add SLA": every taxonomy item is already listed below and editable in place.
            New items appear automatically (as red "No SLA set" rows) when added in the Taxonomy tab. */}
        {tab === 'holidays' && <Button onClick={() => setHolidayModal(true)} className="gap-2" style={{ background: 'linear-gradient(135deg, #B8962E 0%, #D4AF5A 100%)', color: '#0C1524' }}><Plus className="h-4 w-4" /> Add Holiday</Button>}
      </div>

      <div className="shrink-0 flex items-center gap-1 rounded-lg p-0.5 w-fit" style={{ background: isDark ? 'rgba(255,255,255,0.05)' : '#F1F5F9' }}>
        {tabs.map(t => (
          <button key={t.key} onClick={() => setTab(t.key)} className={cn('flex items-center gap-1.5 px-3 py-1.5 rounded-md text-[12px] font-medium transition-all cursor-pointer', tab === t.key ? 'bg-card text-foreground shadow-sm' : 'text-muted-foreground hover:text-foreground')}>
            <t.icon className="h-3.5 w-3.5" /> {t.label}
          </button>
        ))}
      </div>

      <div className="flex-1 min-h-0 overflow-auto">
      {/* ──────────────── SLA Tab ──────────────── */}
      {tab === 'sla' && (
        <>
          {slaBlankCount > 0 && (
            <div className="flex items-start gap-2.5 rounded-lg border border-destructive/40 bg-destructive/10 px-4 py-3">
              <AlertTriangle className="h-4 w-4 text-destructive mt-0.5 shrink-0" />
              <div className="text-[12.5px]">
                <p className="font-semibold text-destructive">{slaBlankCount} item{slaBlankCount > 1 ? 's have' : ' has'} no SLA configured</p>
                <p className="text-muted-foreground mt-0.5">
                  {slaBlankCount > 1 ? 'These items are' : 'This item is'} hidden from ticket creation, so no ticket can be raised for {slaBlankCount > 1 ? 'them' : 'it'} (a ticket is never created without a due date). Set a standard resolution time (rows highlighted in red below) to make {slaBlankCount > 1 ? 'them' : 'it'} selectable.
                  {search && <>{' '}<button onClick={() => setSearch('')} className="underline text-destructive hover:opacity-80">Clear search</button> to see all.</>}
                </p>
              </div>
            </div>
          )}
          {/* Section filter tabs (dynamic from the configured sections) */}
          <div className="flex items-center gap-1.5 flex-wrap">
            {[{ code: '', name: 'All' }, ...sectionsList.map(s => ({ code: s.code, name: s.code }))].map(s => (
              <button key={s.code || 'all'} onClick={() => { setSlaSection(s.code); setSlaPage(1) }}
                className={cn('px-3 py-1.5 rounded-md text-[12px] font-medium transition-all cursor-pointer',
                  slaSection === s.code ? 'bg-foreground text-background' : 'bg-muted text-muted-foreground hover:text-foreground')}>
                {s.name}
              </button>
            ))}
          </div>
          <div className="relative max-w-xs">
            <Search className="absolute left-3 top-1/2 -translate-y-1/2 h-4 w-4 text-muted-foreground/40" />
            <Input placeholder="Search category, sub-category, item..." value={search} onChange={e => setSearch(e.target.value)} className="pl-9 h-9 text-[13px]" />
          </div>
          <Card style={{ boxShadow: '0 1px 2px rgba(0,0,0,0.04), 0 3px 10px rgba(0,0,0,0.05)' }}>
            <div className="overflow-x-auto overflow-y-auto max-h-[70vh]">
              <table className="w-full">
                <thead className="sticky top-0 z-10 [&_th]:bg-card">
                  <tr style={{ borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0'}` }}>
                    {['#', 'Section', 'Category', 'Sub-Category', 'Item', 'Resolution', 'Status', ''].map(col => (
                      <th key={col || 'a'} className="text-left py-3 px-5 text-[11px] font-semibold uppercase text-muted-foreground tracking-wider">{col}</th>
                    ))}
                  </tr>
                </thead>
                <tbody>
                  {slas.map((sla, i) => (
                    <tr key={sla.slaId} className="transition-colors duration-100 hover:bg-accent/20 cursor-pointer"
                      onClick={() => openSlaEdit(sla)}
                      style={{ borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.03)' : '#F1F5F9'}`,
                        backgroundColor: isBlankSla(sla) ? (isDark ? 'rgba(239,68,68,0.12)' : 'rgba(239,68,68,0.07)') : (i % 2 === 1 ? (isDark ? 'rgba(255,255,255,0.01)' : '#FAFBFD') : 'transparent'),
                        boxShadow: isBlankSla(sla) ? 'inset 3px 0 0 var(--color-destructive, #EF4444)' : undefined }}>
                      <td className="py-3 px-5 text-[12px] text-muted-foreground tabular-nums">{(slaPage - 1) * SLA_PAGE_SIZE + i + 1}</td>
                      <td className="py-3 px-5">{splitSection(sla.categoryName).sec ? <Badge variant="muted">{splitSection(sla.categoryName).sec}</Badge> : <span className="text-[12px] text-muted-foreground">—</span>}</td>
                      <td className="py-3 px-5 text-[13px] text-foreground font-medium max-w-[200px] truncate">{splitSection(sla.categoryName).cat}</td>
                      <td className="py-3 px-5 text-[12px] text-muted-foreground max-w-[200px] truncate">{sla.subCategoryName || ''}</td>
                      <td className="py-3 px-5">
                        <div className="flex items-center gap-2">
                          <Clock className="h-3.5 w-3.5 text-info" />
                          <span className="text-[13px] text-foreground">{sla.itemName || sla.slaName}</span>
                        </div>
                      </td>
                      <td className="py-3 px-5">
                        {sla.resolutionDays === 0 && sla.resolutionHours === 0 ? (
                          <span className="text-[12px] font-semibold text-destructive">No SLA set</span>
                        ) : (
                          <span className="text-[13px] font-bold tabular-nums" style={{ color: isDark ? '#FFF' : 'var(--color-foreground)' }}>
                            {sla.resolutionDays > 0 ? `${sla.resolutionDays}d` : ''}
                          </span>
                        )}
                      </td>
                      <td className="py-3 px-5"><Badge variant={sla.isActive ? 'success' : 'muted'}>{sla.isActive ? 'Active' : 'Inactive'}</Badge></td>
                      <td className="py-3 px-5" onClick={e => e.stopPropagation()}>
                        <div className="flex items-center gap-2">
                          <button onClick={() => openSlaEdit(sla)} className="p-1.5 rounded-md hover:bg-accent/10 text-muted-foreground hover:text-foreground transition-colors cursor-pointer" title="Edit"><Edit2 className="h-3.5 w-3.5" /></button>
                          {/* Enable / disable switch (replaces delete; delete/disable also available in Edit) */}
                          <button onClick={() => toggleSlaActive(sla)} title={sla.isActive ? 'Disable item' : 'Enable item'} className="cursor-pointer">
                            <span className={cn('relative inline-flex h-[18px] w-8 items-center rounded-full transition-colors', sla.isActive ? 'bg-success' : 'bg-muted-foreground/40')}>
                              <span className={cn('inline-block h-3.5 w-3.5 transform rounded-full bg-white shadow transition-transform', sla.isActive ? 'translate-x-[15px]' : 'translate-x-0.5')} />
                            </span>
                          </button>
                        </div>
                      </td>
                    </tr>
                  ))}
                  {slas.length === 0 && (
                    <tr>
                      <td colSpan={8} className="py-10 text-center text-[13px] text-muted-foreground">
                        No SLAs {(search || slaSection) ? 'match this filter.' : 'configured yet.'}
                      </td>
                    </tr>
                  )}
                </tbody>
              </table>
            </div>
            <div className="flex items-center justify-between px-5 py-3 text-[12px] text-muted-foreground" style={{ borderTop: `1px solid ${isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0'}` }}>
              <span>{slaTotal.toLocaleString()} item{slaTotal !== 1 ? 's' : ''}{slaSection ? ` in ${slaSection}` : ''}</span>
              <div className="flex items-center gap-2">
                <span>Page {slaPage} of {slaTotalPages}</span>
                <button disabled={slaPage <= 1} onClick={() => setSlaPage(p => Math.max(1, p - 1))}
                  className="p-1 rounded-md border disabled:opacity-40 enabled:hover:bg-accent/10 enabled:cursor-pointer"><ChevronLeft className="h-4 w-4" /></button>
                <button disabled={slaPage >= slaTotalPages} onClick={() => setSlaPage(p => Math.min(slaTotalPages, p + 1))}
                  className="p-1 rounded-md border disabled:opacity-40 enabled:hover:bg-accent/10 enabled:cursor-pointer"><ChevronRight className="h-4 w-4" /></button>
              </div>
            </div>
          </Card>
        </>
      )}


      {/* ──────────────── Assignment Tab ──────────────── */}
      {/* Shows the real assignee per item: AP/AR are set per item, BRS/FA per
          Business Unit. Edit the Primary or Backup inline; changes take effect
          immediately for new tickets. */}
      {tab === 'autoassign' && (
        <>
          {/* Ticket vs Task assignment sub-view */}
          <div className="flex items-center gap-1 rounded-lg p-0.5 w-fit" style={{ background: isDark ? 'rgba(255,255,255,0.05)' : '#F1F5F9' }}>
            {([['ticket', 'Ticket Assignment'], ['task', 'Task Assignment']] as const).map(([v, label]) => (
              <button key={v} onClick={() => setAssignView(v)}
                className={cn('px-3 py-1 rounded-md text-[12px] font-medium transition-all cursor-pointer', assignView === v ? 'bg-card text-foreground shadow-sm' : 'text-muted-foreground hover:text-foreground')}>{label}</button>
            ))}
          </div>
          <div className="flex items-center gap-3 flex-wrap">
            <div className="flex items-center gap-1 rounded-lg p-0.5" style={{ background: isDark ? 'rgba(255,255,255,0.05)' : '#F1F5F9' }}>
              {SECTIONS.map(s => (
                <button key={s.id} onClick={() => { setCfgSection(s.id); setCfgBU('') }}
                  className={cn('px-3 py-1 rounded-md text-[12px] font-medium transition-all cursor-pointer', cfgSection === s.id ? 'bg-card text-foreground shadow-sm' : 'text-muted-foreground hover:text-foreground')}>{s.code}</button>
              ))}
            </div>
            <Select value={cfgBU} onChange={e => setCfgBU(e.target.value)} className="h-9 max-w-[200px]"
              options={[{ value: '', label: 'All Business Units' }, ...assignBUs.map(b => ({ value: b, label: b }))]} />
            <div className="relative flex-1 min-w-[180px] max-w-[300px]">
              <Search className="absolute left-3 top-1/2 -translate-y-1/2 h-4 w-4 text-muted-foreground/40" />
              <Input placeholder="Search category or item..." value={search} onChange={e => setSearch(e.target.value)} className="pl-9 h-9 text-[13px]" />
            </div>
            <Button variant="outline" size="sm" onClick={assignView === 'task' ? exportTaskAssignments : exportAssignments} disabled={assignView === 'task' ? !taskAssignRows.length : !assignRows.length} className="gap-1.5 ml-auto">
              <Download className="h-3.5 w-3.5" /> Export CSV
            </Button>
          </div>
          {assignView === 'ticket' && (<>
          <p className="text-[11px] text-muted-foreground">{cfgSection === 1
            ? 'New tickets rotate across the eligible staff listed for each item.'
            : 'New tickets are assigned to the Primary. If the Primary is on leave, the Backup is assigned instead.'}</p>
          {assigneeHealth.some(hh => hh.unmapped > 0) && (
            <div className="flex items-start gap-2.5 rounded-lg border border-amber-400/50 px-4 py-2.5" style={{ background: isDark ? 'rgba(245,158,11,0.08)' : '#FFFBEB' }}>
              <AlertTriangle className="h-4 w-4 text-amber-600 mt-0.5 shrink-0" />
              <div className="text-[12px]">
                <p className="font-semibold text-amber-700 dark:text-amber-400">
                  {assigneeHealth.reduce((n, hh) => n + hh.unmapped, 0)} item{assigneeHealth.reduce((n, hh) => n + hh.unmapped, 0) === 1 ? '' : 's'} have no assignee mapped
                </p>
                <p className="text-muted-foreground mt-0.5">
                  Tickets raised for these land unassigned (no owner or round-robin pool). Map a Primary below.{' '}
                  {assigneeHealth.filter(hh => hh.unmapped > 0).map(hh => (
                    <button key={hh.sectionId} onClick={() => setCfgSection(hh.sectionId)} className="underline text-amber-700 dark:text-amber-400 hover:opacity-80 mr-2">{hh.sectionCode}: {hh.unmapped}</button>
                  ))}
                </p>
              </div>
            </div>
          )}
          <Card style={{ boxShadow: '0 1px 2px rgba(0,0,0,0.04), 0 3px 10px rgba(0,0,0,0.05)' }}>
            <div className="overflow-x-auto overflow-y-auto max-h-[70vh]">
              <table className="w-full">
                <thead className="sticky top-0 z-10 [&_th]:bg-card">
                  <tr style={{ borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0'}` }}>
                    {['#', 'Section', 'Business Unit', 'Category', 'Sub-Category', 'Item', 'Primary', 'Backup'].map(col => (
                      <th key={col || 'a'} className="text-left py-2.5 px-4 text-[11px] font-semibold uppercase text-muted-foreground tracking-wider">{col}</th>
                    ))}
                  </tr>
                </thead>
                <tbody>
                  {assignFiltered.slice(0, ROW_CAP).map((row, i) => (
                    <tr key={row.taxonomyId ?? `bu-${row.sectionId}-${row.businessUnitId}`}
                      style={{ borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.03)' : '#F1F5F9'}`, backgroundColor: row.source === 'none' ? (isDark ? 'rgba(245,158,11,0.06)' : 'rgba(245,158,11,0.05)') : (i % 2 === 1 ? (isDark ? 'rgba(255,255,255,0.01)' : '#FAFBFD') : 'transparent') }}>
                      <td className="py-2 px-4 text-[12px] text-muted-foreground tabular-nums">{i + 1}</td>
                      <td className="py-2 px-4"><Badge variant="muted">{row.sectionCode}</Badge></td>
                      <td className="py-2 px-4 text-[12px] text-foreground">{row.buCode || '—'}</td>
                      <td className="py-2 px-4 text-[12px] text-muted-foreground max-w-[160px] truncate">{row.mainCatName}</td>
                      <td className="py-2 px-4 text-[12px] text-muted-foreground max-w-[150px] truncate">{row.subCatName || '—'}</td>
                      <td className="py-2 px-4 text-[12px] text-foreground max-w-[170px] truncate">{row.itemName || (row.editScope === 'bu' ? 'All items' : '—')}</td>
                      {row.editScope === 'pool' ? (
                        <td className="py-2 px-4" colSpan={2}>
                          <div className="flex flex-wrap items-center gap-1.5">
                            {parsePool(row.poolMembers).map(m => (
                              <span key={m.userId} className="inline-flex items-center gap-1 rounded-full px-2.5 py-1 text-[11px] font-medium"
                                style={{ background: isDark ? 'rgba(124,58,237,0.15)' : '#F5F3FF', color: isDark ? '#C4B5FD' : '#5B21B6', border: `1px solid ${isDark ? 'rgba(124,58,237,0.25)' : '#DDD6FE'}` }}>
                                {m.name}
                                <button onClick={() => removePoolMember(row.taxonomyId as number, m.userId)} className="rounded-full hover:bg-destructive/15 hover:text-destructive p-0.5 cursor-pointer" title="Remove"><X className="h-3 w-3" /></button>
                              </span>
                            ))}
                            {parsePool(row.poolMembers).length === 0 && <span className="text-[12px] text-muted-foreground italic">No staff assigned</span>}
                            <div className="w-[150px]"><SearchableSelect value={0} onChange={v => { const id = Number(v); if (id) addPoolMember(row.taxonomyId as number, id) }} options={personOpts} placeholder="+ Add staff" /></div>
                          </div>
                        </td>
                      ) : (
                        <>
                          <td className="py-2 px-4"><SearchableSelect value={row.primaryUserId ?? 0} onChange={v => saveAssign(row, 'primary', Number(v) || null)} options={personOpts} placeholder="Unassigned" className="min-w-[150px]" /></td>
                          <td className="py-2 px-4"><SearchableSelect value={row.backupUserId ?? 0} onChange={v => saveAssign(row, 'backup', Number(v) || null)} options={personOpts} placeholder="None" className="min-w-[150px]" /></td>
                        </>
                      )}
                    </tr>
                  ))}
                  {assignFiltered.length === 0 && (
                    <tr><td colSpan={8} className="py-10 text-center text-[13px] text-muted-foreground">No items for this filter.</td></tr>
                  )}
                </tbody>
              </table>
            </div>
            <div className="px-5 py-3 text-[12px] text-muted-foreground" style={{ borderTop: `1px solid ${isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0'}` }}>
              Showing {Math.min(assignFiltered.length, ROW_CAP)} of {assignFiltered.length} items{assignFiltered.length > ROW_CAP ? ' · refine the filter to see more' : ''}
            </div>
          </Card>
          </>)}

          {assignView === 'task' && (
            <Card style={{ boxShadow: '0 1px 2px rgba(0,0,0,0.04), 0 3px 10px rgba(0,0,0,0.05)' }}>
              <p className="text-[11px] text-muted-foreground px-5 pt-3">
                {canEditTaskAssign
                  ? <>Edit each predefined task's assignee pool inline — add or remove staff; a task must always keep at least one assignee. Each row is one business unit; a change applies to that BU only.</>
                  : <>Read-only view of each predefined task and its assignee pool. Edit tasks under Settings &gt; Taxonomy.</>}
              </p>
              <div className="overflow-x-auto overflow-y-auto max-h-[70vh]">
                <table className="w-full">
                  <thead className="sticky top-0 z-10 [&_th]:bg-card">
                    <tr style={{ borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0'}` }}>
                      {['#', 'BU', 'Category', 'Sub-Category', 'Item', 'Task', 'Seq', 'Flags', 'SLA', 'Priority', 'Task Assignees'].map(col => (
                        <th key={col} className="text-left py-2.5 px-4 text-[11px] font-semibold uppercase text-muted-foreground tracking-wider">{col}</th>
                      ))}
                    </tr>
                  </thead>
                  <tbody>
                    {taskAssignFiltered.slice(0, ROW_CAP).map((r, i) => (
                      <tr key={r.predefinedTaskId}
                        style={{ borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.03)' : '#F1F5F9'}`, backgroundColor: !r.assignees ? (isDark ? 'rgba(245,158,11,0.06)' : 'rgba(245,158,11,0.05)') : (i % 2 === 1 ? (isDark ? 'rgba(255,255,255,0.01)' : '#FAFBFD') : 'transparent') }}>
                        <td className="py-2 px-4 text-[12px] text-muted-foreground tabular-nums">{i + 1}</td>
                        <td className="py-2 px-4 text-[12px] text-foreground">{r.buCode || '—'}</td>
                        <td className="py-2 px-4 text-[12px] text-muted-foreground max-w-[150px] truncate">{r.mainCatName}</td>
                        <td className="py-2 px-4 text-[12px] text-muted-foreground max-w-[140px] truncate">{r.subCatName || '—'}</td>
                        <td className="py-2 px-4 text-[12px] text-foreground max-w-[150px] truncate">{r.itemName}</td>
                        <td className="py-2 px-4 text-[12px] text-foreground max-w-[160px] truncate">{r.taskName}</td>
                        <td className="py-2 px-4 text-[12px] text-muted-foreground tabular-nums">{r.seqNo}</td>
                        <td className="py-2 px-4">
                          <div className="flex flex-wrap gap-1 text-[10px]">
                            <span className={cn('rounded-full px-1.5 py-0.5', r.isMandatory ? 'bg-slate-200 text-slate-700 dark:bg-slate-700/40 dark:text-slate-200' : 'bg-slate-100 text-slate-500')}>{r.isMandatory ? 'Mandatory' : 'Optional'}</span>
                            {r.requiresApproval && <span className="rounded-full px-1.5 py-0.5 bg-amber-100 text-amber-700 dark:bg-amber-950/40 dark:text-amber-300">Needs approval</span>}
                            {r.autoCreate && <span className="rounded-full px-1.5 py-0.5 bg-blue-100 text-blue-700 dark:bg-blue-950/40 dark:text-blue-300">Auto-create</span>}
                          </div>
                        </td>
                        <td className="py-2 px-4 text-[12px] text-muted-foreground whitespace-nowrap">{r.slaText || '—'}</td>
                        <td className="py-2 px-4 text-[12px] text-muted-foreground">{r.priority || '—'}</td>
                        <td className="py-2 px-4 text-[12px] text-foreground max-w-[340px]">
                          {canEditTaskAssign ? (() => {
                            const members = parseTaskAssignees(r)
                            const currentIds = members.map(m => m.userId)
                            return (
                              <div className="flex flex-wrap items-center gap-1.5">
                                {members.map(m => (
                                  <span key={m.userId} className="inline-flex items-center gap-1 rounded-full px-2.5 py-1 text-[11px] font-medium"
                                    style={{ background: isDark ? 'rgba(37,99,235,0.15)' : '#EFF6FF', color: isDark ? '#93C5FD' : '#1D4ED8', border: `1px solid ${isDark ? 'rgba(37,99,235,0.25)' : '#DBEAFE'}` }}>
                                    {m.name}
                                    <button
                                      onClick={() => members.length > 1
                                        ? saveTaskAssignees(r, currentIds.filter(id => id !== m.userId))
                                        : toast.error('A task must keep at least one assignee.')}
                                      className={cn('rounded-full p-0.5', members.length <= 1 ? 'opacity-30 cursor-not-allowed' : 'hover:bg-destructive/15 hover:text-destructive cursor-pointer')}
                                      title={members.length <= 1 ? 'At least one assignee is required' : 'Remove'}><X className="h-3 w-3" /></button>
                                  </span>
                                ))}
                                {members.length === 0 && <span className="text-[11px] text-amber-600 italic">No staff assigned</span>}
                                <div className="w-[150px]"><SearchableSelect value={0}
                                  onChange={v => { const id = Number(v); if (id && !currentIds.includes(id)) saveTaskAssignees(r, [...currentIds, id]) }}
                                  options={assignableUsers.filter(u => !currentIds.includes(u.userId)).map(u => ({ value: u.userId, label: u.fullName, keywords: u.fullName }))}
                                  placeholder="+ Add staff" /></div>
                              </div>
                            )
                          })() : (r.assignees || <span className="text-amber-600 italic">No staff assigned</span>)}
                        </td>
                      </tr>
                    ))}
                    {taskAssignFiltered.length === 0 && (
                      <tr><td colSpan={11} className="py-10 text-center text-[13px] text-muted-foreground">No predefined tasks for this filter.</td></tr>
                    )}
                  </tbody>
                </table>
              </div>
              <div className="px-5 py-3 text-[12px] text-muted-foreground" style={{ borderTop: `1px solid ${isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0'}` }}>
                Showing {Math.min(taskAssignFiltered.length, ROW_CAP)} of {taskAssignFiltered.length} tasks{taskAssignFiltered.length > ROW_CAP ? ' · refine the filter to see more' : ''}
              </div>
            </Card>
          )}
        </>
      )}

      {/* ──────────────── Approvers Tab ──────────────── */}
      {/* Section default approver + optional per-item override. When a task that
          needs approval is completed, the approver resolves item override first,
          then the section default. */}
      {tab === 'approvers' && (
        <>
          <div className="flex items-center gap-1 rounded-lg p-0.5 w-fit" style={{ background: isDark ? 'rgba(255,255,255,0.05)' : '#F1F5F9' }}>
            {([{ k: 'section', label: 'Section defaults' }, { k: 'item', label: 'Per-item override' }] as const).map(t => (
              <button key={t.k} onClick={() => setApprTab(t.k)}
                className={cn('px-3 py-1.5 rounded-md text-[12px] font-medium transition-all cursor-pointer', apprTab === t.k ? 'bg-card text-foreground shadow-sm' : 'text-muted-foreground hover:text-foreground')}>{t.label}</button>
            ))}
          </div>

          {apprTab === 'section' && (
          <div>
            <h3 className="text-[13px] font-semibold text-foreground mb-2">Default approver per section</h3>
            <Card style={{ boxShadow: '0 1px 2px rgba(0,0,0,0.04), 0 3px 10px rgba(0,0,0,0.05)' }}>
              <div className="overflow-x-auto overflow-y-auto max-h-[70vh]">
                <table className="w-full">
                  <thead className="sticky top-0 z-10 [&_th]:bg-card">
                    <tr style={{ borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0'}` }}>
                      {['Section', 'Approver'].map(col => (
                        <th key={col} className="text-left py-2.5 px-4 text-[11px] font-semibold uppercase text-muted-foreground tracking-wider">{col}</th>
                      ))}
                    </tr>
                  </thead>
                  <tbody>
                    {sectionApprovers.map((s, i) => (
                      <tr key={s.sectionId} style={{ borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.03)' : '#F1F5F9'}`, backgroundColor: i % 2 === 1 ? (isDark ? 'rgba(255,255,255,0.01)' : '#FAFBFD') : 'transparent' }}>
                        <td className="py-2.5 px-4"><Badge variant="muted">{s.sectionCode}</Badge></td>
                        <td className="py-2.5 px-4">
                          <div className="flex flex-wrap items-center gap-1.5">
                            {parsePool(s.approvers).map(m => (
                              <span key={m.userId} className="inline-flex items-center gap-1 rounded-full px-2.5 py-1 text-[11px] font-medium"
                                style={{ background: isDark ? 'rgba(16,185,129,0.15)' : '#ECFDF5', color: isDark ? '#6EE7B7' : '#065F46', border: `1px solid ${isDark ? 'rgba(16,185,129,0.25)' : '#A7F3D0'}` }}>
                                {m.name}
                                <button onClick={() => removeSectionApprover(s.sectionId, m.userId)} className="rounded-full hover:bg-destructive/15 hover:text-destructive p-0.5 cursor-pointer" title="Remove"><X className="h-3 w-3" /></button>
                              </span>
                            ))}
                            {parsePool(s.approvers).length === 0 && <span className="text-[12px] text-muted-foreground italic">No approver set</span>}
                            <div className="w-[180px]"><SearchableSelect value={0} onChange={v => { const id = Number(v); if (id) addSectionApprover(s.sectionId, id) }} options={personOpts} placeholder="+ Add approver" /></div>
                          </div>
                        </td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              </div>
            </Card>
          </div>
          )}

          {apprTab === 'item' && (
          <div>
            <h3 className="text-[13px] font-semibold text-foreground mb-2">Per-item override <span className="font-normal text-muted-foreground">(optional, takes priority over the section default)</span></h3>
            <div className="flex items-center gap-3 flex-wrap mb-3">
              <div className="flex items-center gap-1 rounded-lg p-0.5" style={{ background: isDark ? 'rgba(255,255,255,0.05)' : '#F1F5F9' }}>
                {SECTIONS.map(s => (
                  <button key={s.id} onClick={() => { setApprSection(s.id); setApprBU('') }}
                    className={cn('px-3 py-1 rounded-md text-[12px] font-medium transition-all cursor-pointer', apprSection === s.id ? 'bg-card text-foreground shadow-sm' : 'text-muted-foreground hover:text-foreground')}>{s.code}</button>
                ))}
              </div>
              <Select value={apprBU} onChange={e => setApprBU(e.target.value)} className="h-9 max-w-[200px]"
                options={[{ value: '', label: 'All Business Units' }, ...apprBUs.map(b => ({ value: b, label: b }))]} />
              <div className="relative flex-1 min-w-[180px] max-w-[300px]">
                <Search className="absolute left-3 top-1/2 -translate-y-1/2 h-4 w-4 text-muted-foreground/40" />
                <Input placeholder="Search category or item..." value={search} onChange={e => setSearch(e.target.value)} className="pl-9 h-9 text-[13px]" />
              </div>
            </div>
            <Card style={{ boxShadow: '0 1px 2px rgba(0,0,0,0.04), 0 3px 10px rgba(0,0,0,0.05)' }}>
              <div className="overflow-x-auto overflow-y-auto max-h-[70vh]">
                <table className="w-full">
                  <thead className="sticky top-0 z-10 [&_th]:bg-card">
                    <tr style={{ borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0'}` }}>
                      {['#', 'Business Unit', 'Category', 'Sub-Category', 'Item', 'Approver', 'Source'].map(col => (
                        <th key={col || 'a'} className="text-left py-2.5 px-4 text-[11px] font-semibold uppercase text-muted-foreground tracking-wider">{col}</th>
                      ))}
                    </tr>
                  </thead>
                  <tbody>
                    {apprPageRows.map((row, i) => (
                      <tr key={row.taxonomyId} style={{ borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.03)' : '#F1F5F9'}`, backgroundColor: i % 2 === 1 ? (isDark ? 'rgba(255,255,255,0.01)' : '#FAFBFD') : 'transparent' }}>
                        <td className="py-2 px-4 text-[12px] text-muted-foreground tabular-nums">{(apprPage - 1) * APPR_PAGE_SIZE + i + 1}</td>
                        <td className="py-2 px-4 text-[12px] text-foreground">{row.buCode || '—'}</td>
                        <td className="py-2 px-4 text-[12px] text-muted-foreground max-w-[160px] truncate">{row.mainCatName}</td>
                        <td className="py-2 px-4 text-[12px] text-muted-foreground max-w-[150px] truncate">{row.subCatName || '—'}</td>
                        <td className="py-2 px-4 text-[12px] text-foreground max-w-[170px] truncate">{row.itemName || '—'}</td>
                        <td className="py-2 px-4">
                          <div className="flex flex-wrap items-center gap-1.5">
                            {parsePool(row.approverMembers).map(m => (
                              <span key={m.userId} className="inline-flex items-center gap-1 rounded-full px-2.5 py-1 text-[11px] font-medium"
                                style={row.source === 'node'
                                  ? { background: isDark ? 'rgba(16,185,129,0.15)' : '#ECFDF5', color: isDark ? '#6EE7B7' : '#065F46', border: `1px solid ${isDark ? 'rgba(16,185,129,0.25)' : '#A7F3D0'}` }
                                  : { background: isDark ? 'rgba(255,255,255,0.04)' : '#F1F5F9', color: isDark ? 'rgba(255,255,255,0.55)' : '#64748B', border: `1px dashed ${isDark ? 'rgba(255,255,255,0.15)' : '#CBD5E1'}` }}>
                                {m.name}
                                {row.source === 'node' && <button onClick={() => removeNodeApprover(row.taxonomyId, m.userId)} className="rounded-full hover:bg-destructive/15 hover:text-destructive p-0.5 cursor-pointer" title="Remove"><X className="h-3 w-3" /></button>}
                              </span>
                            ))}
                            {parsePool(row.approverMembers).length === 0 && <span className="text-[12px] text-muted-foreground italic">None</span>}
                            <div className="w-[150px]"><SearchableSelect value={0} onChange={v => { const id = Number(v); if (id) addNodeApprover(row.taxonomyId, id, row.source === 'section' ? parsePool(row.approverMembers) : undefined) }} options={personOpts} placeholder={row.source === 'section' ? '+ Override' : '+ Add'} /></div>
                          </div>
                        </td>
                        <td className="py-2 px-4"><span className="text-[11px] text-muted-foreground">{row.source === 'node' ? 'item override' : row.source === 'section' ? 'section default' : '—'}</span></td>
                      </tr>
                    ))}
                    {apprFiltered.length === 0 && (
                      <tr><td colSpan={7} className="py-10 text-center text-[13px] text-muted-foreground">No items for this filter.</td></tr>
                    )}
                  </tbody>
                </table>
              </div>
              <div className="flex items-center justify-between px-5 py-3 text-[12px] text-muted-foreground" style={{ borderTop: `1px solid ${isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0'}` }}>
                <span>{apprFiltered.length.toLocaleString()} item{apprFiltered.length !== 1 ? 's' : ''} in {SECTIONS.find(s => s.id === apprSection)?.code}</span>
                <div className="flex items-center gap-2">
                  <span>Page {apprPage} of {apprTotalPages}</span>
                  <button disabled={apprPage <= 1} onClick={() => setApprPage(p => Math.max(1, p - 1))} className="p-1 rounded-md border disabled:opacity-40 enabled:hover:bg-accent/10 enabled:cursor-pointer"><ChevronLeft className="h-4 w-4" /></button>
                  <button disabled={apprPage >= apprTotalPages} onClick={() => setApprPage(p => Math.min(apprTotalPages, p + 1))} className="p-1 rounded-md border disabled:opacity-40 enabled:hover:bg-accent/10 enabled:cursor-pointer"><ChevronRight className="h-4 w-4" /></button>
                </div>
              </div>
            </Card>
          </div>
          )}
        </>
      )}

      {/* ──────────────── Holidays Tab ──────────────── */}
      {tab === 'holidays' && (
        <div className="space-y-4">
        <HolidayCalendar
          holidays={holidays}
          workDays={workDays}
          isDark={isDark}
          onAddDate={(d) => { setHolidayForm({ holidayDate: d, description: '' }); setHolidayModal(true) }}
          onRemoveHoliday={(h) => setDeleteConfirm({ type: 'holiday', id: h.holidayId, name: h.description || new Date(h.holidayDate).toLocaleDateString('en-GB', { day: '2-digit', month: 'short', year: 'numeric' }) })}
        />
        <Card style={{ boxShadow: '0 1px 2px rgba(0,0,0,0.04), 0 3px 10px rgba(0,0,0,0.05)' }}>
          <div className="overflow-x-auto overflow-y-auto max-h-[70vh]">
            <table className="w-full">
              <thead className="sticky top-0 z-10 [&_th]:bg-card">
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

        {/* Technician Leaves — a tech on leave today is skipped for BRS/FA assignment (backup is used). */}
        <Card style={{ boxShadow: '0 1px 2px rgba(0,0,0,0.04), 0 3px 10px rgba(0,0,0,0.05)' }}>
          <div className="flex items-center justify-between px-5 py-3.5" style={{ borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0'}` }}>
            <div>
              <h3 className="text-[14px] font-semibold text-foreground">Technician Leaves</h3>
              <p className="text-[11px] text-muted-foreground mt-0.5">A technician on leave is automatically skipped, and their backup is assigned instead.</p>
            </div>
            <Button size="sm" onClick={() => setLeaveModal(true)} className="gap-2" style={{ background: 'linear-gradient(135deg, #B8962E 0%, #D4AF5A 100%)', color: '#0C1524' }}><Plus className="h-4 w-4" /> Add Leave</Button>
          </div>
          <div className="overflow-x-auto overflow-y-auto max-h-[70vh]">
            <table className="w-full">
              <thead className="sticky top-0 z-10 [&_th]:bg-card">
                <tr style={{ borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0'}` }}>
                  {['#', 'Technician', 'From', 'To', 'Reason', 'Status', ''].map(col => (
                    <th key={col || 'a'} className="text-left py-3 px-5 text-[11px] font-semibold uppercase text-muted-foreground tracking-wider">{col}</th>
                  ))}
                </tr>
              </thead>
              <tbody>
                {leaves.length === 0 ? (
                  <tr><td colSpan={7} className="py-8 text-center text-[13px] text-muted-foreground">No technician leaves recorded</td></tr>
                ) : leaves.map((l, i) => {
                  const from = new Date(l.fromDate), to = new Date(l.toDate); const past = to < new Date() && !l.isCurrent
                  const d = (x: Date) => x.toLocaleDateString('en-GB', { day: '2-digit', month: 'short', year: 'numeric' })
                  return (
                    <tr key={l.leaveId} className="transition-colors duration-100 hover:bg-accent/20"
                      style={{ borderBottom: `1px solid ${isDark ? 'rgba(255,255,255,0.03)' : '#F1F5F9'}`, backgroundColor: i % 2 === 1 ? (isDark ? 'rgba(255,255,255,0.01)' : '#FAFBFD') : 'transparent', opacity: past ? 0.5 : 1 }}>
                      <td className="py-3 px-5 text-[12px] text-muted-foreground tabular-nums">{i + 1}</td>
                      <td className="py-3 px-5 text-[13px] font-medium text-foreground">{l.userName || `#${l.userId}`}</td>
                      <td className="py-3 px-5 text-[12px] tabular-nums text-foreground">{d(from)}</td>
                      <td className="py-3 px-5 text-[12px] tabular-nums text-foreground">{d(to)}</td>
                      <td className="py-3 px-5 text-[12px] text-muted-foreground max-w-[220px] truncate">{l.reason || '-'}</td>
                      <td className="py-3 px-5">{l.isCurrent ? <Badge variant="warning">On leave</Badge> : past ? <span className="text-[11px] text-muted-foreground/60">Past</span> : <Badge variant="info">Upcoming</Badge>}</td>
                      <td className="py-3 px-5">
                        <button onClick={() => setDeleteConfirm({ type: 'leave', id: l.leaveId, name: `${l.userName || 'technician'} leave` })} className="p-1.5 rounded-md hover:bg-destructive/10 text-muted-foreground hover:text-destructive transition-colors cursor-pointer"><Trash2 className="h-3.5 w-3.5" /></button>
                      </td>
                    </tr>
                  )
                })}
              </tbody>
            </table>
          </div>
        </Card>
        </div>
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
              <Button className="w-full" style={{ background: 'linear-gradient(135deg, #B8962E 0%, #D4AF5A 100%)', color: '#0C1524' }} onClick={saveWorkingHours} disabled={!canManageWorkingHours} title={canManageWorkingHours ? undefined : 'You do not have permission to change working hours'}>Save Working Hours</Button>
            </div>
          </Card>
        </div>
      )}

      {/* ──────────────── Taxonomy Tab (separate component) ──────────────── */}
      {tab === 'taxonomy' && <TaxonomyManagement onChanged={reloadData} />}

      {tab === 'businessunits' && <BusinessUnitsPage embedded />}
      </div>

      {/* ──────────────── SLA Edit/Create Modal (Cat → SubCat → Item cascade) ──────────────── */}
      <Modal
        open={slaModal.open}
        onClose={() => setSlaModal({ open: false, editing: null })}
        title={slaModal.editing ? 'Edit SLA' : 'Create SLA'}
        subtitle={slaModal.editing ? `${slaModal.editing.categoryName} / ${slaModal.editing.itemName || slaModal.editing.slaName}` : (slaStep === 1 ? 'Step 1 of 2 · Scope' : 'Step 2 of 2 · SLA & rules')}
        footer={
          slaModal.editing ? (
            <>
              <Button variant="outline" size="sm" className="mr-auto text-destructive border-destructive/30 hover:bg-destructive/10"
                onClick={() => { const ed = slaModal.editing!; setSlaModal({ open: false, editing: null }); setDeleteConfirm({ type: 'sla', id: ed.slaId, name: ed.itemName || ed.slaName || '' }) }}>
                <Trash2 className="h-3.5 w-3.5 mr-1" /> Delete
              </Button>
              <Button variant="outline" size="sm" onClick={() => setSlaModal({ open: false, editing: null })}>Cancel</Button>
              <Button size="sm" onClick={saveSla}>Save Changes</Button>
            </>
          ) : slaStep === 1 ? (
            <>
              <Button variant="outline" size="sm" onClick={() => setSlaModal({ open: false, editing: null })}>Cancel</Button>
              <Button size="sm" onClick={() => setSlaStep(2)} disabled={!slaCanLeaveScope || slaDuplicate}>Next</Button>
            </>
          ) : (
            <>
              <Button variant="outline" size="sm" onClick={() => setSlaStep(1)}>Back</Button>
              <Button size="sm" onClick={saveSla}>Create SLA</Button>
            </>
          )
        }
      >
        {!slaModal.editing && slaStep === 1 ? (
          <>
            <div>
              <Label required>Section</Label>
              <SearchableSelect
                value={slaForm.sectionCode}
                onChange={v => { setSlaForm({ ...emptySlaForm, slaName: slaForm.slaName, resolutionDays: slaForm.resolutionDays, resolutionHours: slaForm.resolutionHours, isActive: slaForm.isActive, sectionCode: v }); setModalSubCategories([]); setModalItems([]) }}
                options={slaSectionOptions}
                placeholder="Select section"
              />
            </div>
            <div>
              <Label required>Category</Label>
              <SearchableSelect
                value={slaForm.categoryId}
                disabled={!slaForm.sectionCode}
                onChange={async v => {
                  const cfg = categoryConfigs.find(c => String(c.categoryId) === v)
                  setSlaForm(p => ({ ...p, categoryId: v, subCategoryId: '', itemId: '', attachmentsRequired: cfg?.attachmentsRequired ?? false }))
                  setModalItems([])
                  await fetchModalSubCategories(v)
                }}
                options={slaCategoryOptions}
                placeholder={slaForm.sectionCode ? 'Select category' : 'Select section first'}
              />
            </div>
            <div>
              <Label required>Sub-Category</Label>
              <SearchableSelect
                value={slaForm.subCategoryId}
                disabled={!slaForm.categoryId || modalSubLoading}
                onChange={async v => { setSlaForm(p => ({ ...p, subCategoryId: v, itemId: '' })); await fetchModalItems(v) }}
                options={modalSubCategories.map(s => ({ value: s.id, label: s.name }))}
                placeholder={modalSubLoading ? 'Loading…' : (slaForm.categoryId ? 'Select sub-category' : 'Select category first')}
              />
            </div>
            <div>
              <Label required>Item</Label>
              <SearchableSelect
                value={slaForm.itemId}
                disabled={!slaForm.subCategoryId || modalItemLoading}
                onChange={v => { const itemName = modalItems.find(i => String(i.id) === v)?.name || ''; setSlaForm(p => ({ ...p, itemId: v, slaName: p.slaName || itemName })) }}
                options={modalItems.map(i => ({ value: i.id, label: i.name }))}
                placeholder={modalItemLoading ? 'Loading…' : (slaForm.subCategoryId ? 'Select item' : 'Select sub-category first')}
              />
            </div>
            {slaDuplicate && (
              <div className="rounded-lg border px-3 py-2 text-[12px]" style={{ borderColor: '#FCA5A5', background: isDark ? 'rgba(239,68,68,0.1)' : '#FEF2F2', color: isDark ? '#FCA5A5' : '#B91C1C' }}>
                An SLA already exists for this item. Edit the existing one instead of creating a duplicate.
              </div>
            )}
          </>
        ) : (
          <>
            <div className="rounded-lg border px-3 py-2 text-[12px] text-muted-foreground" style={{ background: isDark ? 'rgba(255,255,255,0.02)' : '#F8FAFC', borderColor: isDark ? 'rgba(255,255,255,0.08)' : '#E2E8F0' }}>
              <span className="text-[10px] uppercase tracking-wider text-muted-foreground/60 mr-2">Scope</span>{slaDetailScope}
            </div>
            <div>
              <Label required>SLA Name</Label>
              <Input value={slaForm.slaName} onChange={e => setSlaForm(p => ({ ...p, slaName: e.target.value }))} placeholder="e.g. PO Based - 3 days" />
            </div>
            <div>
              <Label required>Resolution (business days)</Label>
              <Input type="number" min={0} value={slaForm.resolutionDays} onChange={e => setSlaForm(p => ({ ...p, resolutionDays: Number(e.target.value), resolutionHours: 0 }))} />
              <p className="text-[10px] text-muted-foreground mt-1">Counted in working days (working hours, weekends and holidays excluded). Applies to this item across all business units.</p>
            </div>
            <div className="flex items-center justify-between rounded-lg border p-3" style={{ background: isDark ? 'rgba(255,255,255,0.02)' : '#fff', borderColor: isDark ? 'rgba(255,255,255,0.08)' : '#E2E8F0' }}>
              <div><p className="text-[12px] font-medium text-foreground">Attachments mandatory</p><p className="text-[10px] text-muted-foreground">Require a file when raising tickets in this category</p></div>
              <button onClick={() => setSlaForm(p => ({ ...p, attachmentsRequired: !p.attachmentsRequired }))} className={cn('w-9 h-5 rounded-full relative cursor-pointer transition-colors shrink-0', slaForm.attachmentsRequired ? 'bg-success' : 'bg-muted-foreground/30')}>
                <div className={cn('absolute top-0.5 w-4 h-4 rounded-full bg-white shadow transition-transform', slaForm.attachmentsRequired ? 'translate-x-4' : 'translate-x-0.5')} />
              </button>
            </div>
            <div className="flex items-center justify-between rounded-lg border p-3" style={{ background: isDark ? 'rgba(255,255,255,0.02)' : '#fff', borderColor: isDark ? 'rgba(255,255,255,0.08)' : '#E2E8F0' }}>
              <div><p className="text-[12px] font-medium text-foreground">Active</p><p className="text-[10px] text-muted-foreground">Enable this SLA rule</p></div>
              <button onClick={() => setSlaForm(p => ({ ...p, isActive: !p.isActive }))} className={cn('w-9 h-5 rounded-full relative cursor-pointer transition-colors shrink-0', slaForm.isActive ? 'bg-success' : 'bg-muted-foreground/30')}>
                <div className={cn('absolute top-0.5 w-4 h-4 rounded-full bg-white shadow transition-transform', slaForm.isActive ? 'translate-x-4' : 'translate-x-0.5')} />
              </button>
            </div>
          </>
        )}
      </Modal>

      {/* Holiday Create Modal */}
      <Modal open={holidayModal} onClose={() => setHolidayModal(false)} title="Add Holiday" subtitle="Add a new public holiday"
        footer={<><Button variant="outline" size="sm" onClick={() => setHolidayModal(false)}>Cancel</Button><Button size="sm" onClick={saveHoliday} disabled={!holidayForm.holidayDate}>Add Holiday</Button></>}
      >
        <div><Label required>Date</Label><Input type="date" value={holidayForm.holidayDate} onChange={e => setHolidayForm(p => ({ ...p, holidayDate: e.target.value }))} /></div>
        <div><Label>Description</Label><Input value={holidayForm.description} onChange={e => setHolidayForm(p => ({ ...p, description: e.target.value }))} placeholder="e.g. Eid Al Fitr" /></div>
      </Modal>

      {/* Add Technician Leave */}
      <Modal open={leaveModal} onClose={() => setLeaveModal(false)} title="Add Technician Leave" subtitle="Mark a technician on leave for a date range"
        footer={<><Button variant="outline" size="sm" onClick={() => setLeaveModal(false)}>Cancel</Button><Button size="sm" onClick={saveLeave} disabled={!leaveForm.userId || !leaveForm.fromDate}>Add Leave</Button></>}
      >
        <div>
          <Label required>Technician</Label>
          <SearchableSelect
            value={leaveForm.userId}
            onChange={v => setLeaveForm(p => ({ ...p, userId: v }))}
            options={assignableUsers.map(u => ({ value: u.userId, label: u.fullName, keywords: u.fullName }))}
            placeholder="Search technician..."
          />
        </div>
        <div className="grid grid-cols-2 gap-3">
          <div><Label required>From</Label><Input type="date" value={leaveForm.fromDate} onChange={e => setLeaveForm(p => ({ ...p, fromDate: e.target.value }))} /></div>
          <div><Label>To</Label><Input type="date" value={leaveForm.toDate} min={leaveForm.fromDate || undefined} onChange={e => setLeaveForm(p => ({ ...p, toDate: e.target.value }))} /></div>
        </div>
        <div><Label>Reason</Label><Input value={leaveForm.reason} onChange={e => setLeaveForm(p => ({ ...p, reason: e.target.value }))} placeholder="e.g. Annual leave" /></div>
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
