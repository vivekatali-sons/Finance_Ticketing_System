import { useCallback, useEffect, useState } from 'react'
import { useParams, useNavigate, useLocation } from 'react-router'
import {
  Inbox, Mail, Clock, User, Paperclip, Download, UserPlus, Pencil, XCircle, Loader2, Send,
} from 'lucide-react'
import { Card } from '@/components/ui/card'
import { Button } from '@/components/ui/button'
import { Badge } from '@/components/ui/badge'
import { Input } from '@/components/ui/input'
import { Avatar } from '@/components/ui/avatar'
import { useToast } from '@/components/ui/toast'
import { apiUrl, downloadAuthenticated } from '@/services/api'
import { DetailHeader } from '@/components/DetailHeader'
import { AssignTicketModal } from '@/components/AssignTicketModal'
import { ticketService } from '@/services/ticketService'
import { formatTicketId } from '@/lib/utils'

// Dedicated read-only detail view for an UNASSIGNED (status 600) vendor-email
// ticket. The email body can be large (inline images), so we render the shell +
// subject + metadata INSTANTLY (seeded from the list via navigation state) and
// lazy-load the heavy body behind a shimmer skeleton, instead of blocking the
// whole page on one big fetch.

const headers = (): Record<string, string> => ({ Authorization: `Bearer ${localStorage.getItem('token')}` })

const sanitize = (html: string) => {
  const doc = new DOMParser().parseFromString(html, 'text/html')
  doc.querySelectorAll('script,iframe,object,embed').forEach(el => el.remove())
  doc.querySelectorAll('*').forEach(el => { for (const a of [...el.attributes]) { if (a.name.startsWith('on')) el.removeAttribute(a.name) } })
  return doc.body.innerHTML
}
const fmtDate = (s?: string | null) => {
  if (!s) return '-'
  const d = new Date(s)
  return isNaN(d.getTime()) ? '-' : d.toLocaleString('en-GB', { day: '2-digit', month: 'short', year: 'numeric', hour: '2-digit', minute: '2-digit' })
}

interface Conv { conversationId: number; convTitle: string; senderName: string; senderEmail: string; isIncoming: boolean; createdOn: string }
interface Att { attachmentName: string; attachmentPath: string; attachmentSize?: string }

// FB-style shimmer line.
const Bar = ({ w = 'w-full', h = 'h-3' }: { w?: string; h?: string }) => <div className={`${h} ${w} rounded bg-muted`} />

export function UnassignedDetailPage() {
  const { id } = useParams()
  const navigate = useNavigate()
  const location = useLocation()
  const toast = useToast()
  const seed = (location.state as { ticket?: Record<string, any> } | null)?.ticket

  const [full, setFull] = useState<Record<string, any> | null>(null)
  const [bodyLoading, setBodyLoading] = useState(true)
  const [notFound, setNotFound] = useState(false)
  const [convs, setConvs] = useState<Conv[]>([])
  const [convLoading, setConvLoading] = useState(true)
  const [atts, setAtts] = useState<Att[]>([])
  const [showAssign, setShowAssign] = useState(false)
  const [showEdit, setShowEdit] = useState(false)
  const [showCancel, setShowCancel] = useState(false)

  // Header only — fast, no heavy email body — so subject + meta paint immediately.
  // Merged into `full` so all display fields keep reading from the same state.
  const loadHeader = useCallback(() => {
    fetch(apiUrl(`/workorders/${id}/header`), { headers: headers() }).then(r => r.json())
      // The header endpoint returns Description/Resolution as NULL (they load via /description).
      // Preserve any already-loaded body so the header merge never clobbers it back to "(no content)".
      .then(res => { if (res.data) setFull(prev => ({ ...prev, ...res.data, description: prev?.description ?? res.data.description, resolution: prev?.resolution ?? res.data.resolution })); else setNotFound(true) })
      .catch(() => toast.error('Failed to load ticket'))
  }, [id]) // eslint-disable-line react-hooks/exhaustive-deps

  const load = useCallback(() => {
    setBodyLoading(true); setConvLoading(true)
    // 1) Header first so the shell + subject + metadata paint instantly.
    loadHeader()
    // 2) Heavy: the (potentially large) email body streams in behind the shimmer.
    fetch(apiUrl(`/workorders/${id}/description`), { headers: headers() }).then(r => r.json())
      .then(res => { if (res.data) setFull(prev => ({ ...prev, description: res.data.description, resolution: res.data.resolution })) })
      .catch(() => {})
      .finally(() => setBodyLoading(false))
    // Light: conversation + attachments load independently.
    fetch(apiUrl(`/workorders/${id}/conversations`), { headers: headers() }).then(r => r.json())
      .then(res => { if (res.data) setConvs(res.data) }).catch(() => {}).finally(() => setConvLoading(false))
    fetch(apiUrl(`/workorders/${id}/attachments`), { headers: headers() }).then(r => r.json())
      .then(res => { if (res.data) setAtts(res.data) }).catch(() => {})
  }, [id, loadHeader]) // eslint-disable-line react-hooks/exhaustive-deps

  useEffect(() => { load() }, [load])

  if (notFound) return (
    <div className="p-8 text-center">
      <p className="text-muted-foreground text-[14px]">Ticket not found.</p>
      <Button variant="outline" className="mt-4" onClick={() => navigate('/unassigned')}>Back to Unassigned</Button>
    </div>
  )

  // Display fields: authoritative full -> instant seed -> skeleton.
  const woId = Number(full?.workOrderId ?? seed?.workOrderId ?? id)
  const title = full?.title ?? seed?.title ?? null
  const statusName = full?.statusName ?? 'Unassigned'
  const requesterName = full?.requesterName ?? full?.requester?.name ?? full?.externalRequesterName ?? seed?.requesterName ?? seed?.externalRequesterName ?? null
  const requesterEmail = full?.requesterEmail ?? full?.requester?.email ?? full?.externalRequesterEmail ?? seed?.externalRequesterEmail ?? null
  const received = full?.createdDate ?? full?.createdTime ?? seed?.createdTime ?? null
  const description: string | undefined = full?.description

  const infoCards = [
    { icon: Inbox, label: 'Status', value: statusName },
    { icon: User, label: 'Requester', value: requesterName },
    { icon: Mail, label: 'Email', value: requesterEmail },
    { icon: Clock, label: 'Received', value: received ? fmtDate(received) : null },
  ]

  return (
    <div className="w-full">
      <DetailHeader
        onBack={() => navigate('/unassigned')}
        backLabel="Back to Unassigned"
        eyebrow={`Unassigned · ${formatTicketId(woId)}`}
        title={title ?? 'Loading…'}
        actions={
          <>
            <Button size="sm" onClick={() => setShowAssign(true)}
              className="text-[#0C1524] text-[12px] h-8 font-semibold hover:opacity-90"
              style={{ background: 'linear-gradient(135deg, #D4AF5A 0%, #E5C77E 100%)' }}>
              <UserPlus className="h-3.5 w-3.5 mr-1.5" /> Assign
            </Button>
            <Button variant="ghost" size="sm" onClick={() => setShowEdit(true)}
              className="text-white border border-white/20 bg-white/10 hover:bg-white/20 text-[12px] h-8">
              <Pencil className="h-3.5 w-3.5 mr-1.5" /> Edit
            </Button>
            <Button variant="ghost" size="sm" onClick={() => setShowCancel(true)}
              className="text-white border border-white/20 bg-white/10 hover:bg-white/20 text-[12px] h-8">
              <XCircle className="h-3.5 w-3.5 mr-1.5" /> Cancel
            </Button>
          </>
        }
      >
        <Badge variant="warning" className="text-[12px] px-3 py-1">{statusName}</Badge>
        <span className="text-white/50 text-[12px] flex items-center gap-1.5"><Mail className="h-3 w-3" /> From email</span>
        <span className="text-white/50 text-[12px] flex items-center gap-1.5"><Clock className="h-3 w-3" /> {fmtDate(received)}</span>
      </DetailHeader>

      {/* info grid */}
      <div className="grid grid-cols-2 lg:grid-cols-4 gap-4 mb-6">
        {infoCards.map(c => (
          <Card key={c.label} className="p-4">
            <div className="flex items-center gap-2 text-muted-foreground text-[11px] uppercase tracking-wide mb-1"><c.icon className="h-3.5 w-3.5" /> {c.label}</div>
            {c.value != null
              ? <div className="text-[14px] font-medium text-foreground break-words">{c.value}</div>
              : <div className="animate-pulse pt-1"><Bar w="w-2/3" /></div>}
          </Card>
        ))}
      </div>

      {/* email (70%) + conversation/attachments (right) */}
      <div className="flex flex-col lg:flex-row gap-4 items-start">
        <Card className="p-5 w-full lg:w-[70%]">
          <h3 className="text-[13px] font-semibold text-foreground mb-3 flex items-center gap-2"><Mail className="h-4 w-4" /> Original email</h3>
          {bodyLoading ? (
            <div className="space-y-3 animate-pulse rounded-lg border border-border bg-muted/20 p-4">
              <Bar w="w-1/3" /><Bar w="w-3/4" /><Bar w="w-2/3" />
              <div className="h-44 w-full rounded bg-muted" />
              <Bar w="w-1/2" /><Bar w="w-5/6" /><Bar w="w-2/5" />
              <p className="text-[11px] text-muted-foreground not-prose pt-1">Loading email…</p>
            </div>
          ) : description ? (
            <div className="max-h-[62vh] overflow-y-auto rounded-lg border border-border bg-muted/20 p-4">
              <div className="text-[13px] text-foreground/90 leading-relaxed max-w-none break-words [&_a]:text-blue-600 [&_a]:underline [&_img]:max-w-full [&_table]:max-w-full"
                dangerouslySetInnerHTML={{ __html: sanitize(String(description)) }} />
            </div>
          ) : <p className="text-muted-foreground text-[13px]">(no content)</p>}
        </Card>

        <div className="w-full lg:flex-1 space-y-4">
          <Card className="p-5">
            <h3 className="text-[13px] font-semibold text-foreground mb-3 flex items-center gap-2"><Send className="h-4 w-4" /> Conversation{convs.length ? ` (${convs.length})` : ''}</h3>
            {convLoading ? (
              <div className="space-y-3 animate-pulse">
                {[0, 1].map(i => <div key={i} className="flex items-center gap-3"><div className="h-7 w-7 rounded-full bg-muted" /><div className="flex-1 space-y-1.5"><Bar w="w-1/2" /><Bar w="w-3/4" h="h-2" /></div></div>)}
              </div>
            ) : convs.length === 0 ? (
              <p className="text-muted-foreground text-[12px]">No replies yet.</p>
            ) : (
              <div className="space-y-1">
                {convs.map(c => (
                  <div key={c.conversationId} className="flex items-center gap-2.5 py-2 border-b last:border-0">
                    <Avatar name={c.senderName || 'NA'} size="sm" className={c.isIncoming ? 'bg-blue-600' : 'bg-emerald-600'} />
                    <div className="min-w-0 flex-1">
                      <div className="text-[12px] font-medium text-foreground truncate">{c.senderName || c.senderEmail || 'Unknown'}</div>
                      <div className="text-[11px] text-muted-foreground truncate">{c.convTitle}</div>
                      <div className="text-[10px] text-muted-foreground/70">{fmtDate(c.createdOn)}</div>
                    </div>
                    <Badge variant={c.isIncoming ? 'info' : 'success'} className="text-[10px] shrink-0">{c.isIncoming ? 'In' : 'Sent'}</Badge>
                  </div>
                ))}
              </div>
            )}
          </Card>

          {atts.length > 0 && (
            <Card className="p-5">
              <h3 className="text-[13px] font-semibold text-foreground mb-3 flex items-center gap-2"><Paperclip className="h-4 w-4" /> Attachments ({atts.length})</h3>
              <div className="space-y-1">
                {atts.map((a, i) => (
                  <button key={`${a.attachmentPath}-${i}`}
                    onClick={() => downloadAuthenticated(`/workorders/attachments/download?path=${encodeURIComponent(a.attachmentPath)}`, a.attachmentName)}
                    className="flex items-center gap-2 w-full text-left px-2.5 py-2 rounded-md hover:bg-accent/40 text-[12px]">
                    <Paperclip className="h-3.5 w-3.5 text-muted-foreground shrink-0" />
                    <span className="flex-1 truncate">{a.attachmentName}</span>
                    <Download className="h-3.5 w-3.5 text-muted-foreground shrink-0" />
                  </button>
                ))}
              </div>
            </Card>
          )}
        </div>
      </div>

      {showAssign && (
        <AssignTicketModal workOrderId={woId} title={title || ''}
          onClose={() => setShowAssign(false)}
          onAssigned={() => { setShowAssign(false); toast.success('Ticket assigned successfully'); navigate('/unassigned') }} />
      )}
      {showEdit && (
        <EditModal woId={woId} initial={{ title: title || '', name: requesterName && requesterName !== '-' ? requesterName : '', email: requesterEmail || '' }}
          onClose={() => setShowEdit(false)} onSaved={() => { setShowEdit(false); loadHeader() }} />
      )}
      {showCancel && (
        <CancelModal woId={woId} onClose={() => setShowCancel(false)}
          onCancelled={() => { setShowCancel(false); toast.success('Ticket cancelled'); navigate('/unassigned') }} />
      )}
    </div>
  )
}

function EditModal({ woId, initial, onClose, onSaved }: { woId: number; initial: { title: string; name: string; email: string }; onClose: () => void; onSaved: () => void }) {
  const toast = useToast()
  const [title, setTitle] = useState(initial.title)
  const [name, setName] = useState(initial.name)
  const [email, setEmail] = useState(initial.email)
  const [saving, setSaving] = useState(false)
  const save = async () => {
    setSaving(true)
    try { await ticketService.editUnassigned(woId, { title, externalRequesterName: name, externalRequesterEmail: email }); toast.success('Ticket updated'); onSaved() }
    catch { toast.error('Failed to update ticket') } finally { setSaving(false) }
  }
  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/50 p-4" onClick={() => !saving && onClose()}>
      <div className="w-full max-w-md rounded-xl bg-card border shadow-xl" onClick={e => e.stopPropagation()}>
        <div className="flex items-center justify-between px-5 py-4 border-b">
          <h2 className="text-[15px] font-semibold">Edit ticket {formatTicketId(woId)}</h2>
          <button onClick={onClose}><XCircle className="h-4 w-4 text-muted-foreground hover:text-foreground" /></button>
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

function CancelModal({ woId, onClose, onCancelled }: { woId: number; onClose: () => void; onCancelled: () => void }) {
  const toast = useToast()
  const [reason, setReason] = useState('')
  const [busy, setBusy] = useState(false)
  const cancel = async () => {
    setBusy(true)
    try { await ticketService.cancelUnassigned(woId, reason.trim() || undefined); toast.success('Ticket cancelled'); onCancelled() }
    catch { toast.error('Failed to cancel ticket') } finally { setBusy(false) }
  }
  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/50 p-4" onClick={() => !busy && onClose()}>
      <div className="w-full max-w-md rounded-xl bg-card border shadow-xl" onClick={e => e.stopPropagation()}>
        <div className="flex items-center gap-2 px-5 py-4 border-b">
          <XCircle className="h-5 w-5 text-destructive" />
          <h2 className="text-[15px] font-semibold">Cancel ticket {formatTicketId(woId)}?</h2>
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
