import { useDarkMode } from '@/hooks/useDarkMode'
import { useState, useEffect, useMemo } from 'react'
import { useNavigate } from 'react-router'
import { Upload, Loader2, AlertCircle, Clock, X, FileText } from 'lucide-react'
import { Button } from '@/components/ui/button'
import { Input } from '@/components/ui/input'
import { Textarea } from '@/components/ui/textarea'
import { SearchableSelect } from '@/components/ui/searchable-select'
import { useToast } from '@/components/ui/toast'
import { Label } from '@/components/ui/label'
import { Card } from '@/components/ui/card'
import { useAuth } from '@/context/AuthContext'
import { api } from '@/services/api'
import { lookupService } from '@/services/lookupService'
import type { ItemSlaInfo, LookupItem } from '@/types'

// Item carries SLA fields denormalised onto the lookup so the cascading
// dropdown can show the SLA hint immediately after selection — see
// ItemLookupItem on the backend.
interface ItemLookupOption extends LookupItem {
  subCategoryId: number
  slaText?: string
  resolutionDays?: number
  resolutionHours?: number
}

// Formats a SLA into a single short string used in the inline pill. Prefers
// Finance's raw text ("After Period Close"); falls back to days/hours where
// the text wasn't parseable.
function formatSla(sla: ItemSlaInfo | { slaText?: string; resolutionDays?: number; resolutionHours?: number }): string {
  if (sla.slaText) return sla.slaText
  const parts: string[] = []
  if (sla.resolutionDays) parts.push(`${sla.resolutionDays}d`)
  if (sla.resolutionHours) parts.push(`${sla.resolutionHours}h`)
  return parts.join(' ') || 'No SLA set'
}

export function TicketCreatePage() {
  const navigate = useNavigate()
  const toast = useToast()
  const { user } = useAuth()
  const isDark = useDarkMode()

  // ── Lookups ────────────────────────────────────────────────────────────────
  const [businessUnits, setBusinessUnits] = useState<LookupItem[]>([])
  const [categories, setCategories] = useState<LookupItem[]>([])
  const [subCategories, setSubCategories] = useState<LookupItem[]>([])
  const [items, setItems] = useState<ItemLookupOption[]>([])

  // ── Form state ─────────────────────────────────────────────────────────────
  const [businessUnitId, setBusinessUnitId] = useState('')
  const [categoryId, setCategoryId] = useState('')
  const [subCategoryId, setSubCategoryId] = useState('')
  const [itemId, setItemId] = useState('')
  const [title, setTitle] = useState('')
  const [description, setDescription] = useState('')
  const [attachments, setAttachments] = useState<File[]>([])

  // ── UI state ──────────────────────────────────────────────────────────────
  const [loading, setLoading] = useState(false)
  const [subCatLoading, setSubCatLoading] = useState(false)
  const [itemsLoading, setItemsLoading] = useState(false)
  const [isAuthorized, setIsAuthorized] = useState<boolean | null>(null)
  const [errors, setErrors] = useState<Record<string, string>>({})

  // Derived: selected category + selected item, used for attachment-required
  // logic and SLA preview. Memoised so the JSX stays clean.
  const selectedCategory = useMemo(
    () => categories.find(c => String(c.id) === categoryId),
    [categories, categoryId]
  )
  const attachmentsRequired = selectedCategory?.attachmentsRequired === true

  const selectedItem = useMemo(
    () => items.find(i => String(i.id) === itemId),
    [items, itemId]
  )

  // Form-level validity. Mirrors validate() but as a live boolean so the
  // Create button stays disabled until every required field is filled and
  // (if applicable) at least one attachment is provided.
  const formValid = useMemo(() => {
    if (!title.trim())        return false
    if (!description.trim())  return false
    if (!businessUnitId)      return false
    if (!categoryId)          return false
    if (!subCategoryId)       return false
    if (!itemId)              return false
    if (attachmentsRequired && attachments.length === 0) return false
    return true
  }, [title, description, businessUnitId, categoryId, subCategoryId, itemId, attachmentsRequired, attachments.length])

  // ── Bootstrap ─────────────────────────────────────────────────────────────
  useEffect(() => {
    loadBootstrapLookups()
    checkAuth()
    consumeChatHubPrefill()
    // Intentional: bootstrap once on mount.
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [])

  const loadBootstrapLookups = async () => {
    // Run in parallel; tolerate either failing independently so partial backend
    // availability doesn't blank the form.
    const [buRes, catRes] = await Promise.allSettled([
      lookupService.getBusinessUnits(),
      lookupService.getCategories(),
    ])
    if (buRes.status === 'fulfilled' && buRes.value.data) setBusinessUnits(buRes.value.data)
    if (catRes.status === 'fulfilled' && catRes.value.data) setCategories(catRes.value.data)
  }

  const checkAuth = async () => {
    try {
      const res = await api.get<{ data: boolean }>('/workorders/check-authorization')
      setIsAuthorized(res.data ?? true)
    } catch {
      setIsAuthorized(true) // Default-allow in dev when endpoint is missing.
    }
  }

  // ChatHub prefill: hydrate from localStorage if a draft was handed off from
  // the chat widget. Keys preserved verbatim from the template — only the
  // category-name → category-id resolution is deferred until categories load.
  const consumeChatHubPrefill = () => {
    try {
      const raw = localStorage.getItem('chathub:prefill')
      if (!raw) return
      const p = JSON.parse(raw) as { title?: string; description?: string; category?: string }
      if (p.title) setTitle(p.title)
      if (p.description) setDescription(p.description)
      if (p.category) pendingCategoryRef.current = p.category
      localStorage.removeItem('chathub:prefill')
    } catch { /* noop */ }
  }
  const pendingCategoryRef = (window as unknown as { __chathubCatRef?: { current: string } }).__chathubCatRef
    || ((window as unknown as { __chathubCatRef: { current: string } }).__chathubCatRef = { current: '' })

  useEffect(() => {
    const wanted = pendingCategoryRef.current
    if (!wanted || categories.length === 0) return
    const match = categories.find(c => c.name.toLowerCase() === wanted.toLowerCase())
    if (match) handleCategoryChange(String(match.id))
    pendingCategoryRef.current = ''
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [categories])

  // ── Cascading handlers ────────────────────────────────────────────────────
  // Each level resets all deeper levels and refetches the next level's options.
  // This keeps the form's state consistent without leaving stale child IDs.
  const handleBusinessUnitChange = (value: string) => {
    setBusinessUnitId(value)
    resetFrom('category')
  }

  const handleCategoryChange = async (value: string) => {
    setCategoryId(value)
    resetFrom('subCategory')
    if (!value) return
    setSubCatLoading(true)
    try {
      const res = await lookupService.getSubCategories(Number(value))
      if (res.data) setSubCategories(res.data)
    } catch {
      setSubCategories([])
    } finally {
      setSubCatLoading(false)
    }
  }

  const handleSubCategoryChange = async (value: string) => {
    setSubCategoryId(value)
    resetFrom('item')
    if (!value) return
    setItemsLoading(true)
    try {
      const res = await lookupService.getItems(Number(value))
      if (res.data) setItems(res.data as ItemLookupOption[])
    } catch {
      setItems([])
    } finally {
      setItemsLoading(false)
    }
  }

  const handleItemChange = (value: string) => {
    setItemId(value)
  }

  // Reset state at and below the given level so cascading deletes stay consistent.
  const resetFrom = (level: 'category' | 'subCategory' | 'item') => {
    if (level === 'category') {
      setCategoryId(''); setSubCategoryId(''); setItemId('')
      setSubCategories([]); setItems([])
    } else if (level === 'subCategory') {
      setSubCategoryId(''); setItemId('')
      setItems([])
    } else if (level === 'item') {
      setItemId('')
    }
  }

  // ── Validation + Submit ───────────────────────────────────────────────────
  const validate = (): boolean => {
    const e: Record<string, string> = {}
    if (!businessUnitId)           e.businessUnitId = 'Business Unit is required'
    if (!categoryId)               e.categoryId     = 'Category is required'
    if (!subCategoryId)            e.subCategoryId  = 'Sub-Category is required'
    if (!itemId)                   e.itemId         = 'Item is required'
    if (!title.trim())             e.title          = 'Title is required'
    if (!description.trim())       e.description    = 'Description is required'
    if (attachmentsRequired && attachments.length === 0) {
      e.attachments = 'At least one attachment is required for this category'
    }
    setErrors(e)
    return Object.keys(e).length === 0
  }

  const handleSubmit = async () => {
    if (!validate()) return
    setLoading(true)
    try {
      // Resolve requester from current user's email; fall back to userId if the
      // requester lookup is unavailable so dev environments without a populated
      // Requester table still create tickets.
      let requesterId = user?.userId || 0
      if (user?.email) {
        try {
          const reqRes = await api.get<{ data: { requesterId: number } }>(
            `/lookup/requesters/by-email?email=${encodeURIComponent(user.email)}`
          )
          if (reqRes.data?.requesterId) requesterId = reqRes.data.requesterId
        } catch { /* use userId fallback */ }
      }

      const res = await api.post<{ data: number }>('/workorders', {
        title,
        description,
        requesterId,
        businessUnitId: Number(businessUnitId),
        categoryId:     Number(categoryId),
        subCategoryId:  Number(subCategoryId),
        itemId:         Number(itemId),
      })
      if (res.data) {
        const newId = res.data
        if (attachments.length > 0) {
          const fd = new FormData()
          attachments.forEach(f => fd.append('files', f))
          await api.post(`/workorders/${newId}/attachments`, fd)
        }
        toast.success(`Ticket #${newId} created successfully`)
        navigate(`/tickets/${newId}`)
      }
    } catch (err) {
      setErrors({ submit: err instanceof Error ? err.message : 'Failed to create ticket' })
    } finally {
      setLoading(false)
    }
  }

  // ── Render ────────────────────────────────────────────────────────────────
  if (isAuthorized === false) {
    return (
      <div className="text-center py-24">
        <h2 className="text-lg font-semibold text-foreground">You don't have access to create tickets</h2>
        <p className="text-sm text-muted-foreground mt-1">
          Contact your administrator to get authorized.{' '}
          <a className="text-info cursor-pointer" onClick={() => navigate('/tickets')}>View existing tickets</a>
        </p>
      </div>
    )
  }

  return (
    <div className="w-full">
      <div className="mb-6">
        <h1 className="text-[20px] font-semibold text-foreground tracking-tight">New Ticket</h1>
        <p className="text-[12px] text-muted-foreground">Submit a new finance ticket</p>
      </div>

      {errors.submit && (
        <div className="flex items-center gap-2 rounded-lg bg-destructive/5 border border-destructive/10 px-4 py-3 mb-5 text-sm text-destructive">
          <AlertCircle className="h-4 w-4 shrink-0" /> {errors.submit}
        </div>
      )}

      <div className="grid grid-cols-1 lg:grid-cols-3 gap-5">
        {/* Main form */}
        <div className="lg:col-span-2 space-y-5">
          <Card className="p-5">
            <h3 className="text-[14px] font-semibold text-foreground mb-4">Ticket Information</h3>
            <div className="space-y-4">

              {/* Title */}
              <div>
                <Label required>Title / Subject</Label>
                <Input
                  value={title}
                  onChange={e => setTitle(e.target.value)}
                  placeholder="Brief summary of the request"
                  maxLength={500}
                />
                {errors.title && <p className="text-[11px] text-destructive mt-1">{errors.title}</p>}
              </div>

              {/* Description */}
              <div>
                <Label required>Description</Label>
                <Textarea
                  value={description}
                  onChange={e => setDescription(e.target.value)}
                  placeholder="Describe the request in detail..."
                  rows={5}
                />
                {errors.description && <p className="text-[11px] text-destructive mt-1">{errors.description}</p>}
              </div>

              {/* Cascading taxonomy laid out as 2x2 on tablet+ so the form
                  doesn't run too long. Attachment banner + SLA pill still
                  render inline under their respective dropdowns. */}
              <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
                {/* Business Unit */}
                <div>
                  <Label required>Business Unit</Label>
                  <SearchableSelect
                    value={businessUnitId}
                    onChange={handleBusinessUnitChange}
                    placeholder="Select business unit"
                    options={businessUnits.map(b => ({ value: b.id, label: b.name }))}
                  />
                  {errors.businessUnitId && <p className="text-[11px] text-destructive mt-1">{errors.businessUnitId}</p>}
                </div>

                {/* Category */}
                <div>
                  <Label required>Category</Label>
                  <SearchableSelect
                    value={categoryId}
                    onChange={handleCategoryChange}
                    placeholder={businessUnitId ? 'Select category' : 'Select business unit first'}
                    options={categories.map(c => ({ value: c.id, label: c.name }))}
                    disabled={!businessUnitId}
                  />
                  {errors.categoryId && <p className="text-[11px] text-destructive mt-1">{errors.categoryId}</p>}
                  {selectedCategory && (
                    <div
                      className="flex items-start gap-2 mt-2 px-3 py-2 rounded-lg text-[12px]"
                      style={{
                        background: attachmentsRequired
                          ? (isDark ? 'rgba(239,68,68,0.10)' : '#FEF2F2')
                          : (isDark ? 'rgba(34,197,94,0.08)' : '#F0FDF4'),
                        border: `1px solid ${attachmentsRequired
                          ? (isDark ? 'rgba(239,68,68,0.25)' : '#FECACA')
                          : (isDark ? 'rgba(34,197,94,0.20)' : '#BBF7D0')}`,
                      }}
                    >
                      <AlertCircle className={`h-3.5 w-3.5 shrink-0 mt-0.5 ${attachmentsRequired ? 'text-destructive' : 'text-success'}`} />
                      <div className="leading-snug">
                        <p className={`font-semibold ${attachmentsRequired ? 'text-destructive' : 'text-success'}`}>
                          Attachments are {attachmentsRequired ? 'mandatory' : 'optional'} for this category
                        </p>
                        <p className="text-muted-foreground text-[11px]">
                          {attachmentsRequired
                            ? 'You must attach at least one supporting document before submitting.'
                            : 'You may attach files if helpful, but they are not required.'}
                        </p>
                      </div>
                    </div>
                  )}
                </div>

                {/* Sub-Category */}
                <div>
                  <Label required>Sub-Category</Label>
                  <SearchableSelect
                    value={subCategoryId}
                    onChange={handleSubCategoryChange}
                    placeholder={categoryId ? 'Select sub-category' : 'Select category first'}
                    options={subCategories.map(s => ({ value: s.id, label: s.name }))}
                    disabled={!categoryId || subCatLoading}
                  />
                  {errors.subCategoryId && <p className="text-[11px] text-destructive mt-1">{errors.subCategoryId}</p>}
                  {subCatLoading && (
                    <p className="text-[11px] text-muted-foreground mt-1 flex items-center gap-1">
                      <Loader2 className="h-3 w-3 animate-spin" /> Loading sub-categories...
                    </p>
                  )}
                </div>

                {/* Item */}
                <div>
                  <Label required>Item</Label>
                  <SearchableSelect
                    value={itemId}
                    onChange={handleItemChange}
                    placeholder={subCategoryId ? 'Select item' : 'Select sub-category first'}
                    options={items.map(i => ({ value: i.id, label: i.name }))}
                    disabled={!subCategoryId || itemsLoading}
                  />
                  {errors.itemId && <p className="text-[11px] text-destructive mt-1">{errors.itemId}</p>}
                  {itemsLoading && (
                    <p className="text-[11px] text-muted-foreground mt-1 flex items-center gap-1">
                      <Loader2 className="h-3 w-3 animate-spin" /> Loading items...
                    </p>
                  )}
                  {selectedItem && !itemsLoading && (
                    <div
                      className="flex items-center gap-2 mt-2 px-3 py-2 rounded-lg text-[12px]"
                      style={{
                        background: isDark ? 'rgba(59,130,246,0.08)' : '#EFF6FF',
                        border: `1px solid ${isDark ? 'rgba(59,130,246,0.15)' : '#BFDBFE'}`,
                      }}
                    >
                      <Clock className="h-3.5 w-3.5 text-info" />
                      <span><strong>SLA:</strong> {formatSla(selectedItem)}</span>
                    </div>
                  )}
                </div>
              </div>
            </div>
          </Card>

          {/* Attachments */}
          <Card className="p-5">
            <div className="flex items-center justify-between mb-3">
              <h3 className="text-[14px] font-semibold text-foreground">
                Attachments {attachmentsRequired && <span className="text-destructive">*</span>}
              </h3>
              {!attachmentsRequired && (
                <span className="text-[11px] text-muted-foreground">Optional</span>
              )}
            </div>
            <label className="flex flex-col items-center gap-2 rounded-lg border border-dashed py-6 cursor-pointer hover:border-gold/40 hover:bg-gold/5 transition-colors">
              <Upload className="h-5 w-5 text-muted-foreground/40" />
              <span className="text-[12px] text-muted-foreground">Click to upload files</span>
              <input
                type="file"
                multiple
                className="hidden"
                onChange={e => {
                  if (e.target.files) setAttachments(prev => [...prev, ...Array.from(e.target.files!)])
                }}
              />
            </label>
            {errors.attachments && <p className="text-[11px] text-destructive mt-2">{errors.attachments}</p>}
            {attachments.length > 0 && (
              <div className="mt-3 space-y-1.5">
                {attachments.map((f, i) => (
                  <div key={i} className="flex items-center gap-2 rounded-lg border px-3 py-1.5">
                    <FileText className="h-3.5 w-3.5 text-muted-foreground" />
                    <span className="text-[12px] text-foreground flex-1 truncate">{f.name}</span>
                    <button
                      onClick={() => setAttachments(p => p.filter((_, j) => j !== i))}
                      className="text-muted-foreground hover:text-foreground cursor-pointer"
                    >
                      <X className="h-3 w-3" />
                    </button>
                  </div>
                ))}
              </div>
            )}
          </Card>
        </div>

        {/* Sidebar */}
        <div className="space-y-5">
          <Card className="p-5">
            <h3 className="text-[14px] font-semibold text-foreground mb-3">Requester</h3>
            <div className="space-y-2.5">
              {[
                { label: 'Name',  value: user?.fullName },
                { label: 'Email', value: user?.email },
                { label: 'Role',  value: user?.role },
              ].map(f => (
                <div key={f.label} className="flex justify-between text-[12px]">
                  <span className="text-muted-foreground">{f.label}</span>
                  <span className="text-foreground font-medium">{f.value || '-'}</span>
                </div>
              ))}
            </div>
          </Card>

          <Card className="p-5">
            <p className="text-[12px] text-muted-foreground mb-4">
              Ticket will be auto-assigned based on Business Unit + Item once Finance's assignment matrix is loaded.
              Until then it lands unassigned for a finance lead to triage. Due date is computed from the item's SLA.
            </p>
            <Button
              onClick={handleSubmit}
              disabled={loading || !formValid}
              className="w-full gap-2"
              style={{ background: 'linear-gradient(135deg, #B8962E 0%, #D4AF5A 100%)', color: '#0C1524' }}
            >
              {loading && <Loader2 className="h-4 w-4 animate-spin" />}
              {loading ? 'Creating...' : 'Create Ticket'}
            </Button>
            {!formValid && !loading && (
              <p className="text-[11px] text-muted-foreground mt-2 text-center">
                Fill all required fields{attachmentsRequired ? ' and attach a file' : ''} to enable submit.
              </p>
            )}
          </Card>
        </div>
      </div>
    </div>
  )
}
