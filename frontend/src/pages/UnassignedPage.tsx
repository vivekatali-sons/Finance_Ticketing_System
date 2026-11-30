import { useEffect, useMemo, useState } from 'react'
import { Link } from 'react-router'
import {
  Inbox, AlertTriangle, FileText, Timer, Search, Filter, Download, UserPlus, Pencil, XCircle,
  ChevronLeft, ChevronRight, ChevronUp, ChevronDown, Loader2, Paperclip, X, Send, Eye, ExternalLink, Layers,
} from 'lucide-react'
import { Card } from '@/components/ui/card'
import { Button } from '@/components/ui/button'
import { Input } from '@/components/ui/input'
import { useToast } from '@/components/ui/toast'
import { ticketService, type UnassignedTicket, type UnassignedKpis } from '@/services/ticketService'
import { AssignTicketModal } from '@/components/AssignTicketModal'
import { BulkAssignModal } from '@/components/BulkAssignModal'
import { formatTicketId } from '@/lib/utils'

const PAGE_SIZE = 20
const fmtDate = (s?: string) => {
  if (!s) return '-'
  const d = new Date(s)
  return isNaN(d.getTime()) ? '-' : d.toLocaleString('en-GB', { day: '2-digit', month: 'short', year: 'numeric', hour: '2-digit', minute: '2-digit' })
}
const fmtAge = (h: number) => (h <= 0 ? '-' : h < 24 ? `${h}h` : `${Math.floor(h / 24)}d`)
const emptyKpis: UnassignedKpis = { totalUnassigned: 0, receivedToday: 0, thisWeek: 0, agedOver3Days: 0, oldestHours: 0 }

type SortKey = 'Id' | 'Subject' | 'Requester' | 'CreatedDate'

export function UnassignedPage() {
  const toast = useToast()
  const [items, setItems] = useState<UnassignedTicket[]>([])
  const [kpis, setKpis] = useState<UnassignedKpis>(emptyKpis)
  const [filteredCount, setFilteredCount] = useState(0)
  const [loading, setLoading] = useState(true)

  const [page, setPage] = useState(1)
  const [search, setSearch] = useState('')
  const [debounced, setDebounced] = useState('')
  const [sortBy, setSortBy] = useState<SortKey>('CreatedDate')
  const [sortDir, setSortDir] = useState<'ASC' | 'DESC'>('DESC')
  const [refreshTick, setRefreshTick] = useState(0)

  const [assignTarget, setAssignTarget] = useState<UnassignedTicket | null>(null)
  const [editTarget, setEditTarget] = useState<UnassignedTicket | null>(null)
  const [cancelTarget, setCancelTarget] = useState<UnassignedTicket | null>(null)
  const [selected, setSelected] = useState<Set<number>>(new Set())
  const [showBulk, setShowBulk] = useState(false)

  // debounce search
  useEffect(() => { const t = setTimeout(() => { setDebounced(search); setPage(1) }, 350); return () => clearTimeout(t) }, [search])
  // clear selection when the page / filter / sort changes (not on silent refresh)
  useEffect(() => { setSelected(new Set()) }, [page, debounced, sortBy, sortDir])

  const modalOpen = !!(assignTarget || editTarget || cancelTarget)

  // param-driven load (shows the spinner; surfaces errors)
  useEffect(() => {
    let cancelled = false
    setLoading(true)
    ticketService.listUnassigned({ page, pageSize: PAGE_SIZE, searchTerm: debounced || undefined, sortBy, sortDir })
      .then(r => { if (cancelled) return; setItems(r.data?.items || []); setKpis(r.data?.kpis || emptyKpis); setFilteredCount(r.data?.filteredCount || 0) })
      .catch(() => { if (!cancelled) toast.error('Failed to load unassigned tickets') })
      .finally(() => { if (!cancelled) setLoading(false) })
    return () => { cancelled = true }
  }, [page, debounced, sortBy, sortDir, refreshTick]) // eslint-disable-line react-hooks/exhaustive-deps

  // Silent background auto-refresh every 5s: updates rows + KPIs in place with NO
  // spinner and NO page reload, and pauses while a modal is open so it never
  // interrupts an assign / edit / cancel in progress.
  useEffect(() => {
    if (modalOpen) return
    const id = setInterval(() => {
      if (document.visibilityState !== 'visible') return
      ticketService.listUnassigned({ page, pageSize: PAGE_SIZE, searchTerm: debounced || undefined, sortBy, sortDir })
        .then(r => { setItems(r.data?.items || []); setKpis(r.data?.kpis || emptyKpis); setFilteredCount(r.data?.filteredCount || 0) })
        .catch(() => { /* silent: the visible load already surfaces errors */ })
    }, 20000)
    return () => clearInterval(id)
  }, [page, debounced, sortBy, sortDir, modalOpen]) // eslint-disable-line react-hooks/exhaustive-deps

  const reload = () => setRefreshTick(t => t + 1)
  const totalPages = Math.max(1, Math.ceil(filteredCount / PAGE_SIZE))

  const toggleSort = (key: SortKey) => {
    if (sortBy === key) setSortDir(d => (d === 'ASC' ? 'DESC' : 'ASC'))
    else { setSortBy(key); setSortDir(key === 'CreatedDate' ? 'DESC' : 'ASC') }
    setPage(1)
  }
  const SortArrow = ({ k }: { k: SortKey }) =>
    sortBy !== k ? <ChevronDown className="h-3 w-3 opacity-25" />
      : sortDir === 'ASC' ? <ChevronUp className="h-3 w-3 text-gold" /> : <ChevronDown className="h-3 w-3 text-gold" />

  const exportCsv = () => {
    const rows = [['ID', 'Subject', 'Requester', 'Created'], ...items.map(t =>
      [formatTicketId(t.workOrderId), t.title || '', t.requesterName || t.externalRequesterEmail || '', fmtDate(t.createdTime)])]
    const csv = rows.map(r => r.map(c => `"${String(c).replace(/"/g, '""')}"`).join(',')).join('\n')
    const url = URL.createObjectURL(new Blob([csv], { type: 'text/csv' }))
    const a = document.createElement('a'); a.href = url; a.download = 'unassigned-tickets.csv'; a.click(); URL.revokeObjectURL(url)
  }

  const kpiCards = useMemo(() => [
    { label: 'TOTAL UNASSIGNED', value: kpis.totalUnassigned, icon: Inbox, sub: undefined as string | undefined },
    { label: 'RECEIVED TODAY', value: kpis.receivedToday, icon: AlertTriangle, sub: undefined },
    { label: 'THIS WEEK', value: kpis.thisWeek, icon: FileText, sub: undefined },
    { label: 'AGED > 3 DAYS', value: kpis.agedOver3Days, icon: Timer, sub: kpis.oldestHours > 0 ? `oldest ${fmtAge(kpis.oldestHours)}` : undefined },
  ], [kpis])

  return (
    <div className="flex flex-col gap-5 h-[calc(100vh-6rem)] sm:h-[calc(100vh-7rem)] min-h-0">
      <div className="shrink-0">
        <div className="flex items-center gap-2">
          <h1 className="text-xl font-semibold text-foreground">Unassigned</h1>
          <span className="inline-flex items-center gap-1 text-[11px] text-emerald-500" title="Live — auto-refreshing every 5s">
            <span className="relative flex h-1.5 w-1.5">
              <span className="absolute inline-flex h-full w-full animate-ping rounded-full bg-emerald-400 opacity-75" />
              <span className="relative inline-flex h-1.5 w-1.5 rounded-full bg-emerald-500" />
            </span>
            Live
          </span>
        </div>
        <p className="text-[13px] text-muted-foreground">Showing {items.length} of {filteredCount} unassigned tickets waiting for assignment.</p>
      </div>

      {/* KPI cards */}
      <div className="shrink-0 grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
        {kpiCards.map(c => (
          <Card key={c.label} className="p-4">
            <div className="flex items-start justify-between">
              <span className="text-[11px] font-medium tracking-wide text-muted-foreground">{c.label}</span>
              <c.icon className="h-4 w-4 text-muted-foreground/50" />
            </div>
            <div className="mt-1.5 text-2xl font-bold text-foreground tabular-nums">{c.value}</div>
            {c.sub && <div className="text-[11px] text-muted-foreground mt-0.5">{c.sub}</div>}
          </Card>
        ))}
      </div>

      {/* toolbar */}
      <Card className="shrink-0 p-2.5 flex items-center gap-2">
        <div className="relative flex-1">
          <Search className="absolute left-3 top-1/2 -translate-y-1/2 h-4 w-4 text-muted-foreground/50" />
          <Input value={search} onChange={e => setSearch(e.target.value)} placeholder="Search by ID, title, requester..." className="pl-9 h-9" />
        </div>
        <Button variant="outline" size="sm" className="h-9 gap-1.5" disabled><Filter className="h-3.5 w-3.5" /> Filters</Button>
        <Button variant="outline" size="sm" className="h-9 gap-1.5" onClick={exportCsv} disabled={items.length === 0}><Download className="h-3.5 w-3.5" /> Export</Button>
      </Card>

      {/* table */}
      <Card className="p-0 flex-1 min-h-0 flex flex-col overflow-hidden">
        <div className="flex-1 min-h-0 overflow-auto">
        {loading ? (
          <div className="flex items-center justify-center py-20 text-muted-foreground"><Loader2 className="h-5 w-5 animate-spin mr-2" /> Loading…</div>
        ) : items.length === 0 ? (
          <div className="flex flex-col items-center justify-center py-20 text-muted-foreground">
            <Inbox className="h-10 w-10 mb-3 opacity-40" />
            <p className="text-[14px]">No unassigned vendor tickets. You're all caught up.</p>
          </div>
        ) : (
          <table className="w-full text-[13px]">
            <thead className="sticky top-0 z-10 [&_th]:bg-card">
              <tr className="border-b text-left text-[11px] uppercase tracking-wide text-muted-foreground">
                <th className="px-3 py-3 w-10">
                  <input type="checkbox" aria-label="Select all" className="h-4 w-4 rounded border-muted-foreground/40 accent-[#B8962E] cursor-pointer"
                    checked={items.length > 0 && items.every(t => selected.has(t.workOrderId))}
                    ref={el => { if (el) el.indeterminate = selected.size > 0 && !items.every(t => selected.has(t.workOrderId)) }}
                    onChange={e => setSelected(e.target.checked ? new Set(items.map(t => t.workOrderId)) : new Set())} />
                </th>
                <th className="px-4 py-3 font-medium">Action</th>
                <Th label="ID" k="Id" onSort={toggleSort} arrow={<SortArrow k="Id" />} />
                <Th label="Subject" k="Subject" onSort={toggleSort} arrow={<SortArrow k="Subject" />} />
                <Th label="Requester Name" k="Requester" onSort={toggleSort} arrow={<SortArrow k="Requester" />} />
                <Th label="Created Date" k="CreatedDate" onSort={toggleSort} arrow={<SortArrow k="CreatedDate" />} />
              </tr>
            </thead>
            <tbody>
              {items.map(t => (
                <tr key={t.workOrderId} className={`border-b last:border-0 hover:bg-accent/40 ${selected.has(t.workOrderId) ? 'bg-[#B8962E]/8' : ''}`}>
                  <td className="px-3 py-2.5">
                    <input type="checkbox" aria-label={`Select ${formatTicketId(t.workOrderId)}`} className="h-4 w-4 rounded border-muted-foreground/40 accent-[#B8962E] cursor-pointer"
                      checked={selected.has(t.workOrderId)}
                      onChange={e => setSelected(prev => { const n = new Set(prev); if (e.target.checked) n.add(t.workOrderId); else n.delete(t.workOrderId); return n })} />
                  </td>
                  <td className="px-4 py-2.5">
                    <div className="flex items-center gap-1.5">
                      <button onClick={() => setAssignTarget(t)} title="Assign"
                        className="inline-flex items-center gap-1 rounded-md px-2.5 py-1 text-[11px] font-medium"
                        style={{ background: 'linear-gradient(135deg, #B8962E 0%, #D4AF5A 100%)', color: '#0C1524' }}>
                        <UserPlus className="h-3.5 w-3.5" /> Assign
                      </button>
                      <button onClick={() => setEditTarget(t)} title="Edit subject / requester"
                        className="flex h-6 w-6 items-center justify-center rounded-full border text-muted-foreground hover:text-foreground hover:bg-accent/50">
                        <Pencil className="h-3 w-3" />
                      </button>
                      <button onClick={() => setCancelTarget(t)} title="Cancel / dismiss"
                        className="flex h-6 w-6 items-center justify-center rounded-full border border-destructive/30 text-destructive hover:bg-destructive/10">
                        <XCircle className="h-3 w-3" />
                      </button>
                      <Link to={`/unassigned/${t.workOrderId}`} state={{ ticket: t }} title="View details"
                        className="flex h-6 w-6 items-center justify-center rounded-full border text-muted-foreground hover:text-foreground hover:bg-accent/50">
                        <Eye className="h-3 w-3" />
                      </Link>
                      <a href={`/unassigned/${t.workOrderId}`} target="_blank" rel="noopener noreferrer" title="Open in new tab"
                        className="flex h-6 w-6 items-center justify-center rounded-full border text-muted-foreground hover:text-foreground hover:bg-accent/50">
                        <ExternalLink className="h-3 w-3" />
                      </a>
                    </div>
                  </td>
                  <td className="px-4 py-2.5 font-mono text-[12px] whitespace-nowrap">
                    <Link to={`/unassigned/${t.workOrderId}`} state={{ ticket: t }} className="text-gold hover:underline">{formatTicketId(t.workOrderId)}</Link>
                  </td>
                  <td className="px-4 py-2.5 max-w-[420px]">
                    <Link to={`/unassigned/${t.workOrderId}`} state={{ ticket: t }} className="line-clamp-1 text-foreground hover:text-gold" title={t.title || ''}>{t.title || '(no subject)'}</Link>
                    {t.attachmentCount > 0 && (
                      <span className="inline-flex items-center gap-1 text-[11px] text-muted-foreground mt-0.5"><Paperclip className="h-3 w-3" />{t.attachmentCount}</span>
                    )}
                  </td>
                  <td className="px-4 py-2.5 text-muted-foreground">{t.requesterName || t.externalRequesterEmail || '-'}</td>
                  <td className="px-4 py-2.5 text-muted-foreground whitespace-nowrap">{fmtDate(t.createdTime)}</td>
                </tr>
              ))}
            </tbody>
          </table>
        )}
        </div>

        {/* pagination */}
        {!loading && filteredCount > 0 && (
          <div className="shrink-0 flex items-center justify-between px-4 py-3 border-t text-[12px] text-muted-foreground">
            <span>Page {page} of {totalPages} · {filteredCount} total</span>
            <div className="flex items-center gap-1">
              <button onClick={() => setPage(p => Math.max(1, p - 1))} disabled={page <= 1}
                className="rounded-lg p-1.5 hover:bg-accent/10 disabled:opacity-30 disabled:cursor-not-allowed"><ChevronLeft className="h-4 w-4" /></button>
              <button onClick={() => setPage(p => Math.min(totalPages, p + 1))} disabled={page >= totalPages}
                className="rounded-lg p-1.5 hover:bg-accent/10 disabled:opacity-30 disabled:cursor-not-allowed"><ChevronRight className="h-4 w-4" /></button>
            </div>
          </div>
        )}
      </Card>

      {assignTarget && (
        <AssignTicketModal workOrderId={assignTarget.workOrderId} title={assignTarget.title}
          onClose={() => setAssignTarget(null)} onAssigned={() => { setAssignTarget(null); reload() }} />
      )}
      {editTarget && (
        <EditModal ticket={editTarget} onClose={() => setEditTarget(null)} onSaved={() => { setEditTarget(null); reload() }} />
      )}
      {cancelTarget && (
        <CancelModal ticket={cancelTarget} onClose={() => setCancelTarget(null)} onCancelled={() => { setCancelTarget(null); reload() }} />
      )}

      {/* floating bulk-assign bar — appears when 2+ tickets are selected */}
      {selected.size > 1 && (
        <div className="fixed bottom-6 left-1/2 -translate-x-1/2 z-40 flex items-center gap-3 rounded-full border bg-card shadow-xl px-4 py-2.5 animate-fade-in-up">
          <span className="text-[13px] font-medium text-foreground">{selected.size} selected</span>
          <button onClick={() => setSelected(new Set())} className="text-[12px] text-muted-foreground hover:text-foreground">Clear</button>
          <Button size="sm" onClick={() => setShowBulk(true)} className="gap-1.5 text-[#0C1524] font-semibold"
            style={{ background: 'linear-gradient(135deg, #B8962E 0%, #D4AF5A 100%)' }}>
            <Layers className="h-3.5 w-3.5" /> Bulk assign {selected.size}
          </Button>
        </div>
      )}
      {showBulk && (
        <BulkAssignModal workOrderIds={Array.from(selected)}
          onClose={() => setShowBulk(false)}
          onAssigned={() => { setShowBulk(false); setSelected(new Set()); reload() }} />
      )}
    </div>
  )
}

function Th({ label, k, onSort, arrow }: { label: string; k: SortKey; onSort: (k: SortKey) => void; arrow: React.ReactNode }) {
  return (
    <th className="px-4 py-3 font-medium">
      <button onClick={() => onSort(k)} className="inline-flex items-center gap-1 hover:text-foreground">{label} {arrow}</button>
    </th>
  )
}

function EditModal({ ticket, onClose, onSaved }: { ticket: UnassignedTicket; onClose: () => void; onSaved: () => void }) {
  const toast = useToast()
  const [title, setTitle] = useState(ticket.title || '')
  const [name, setName] = useState(ticket.externalRequesterName || '')
  const [email, setEmail] = useState(ticket.externalRequesterEmail || '')
  const [saving, setSaving] = useState(false)
  const save = async () => {
    setSaving(true)
    try { await ticketService.editUnassigned(ticket.workOrderId, { title, externalRequesterName: name, externalRequesterEmail: email }); toast.success('Ticket updated'); onSaved() }
    catch { toast.error('Failed to update ticket') } finally { setSaving(false) }
  }
  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/50 p-4" onClick={() => !saving && onClose()}>
      <div className="w-full max-w-md rounded-xl bg-card border shadow-xl" onClick={e => e.stopPropagation()}>
        <div className="flex items-center justify-between px-5 py-4 border-b">
          <h2 className="text-[15px] font-semibold">Edit ticket {formatTicketId(ticket.workOrderId)}</h2>
          <button onClick={onClose}><X className="h-4 w-4 text-muted-foreground hover:text-foreground" /></button>
        </div>
        <div className="px-5 py-4 space-y-3">
          <div><label className="text-[12px] font-medium mb-1 block">Subject</label><Input value={title} onChange={e => setTitle(e.target.value)} /></div>
          <div><label className="text-[12px] font-medium mb-1 block">Requester name</label><Input value={name} onChange={e => setName(e.target.value)} /></div>
          <div><label className="text-[12px] font-medium mb-1 block">Requester email</label><Input value={email} onChange={e => setEmail(e.target.value)} /></div>
        </div>
        <div className="flex justify-end gap-2 px-5 py-4 border-t">
          <Button variant="outline" size="sm" onClick={onClose} disabled={saving}>Cancel</Button>
          <Button size="sm" onClick={save} disabled={saving || !title.trim()} className="gap-1.5">{saving ? <Loader2 className="h-3.5 w-3.5 animate-spin" /> : <Send className="h-3.5 w-3.5" />} Save</Button>
        </div>
      </div>
    </div>
  )
}

function CancelModal({ ticket, onClose, onCancelled }: { ticket: UnassignedTicket; onClose: () => void; onCancelled: () => void }) {
  const toast = useToast()
  const [reason, setReason] = useState('')
  const [busy, setBusy] = useState(false)
  const cancel = async () => {
    setBusy(true)
    try { await ticketService.cancelUnassigned(ticket.workOrderId, reason.trim() || undefined); toast.success('Ticket cancelled'); onCancelled() }
    catch { toast.error('Failed to cancel ticket') } finally { setBusy(false) }
  }
  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/50 p-4" onClick={() => !busy && onClose()}>
      <div className="w-full max-w-md rounded-xl bg-card border shadow-xl" onClick={e => e.stopPropagation()}>
        <div className="flex items-center gap-2 px-5 py-4 border-b">
          <XCircle className="h-5 w-5 text-destructive" />
          <h2 className="text-[15px] font-semibold">Cancel ticket {formatTicketId(ticket.workOrderId)}?</h2>
        </div>
        <div className="px-5 py-4 space-y-3">
          <p className="text-[13px] text-muted-foreground">This dismisses the vendor ticket (e.g. junk / not actionable). It will leave the queue.</p>
          <div><label className="text-[12px] font-medium mb-1 block">Reason (optional)</label><Input value={reason} onChange={e => setReason(e.target.value)} placeholder="e.g. spam / duplicate" /></div>
        </div>
        <div className="flex justify-end gap-2 px-5 py-4 border-t">
          <Button variant="outline" size="sm" onClick={onClose} disabled={busy}>Keep</Button>
          <Button size="sm" onClick={cancel} disabled={busy} className="gap-1.5 bg-destructive hover:bg-destructive/90 text-destructive-foreground">{busy ? <Loader2 className="h-3.5 w-3.5 animate-spin" /> : <XCircle className="h-3.5 w-3.5" />} Cancel ticket</Button>
        </div>
      </div>
    </div>
  )
}
