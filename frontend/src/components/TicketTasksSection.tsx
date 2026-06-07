import { useEffect, useState } from 'react'
import {
  ListChecks, Plus, CheckCircle2, Circle, Clock, AlertTriangle, X,
  Loader2, Calendar,
} from 'lucide-react'
import { Card } from '@/components/ui/card'
import { Button } from '@/components/ui/button'
import { Input } from '@/components/ui/input'
import { Textarea } from '@/components/ui/textarea'
import { Label } from '@/components/ui/label'
import { Badge } from '@/components/ui/badge'
import { SearchableSelect } from '@/components/ui/searchable-select'
import { cn } from '@/lib/utils'
import { useDarkMode } from '@/hooks/useDarkMode'
import { useBodyScrollLock } from '@/hooks/useBodyScrollLock'
import { useToast } from '@/components/ui/toast'
import { taskService } from '@/services/taskService'
import type { FinanceTask } from '@/services/taskService'
import { api } from '@/services/api'

interface Props {
  ticketId: number
  defaultCategoryId?: number
  defaultSubCategoryId?: number
  defaultItemId?: number
}

interface SimpleLookup { id: number; name: string }
interface UserOption { userId: number; fullName: string; email: string; role: string }

// Tasks section embedded inside the ticket detail page. Lets the working
// assignee spin off sub-actions and delegate them to other users. The
// "Add Task" modal mirrors the New Ticket form on a smaller scale (Cat +
// SubCat + Item + Title + Description + Assignee + Due Date + Attachments)
// with the taxonomy defaulting to the parent ticket's values.
export function TicketTasksSection({ ticketId, defaultCategoryId, defaultSubCategoryId, defaultItemId }: Props) {
  const isDark = useDarkMode()
  const toast = useToast()

  const [tasks, setTasks] = useState<FinanceTask[]>([])
  const [loading, setLoading] = useState(false)
  const [modalOpen, setModalOpen] = useState(false)

  // Modal lookups
  const [categories, setCategories]       = useState<SimpleLookup[]>([])
  const [subCategories, setSubCategories] = useState<SimpleLookup[]>([])
  const [items, setItems]                 = useState<{ id: number; name: string; slaText?: string }[]>([])
  const [users, setUsers]                 = useState<UserOption[]>([])

  // Modal form state
  const [form, setForm] = useState({
    title: '', description: '',
    categoryId: defaultCategoryId ? String(defaultCategoryId) : '',
    subCategoryId: defaultSubCategoryId ? String(defaultSubCategoryId) : '',
    itemId: defaultItemId ? String(defaultItemId) : '',
    assignedToUserId: '',
    dueDate: '',
  })
  const [files, setFiles] = useState<File[]>([])
  const [submitting, setSubmitting] = useState(false)
  const [autoSla, setAutoSla] = useState<string | null>(null)

  const reload = async () => {
    setLoading(true)
    try {
      const res = await taskService.listByTicket(ticketId)
      if (res.data) setTasks(res.data)
    } catch { /* silent */ }
    finally { setLoading(false) }
  }

  useEffect(() => { reload() /* eslint-disable-next-line react-hooks/exhaustive-deps */ }, [ticketId])

  // Lazy-load lookups when modal opens.
  useEffect(() => {
    if (!modalOpen) return
    api.get<{ data: SimpleLookup[] }>('/lookup/categories').then(r => setCategories(r.data || [])).catch(() => {})
    api.get<{ data: UserOption[] }>('/users?pageSize=100').then(r => {
      const list = (r as any)?.data?.items || []
      setUsers(list.filter((u: any) =>
        u.isActive && (u.role === 'Assignee' || u.role === 'Manager' || u.role === 'Admin')
      ))
    }).catch(() => {})
    if (form.categoryId) loadSubCategories(form.categoryId)
    if (form.subCategoryId) loadItems(form.subCategoryId)
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [modalOpen])

  const loadSubCategories = async (catId: string) => {
    try {
      const res = await api.get<{ data: SimpleLookup[] }>(`/lookup/subcategories/${catId}`)
      setSubCategories(res.data || [])
    } catch { setSubCategories([]) }
  }
  const loadItems = async (subCatId: string) => {
    try {
      const res = await api.get<{ data: { id: number; name: string; slaText?: string }[] }>(`/lookup/items/${subCatId}`)
      setItems(res.data || [])
    } catch { setItems([]) }
  }

  // When Item changes, pull the SLA-based due date suggestion so the user
  // sees what the system would default to (they can still override).
  useEffect(() => {
    if (!form.itemId) { setAutoSla(null); return }
    api.get<{ data: { slaText?: string } }>(`/lookup/items/${form.itemId}/sla`)
      .then(r => setAutoSla(r.data?.slaText || null))
      .catch(() => setAutoSla(null))
  }, [form.itemId])

  const openModal = () => {
    setForm({
      title: '', description: '',
      categoryId: defaultCategoryId ? String(defaultCategoryId) : '',
      subCategoryId: defaultSubCategoryId ? String(defaultSubCategoryId) : '',
      itemId: defaultItemId ? String(defaultItemId) : '',
      assignedToUserId: '',
      dueDate: '',
    })
    setFiles([])
    setModalOpen(true)
  }

  const formValid = form.title.trim() && form.assignedToUserId && form.itemId

  const submit = async () => {
    if (!formValid) return
    setSubmitting(true)
    try {
      const res = await taskService.create({
        parentWorkOrderId: ticketId,
        title: form.title.trim(),
        description: form.description.trim() || undefined,
        categoryId: form.categoryId ? Number(form.categoryId) : undefined,
        subCategoryId: form.subCategoryId ? Number(form.subCategoryId) : undefined,
        itemId: form.itemId ? Number(form.itemId) : undefined,
        assignedToUserId: Number(form.assignedToUserId),
        dueDate: form.dueDate || undefined,
      })
      if (res.data && files.length > 0) {
        await taskService.uploadAttachments(res.data, files)
      }
      toast.success('Task created')
      setModalOpen(false)
      reload()
    } catch (e) {
      toast.error(e instanceof Error ? e.message : 'Failed to create task')
    } finally { setSubmitting(false) }
  }

  const updateStatus = async (taskId: number, status: string) => {
    try {
      await taskService.updateStatus(taskId, status)
      toast.success(`Task marked ${status}`)
      reload()
    } catch (e) { toast.error(e instanceof Error ? e.message : 'Failed to update task') }
  }

  const openCount = tasks.filter(t => t.status === 'Pending' || t.status === 'In Progress').length

  return (
    <Card>
      <div className="px-5 py-3 border-b border-border bg-muted/30 rounded-t-xl flex items-center justify-between">
        <div className="flex items-center gap-2">
          <ListChecks className="h-4 w-4 text-info" />
          <h3 className="text-[14px] font-semibold text-foreground">Tasks</h3>
          {tasks.length > 0 && <Badge variant={openCount > 0 ? 'warning' : 'success'}>{tasks.length} total · {openCount} open</Badge>}
        </div>
        <Button size="sm" onClick={openModal} className="gap-1.5 h-8 text-[12px]" style={{ background: 'linear-gradient(135deg, #B8962E 0%, #D4AF5A 100%)', color: '#0C1524' }}>
          <Plus className="h-3.5 w-3.5" /> Add Task
        </Button>
      </div>

      {loading ? (
        <div className="p-6 text-center text-[12px] text-muted-foreground">
          <Loader2 className="h-4 w-4 animate-spin mx-auto" />
        </div>
      ) : tasks.length === 0 ? (
        <div className="p-6 text-center text-[13px] text-muted-foreground">
          No tasks yet. Click Add Task to delegate part of this ticket.
        </div>
      ) : (
        <div className="divide-y" style={{ borderColor: isDark ? 'rgba(255,255,255,0.05)' : '#F1F5F9' }}>
          {tasks.map(t => (
            <div key={t.taskId} className="p-4 flex items-start gap-3 hover:bg-accent/10 transition-colors">
              <div className="mt-0.5">
                {t.status === 'Completed' ? <CheckCircle2 className="h-4 w-4 text-success" /> : <Circle className="h-4 w-4 text-muted-foreground" />}
              </div>
              <div className="flex-1 min-w-0">
                <div className="flex items-center gap-2 flex-wrap">
                  <p className="text-[13px] font-medium text-foreground">{t.title}</p>
                  <Badge variant={t.status === 'Completed' ? 'success' : t.status === 'In Progress' ? 'info' : t.status === 'Cancelled' ? 'muted' : 'warning'}>{t.status}</Badge>
                  {t.isOverdue && <span className="text-[11px] text-destructive flex items-center gap-0.5"><AlertTriangle className="h-3 w-3" /> Overdue</span>}
                </div>
                {t.description && <p className="text-[12px] text-muted-foreground mt-0.5 line-clamp-2">{t.description}</p>}
                <div className="flex items-center gap-3 mt-1.5 text-[11px] text-muted-foreground">
                  <span>Assigned to <strong className="text-foreground">{t.assignedToName}</strong></span>
                  <span>·</span>
                  <span>By {t.createdByName}</span>
                  {t.dueDate && (
                    <>
                      <span>·</span>
                      <span className={cn('flex items-center gap-1', t.isOverdue && 'text-destructive font-medium')}>
                        <Clock className="h-3 w-3" /> Due {new Date(t.dueDate).toLocaleDateString('en-GB', { day: '2-digit', month: 'short' })}
                        {t.slaText && ` (${t.slaText})`}
                      </span>
                    </>
                  )}
                </div>
              </div>
              {t.status !== 'Completed' && t.status !== 'Cancelled' && (
                <div className="flex items-center gap-1.5 shrink-0">
                  {t.status === 'Pending' && (
                    <Button size="sm" variant="outline" onClick={() => updateStatus(t.taskId, 'In Progress')} className="h-7 text-[11px] px-2">Start</Button>
                  )}
                  <Button size="sm" onClick={() => updateStatus(t.taskId, 'Completed')} className="h-7 text-[11px] px-2" style={{ background: 'var(--color-success, #16A34A)', color: 'white' }}>Done</Button>
                </div>
              )}
            </div>
          ))}
        </div>
      )}

      {/* Add Task Modal */}
      {modalOpen && <AddTaskModal
        isDark={isDark}
        onClose={() => setModalOpen(false)}
        onSubmit={submit}
        submitting={submitting}
        formValid={!!formValid}
        form={form} setForm={setForm}
        categories={categories} subCategories={subCategories} items={items}
        users={users}
        files={files} setFiles={setFiles}
        autoSla={autoSla}
        loadSubCategories={loadSubCategories}
        loadItems={loadItems}
      />}
    </Card>
  )
}

function AddTaskModal({
  isDark, onClose, onSubmit, submitting, formValid,
  form, setForm, categories, subCategories, items, users, files, setFiles,
  autoSla, loadSubCategories, loadItems,
}: {
  isDark: boolean
  onClose: () => void
  onSubmit: () => void
  submitting: boolean
  formValid: boolean
  form: { title: string; description: string; categoryId: string; subCategoryId: string; itemId: string; assignedToUserId: string; dueDate: string }
  setForm: (updater: (p: typeof form) => typeof form) => void
  categories: SimpleLookup[]
  subCategories: SimpleLookup[]
  items: { id: number; name: string }[]
  users: UserOption[]
  files: File[]
  setFiles: (updater: (p: File[]) => File[]) => void
  autoSla: string | null
  loadSubCategories: (id: string) => void
  loadItems: (id: string) => void
}) {
  useBodyScrollLock(true)
  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center" style={{ background: 'rgba(0,0,0,0.5)' }} onClick={onClose}>
      <div className="bg-card rounded-xl w-full max-w-[640px] overflow-hidden shadow-2xl" onClick={e => e.stopPropagation()}>
        <div className="flex items-center justify-between px-5 py-3.5" style={{ background: '#0F2B5B' }}>
          <div>
            <p className="text-[15px] font-semibold text-white">Add Task</p>
            <p className="text-[11px] text-white/50">Delegate a sub-action to another user</p>
          </div>
          <button onClick={onClose} className="rounded-md p-1.5 text-white/60 hover:text-white hover:bg-white/10 transition-colors cursor-pointer">
            <X className="h-4 w-4" />
          </button>
        </div>
        <div className="p-5 space-y-4" style={{ background: isDark ? 'var(--color-card)' : '#FAFBFC', maxHeight: '70vh', overflowY: 'auto' }}>
          <div>
            <Label required>Title</Label>
            <Input value={form.title} onChange={e => setForm(p => ({ ...p, title: e.target.value }))} placeholder="What needs to be done" maxLength={500} />
          </div>
          <div>
            <Label>Description</Label>
            <Textarea value={form.description} onChange={e => setForm(p => ({ ...p, description: e.target.value }))} placeholder="Optional details..." rows={3} />
          </div>

          <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
            <div>
              <Label required>Category</Label>
              <SearchableSelect
                value={form.categoryId}
                onChange={v => { setForm(p => ({ ...p, categoryId: v, subCategoryId: '', itemId: '' })); loadSubCategories(v) }}
                placeholder="Select category"
                options={categories.map(c => ({ value: c.id, label: c.name }))}
              />
            </div>
            <div>
              <Label required>Sub-Category</Label>
              <SearchableSelect
                value={form.subCategoryId}
                onChange={v => { setForm(p => ({ ...p, subCategoryId: v, itemId: '' })); loadItems(v) }}
                placeholder={form.categoryId ? 'Select sub-category' : 'Select category first'}
                options={subCategories.map(s => ({ value: s.id, label: s.name }))}
                disabled={!form.categoryId}
              />
            </div>
            <div>
              <Label required>Item</Label>
              <SearchableSelect
                value={form.itemId}
                onChange={v => setForm(p => ({ ...p, itemId: v }))}
                placeholder={form.subCategoryId ? 'Select item' : 'Select sub-category first'}
                options={items.map(i => ({ value: i.id, label: i.name }))}
                disabled={!form.subCategoryId}
              />
              {autoSla && <p className="text-[11px] text-info mt-1 flex items-center gap-1"><Clock className="h-3 w-3" /> SLA: {autoSla} (auto-applied if no due date set)</p>}
            </div>
            <div>
              <Label required>Assign To</Label>
              <SearchableSelect
                value={form.assignedToUserId}
                onChange={v => setForm(p => ({ ...p, assignedToUserId: v }))}
                placeholder="Select user"
                options={users.map(u => ({ value: u.userId, label: `${u.fullName} (${u.role})` }))}
              />
            </div>
          </div>

          <div>
            <Label>Due Date <span className="text-muted-foreground text-[11px]">(optional, auto-calculated from Item SLA if blank)</span></Label>
            <div className="relative">
              <Calendar className="absolute left-3 top-1/2 -translate-y-1/2 h-3.5 w-3.5 text-muted-foreground/60" />
              <Input type="datetime-local" value={form.dueDate} onChange={e => setForm(p => ({ ...p, dueDate: e.target.value }))} className="pl-9" />
            </div>
          </div>

          <div>
            <Label>Attachments</Label>
            <label className="flex items-center justify-center gap-2 rounded-lg border border-dashed py-3 cursor-pointer hover:border-gold/40 hover:bg-gold/5 transition-colors">
              <Plus className="h-4 w-4 text-muted-foreground/60" />
              <span className="text-[12px] text-muted-foreground">{files.length === 0 ? 'Click to upload files' : `${files.length} file(s) selected`}</span>
              <input type="file" multiple className="hidden" onChange={e => { if (e.target.files) setFiles(prev => [...prev, ...Array.from(e.target.files!)]) }} />
            </label>
            {files.length > 0 && (
              <div className="mt-2 space-y-1">
                {files.map((f, i) => (
                  <div key={i} className="flex items-center gap-2 text-[12px] text-foreground">
                    <span className="flex-1 truncate">{f.name}</span>
                    <button onClick={() => setFiles(p => p.filter((_, j) => j !== i))} className="text-muted-foreground hover:text-destructive cursor-pointer">
                      <X className="h-3 w-3" />
                    </button>
                  </div>
                ))}
              </div>
            )}
          </div>
        </div>
        <div className="flex justify-end gap-2 px-5 py-3 border-t" style={{ borderColor: isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0' }}>
          <Button variant="outline" size="sm" onClick={onClose}>Cancel</Button>
          <Button size="sm" disabled={!formValid || submitting} onClick={onSubmit}>
            {submitting ? <Loader2 className="h-3.5 w-3.5 animate-spin mr-1" /> : null}
            Create Task
          </Button>
        </div>
      </div>
    </div>
  )
}
