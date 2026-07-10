import { useEffect, useState } from 'react'
import { X, Send, Clock, Loader2 } from 'lucide-react'
import { Button } from '@/components/ui/button'
import { SearchableSelect } from '@/components/ui/searchable-select'
import { useToast } from '@/components/ui/toast'
import { ticketService } from '@/services/ticketService'
import { lookupService, type FinanceSection, type FinanceTaxName, type FinanceTaxItem } from '@/services/lookupService'
import type { LookupItem } from '@/types'
import { formatTicketId } from '@/lib/utils'

const fmtDate = (s?: string) => {
  if (!s) return '-'
  const d = new Date(s)
  return isNaN(d.getTime()) ? '-' : d.toLocaleString('en-GB', { day: '2-digit', month: 'short', year: 'numeric', hour: '2-digit', minute: '2-digit' })
}
const uniq = (a: string[]) => Array.from(new Set(a.filter(Boolean)))

// Assign / triage an Unassigned vendor-email ticket: pick BU -> Department ->
// Main Category -> Sub-Category -> Item; the SLA previews on item pick; confirming
// routes the ticket (taxonomy + round-robin assignee + SLA + tasks, status -> In Progress).
export function AssignTicketModal({ workOrderId, title, onClose, onAssigned }: {
  workOrderId: number
  title?: string | null
  onClose: () => void
  onAssigned: () => void
}) {
  const toast = useToast()
  const [businessUnits, setBusinessUnits] = useState<LookupItem[]>([])
  const [sections, setSections] = useState<FinanceSection[]>([])
  const [mainCats, setMainCats] = useState<FinanceTaxName[]>([])
  const [subCats, setSubCats] = useState<FinanceTaxName[]>([])
  const [items, setItems] = useState<FinanceTaxItem[]>([])
  const [cas, setCas] = useState({ buId: '', sectionId: '', mainCat: '', subCat: '', taxonomyId: '' })
  const [stepLoading, setStepLoading] = useState({ main: false, sub: false, item: false })
  const [duePreview, setDuePreview] = useState<string | undefined>()
  const [submitting, setSubmitting] = useState(false)

  useEffect(() => {
    (async () => {
      try { const r = await lookupService.getBusinessUnits(); setBusinessUnits(r.data || []) } catch { toast.error('Failed to load business units') }
    })()
  }, []) // eslint-disable-line react-hooks/exhaustive-deps

  const pickBu = async (bu: string) => {
    setCas({ buId: bu, sectionId: '', mainCat: '', subCat: '', taxonomyId: '' })
    setSections([]); setMainCats([]); setSubCats([]); setItems([]); setDuePreview(undefined)
    if (!bu) return
    // Only the sections this BU is mapped to.
    try { const r = await lookupService.getFinanceSections(Number(bu)); setSections(r.data || []) } catch { toast.error('Failed to load departments') }
  }
  const pickSection = async (sid: string) => {
    setCas(c => ({ ...c, sectionId: sid, mainCat: '', subCat: '', taxonomyId: '' }))
    setMainCats([]); setSubCats([]); setItems([]); setDuePreview(undefined)
    if (!sid || !cas.buId) return
    setStepLoading(s => ({ ...s, main: true }))
    try { const r = await lookupService.getFinanceMainCategories(Number(cas.buId), Number(sid)); setMainCats(r.data || []) }
    catch {} finally { setStepLoading(s => ({ ...s, main: false })) }
  }
  const pickMain = async (mc: string) => {
    setCas(c => ({ ...c, mainCat: mc, subCat: '', taxonomyId: '' }))
    setSubCats([]); setItems([]); setDuePreview(undefined)
    if (!mc) return
    setStepLoading(s => ({ ...s, sub: true }))
    try { const r = await lookupService.getFinanceSubCategories(Number(cas.buId), Number(cas.sectionId), mc); setSubCats(r.data || []) }
    catch {} finally { setStepLoading(s => ({ ...s, sub: false })) }
  }
  const pickSub = async (sc: string) => {
    setCas(c => ({ ...c, subCat: sc, taxonomyId: '' }))
    setItems([]); setDuePreview(undefined)
    if (!sc) return
    setStepLoading(s => ({ ...s, item: true }))
    try { const r = await lookupService.getFinanceItems(Number(cas.buId), Number(cas.sectionId), cas.mainCat, sc); setItems(r.data || []) }
    catch {} finally { setStepLoading(s => ({ ...s, item: false })) }
  }
  const pickItem = async (tid: string) => {
    setCas(c => ({ ...c, taxonomyId: tid }))
    setDuePreview(undefined)
    const leaf = items.find(i => String(i.taxonomyId) === tid)
    if (leaf?.slaDays && leaf.slaDays > 0) {
      try { const r = await lookupService.getFinanceDueDatePreview(leaf.slaDays); setDuePreview(r.data?.dueDate) } catch {}
    }
  }
  const submit = async () => {
    if (!cas.taxonomyId) return
    setSubmitting(true)
    try {
      const r = await ticketService.triage(workOrderId, Number(cas.taxonomyId), cas.buId ? Number(cas.buId) : undefined)
      toast.success(`Ticket assigned successfully${r.data?.assignedTo ? ` to ${r.data.assignedTo}` : ''}`)
      onAssigned()
    } catch { toast.error('Failed to assign ticket') }
    finally { setSubmitting(false) }
  }
  const close = () => { if (!submitting) onClose() }
  const selectedItem = items.find(i => String(i.taxonomyId) === cas.taxonomyId)

  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/50 p-4" onClick={close}>
      <div className="w-full max-w-lg rounded-xl bg-card shadow-xl border" onClick={e => e.stopPropagation()}>
        <div className="flex items-center justify-between px-5 py-4 border-b">
          <div>
            <h2 className="text-[15px] font-semibold text-foreground">Assign ticket</h2>
            <p className="text-[12px] text-muted-foreground">{formatTicketId(workOrderId)} · BU → Category → Sub-Category → Item</p>
          </div>
          <button onClick={close} className="text-muted-foreground hover:text-foreground"><X className="h-4 w-4" /></button>
        </div>

        <div className="px-5 py-4 space-y-3.5">
          {title && <div className="rounded-lg bg-muted/40 px-3 py-2.5 text-[12px]"><p className="font-medium text-foreground truncate">{title}</p></div>}

          <div>
            <label className="text-[12px] font-medium text-foreground mb-1 block">Business Unit</label>
            <SearchableSelect value={cas.buId} onChange={pickBu} placeholder="Select business unit"
              options={businessUnits.map(b => ({ value: b.id, label: b.name }))} />
          </div>
          <div>
            <label className="text-[12px] font-medium text-foreground mb-1 block">Section</label>
            <SearchableSelect value={cas.sectionId} onChange={pickSection} placeholder="Select department" disabled={!cas.buId}
              options={sections.map(s => ({ value: s.sectionId, label: `${s.code} - ${s.name}` }))} />
          </div>
          <div>
            <label className="text-[12px] font-medium text-foreground mb-1 block">Main Category {stepLoading.main && <Loader2 className="inline h-3 w-3 animate-spin ml-1" />}</label>
            <SearchableSelect value={cas.mainCat} onChange={pickMain} placeholder="Select main category" disabled={!cas.sectionId || stepLoading.main}
              options={uniq(mainCats.map(m => m.mainCatName)).map(n => ({ value: n, label: n }))} />
          </div>
          <div>
            <label className="text-[12px] font-medium text-foreground mb-1 block">Sub-Category {stepLoading.sub && <Loader2 className="inline h-3 w-3 animate-spin ml-1" />}</label>
            <SearchableSelect value={cas.subCat} onChange={pickSub} placeholder="Select sub-category" disabled={!cas.mainCat || stepLoading.sub}
              options={uniq(subCats.map(s => s.subCatName)).map(n => ({ value: n, label: n }))} />
          </div>
          <div>
            <label className="text-[12px] font-medium text-foreground mb-1 block">Item {stepLoading.item && <Loader2 className="inline h-3 w-3 animate-spin ml-1" />}</label>
            <SearchableSelect value={cas.taxonomyId} onChange={pickItem} placeholder="Select item" disabled={!cas.subCat || stepLoading.item}
              options={items.map(i => ({ value: i.taxonomyId, label: i.itemName }))} />
          </div>

          {selectedItem && (
            <div className="rounded-lg border border-gold/30 bg-gold/8 px-3 py-2.5 text-[12px] space-y-1">
              <div className="flex items-center gap-2 text-foreground"><Clock className="h-3.5 w-3.5 text-gold" />
                <span className="font-medium">SLA:</span> {selectedItem.slaText || `${selectedItem.slaDays ?? '-'} day(s)`}
                {selectedItem.priority && <span className="ml-1 rounded bg-muted px-1.5 py-0.5 text-[11px]">{selectedItem.priority} priority</span>}
              </div>
              {duePreview && <p className="text-muted-foreground ml-5">Due by {fmtDate(duePreview)}</p>}
              <p className="text-muted-foreground ml-5">Auto-assigns by the item's round-robin pool and starts the SLA.</p>
            </div>
          )}
        </div>

        <div className="flex items-center justify-end gap-2 px-5 py-4 border-t">
          <Button variant="outline" size="sm" onClick={close} disabled={submitting}>Cancel</Button>
          <Button size="sm" onClick={submit} disabled={!cas.taxonomyId || submitting} className="gap-1.5">
            {submitting ? <Loader2 className="h-3.5 w-3.5 animate-spin" /> : <Send className="h-3.5 w-3.5" />} Assign & route
          </Button>
        </div>
      </div>
    </div>
  )
}
