import { useEffect, useMemo, useState } from 'react'
import { X, Send, Loader2, Users } from 'lucide-react'
import { Button } from '@/components/ui/button'
import { Textarea } from '@/components/ui/textarea'
import { MultiSelect } from '@/components/ui/multi-select'
import { useToast } from '@/components/ui/toast'
import { taskService, type AssignableUser } from '@/services/taskService'
import { ticketService } from '@/services/ticketService'
import { approvalService, type ApprovalBulkItem } from '@/services/approvalService'
import { lookupService } from '@/services/lookupService'

export type BulkReassignMode = 'task' | 'ticket' | 'approval'

interface Props {
  mode: BulkReassignMode
  /** Task ids or WorkOrder ids (task / ticket modes). */
  ids?: number[]
  /** Approval items (approval mode) — each carries its kind so the server picks the right SP. */
  approvalItems?: ApprovalBulkItem[]
  onClose: () => void
  onDone: () => void
}

const LABEL: Record<BulkReassignMode, { title: string; noun: string; target: string }> = {
  task: { title: 'Bulk reassign tasks', noun: 'task', target: 'assignee' },
  ticket: { title: 'Bulk reassign tickets', noun: 'ticket', target: 'assignee' },
  approval: { title: 'Bulk reassign approvals', noun: 'approval', target: 'approver' },
}

// Admin bulk reassign. The admin SEARCHES and picks the target person(s) manually — nothing
// is auto-routed. Pick ONE person => every selected item goes to them. Pick SEVERAL => the
// items are spread round-robin across them (server-side), so no one gets dumped on.
export function BulkReassignModal({ mode, ids = [], approvalItems = [], onClose, onDone }: Props) {
  const toast = useToast()
  const L = LABEL[mode]
  const count = mode === 'approval' ? approvalItems.length : ids.length

  const [options, setOptions] = useState<{ value: number; label: string; keywords?: string }[]>([])
  const [targets, setTargets] = useState<(string | number)[]>([])
  const [reason, setReason] = useState('')
  const [loadingOpts, setLoadingOpts] = useState(true)
  const [submitting, setSubmitting] = useState(false)

  // Tickets are assigned to a TECHNICIAN; tasks + approvals to a USER.
  useEffect(() => {
    (async () => {
      try {
        if (mode === 'ticket') {
          const r = await lookupService.getTechnicians()
          setOptions((r.data || []).map(t => ({ value: t.technicianId, label: t.technicianName, keywords: t.email })))
        } else {
          const r = await taskService.assignableUsers()
          setOptions((r.data || []).map((u: AssignableUser) => ({ value: u.userId, label: u.fullName, keywords: u.email })))
        }
      } catch { toast.error('Failed to load people') }
      finally { setLoadingOpts(false) }
    })()
  }, [mode]) // eslint-disable-line react-hooks/exhaustive-deps

  // Preview of how the round-robin will land, so the admin sees the split before committing.
  const split = useMemo(() => {
    const n = targets.length
    if (!n || !count) return []
    return targets.map((t, i) => {
      const share = Math.floor(count / n) + (i < count % n ? 1 : 0)
      return { label: options.find(o => String(o.value) === String(t))?.label ?? String(t), share }
    })
  }, [targets, count, options])

  const submit = async () => {
    if (!targets.length || !count) return
    setSubmitting(true)
    try {
      const targetIds = targets.map(Number)
      const r =
        mode === 'task' ? await taskService.reassignBulk(ids, targetIds, reason || undefined)
        : mode === 'ticket' ? await ticketService.reassignBulk(ids, targetIds, reason || undefined)
        : await approvalService.reassignApproverBulk(approvalItems, targetIds, reason || undefined)
      const d = r.data
      if (d && d.failed > 0) toast.error(`${d.reassigned} of ${d.total} reassigned · ${d.failed} failed`)
      else toast.success(`${d?.reassigned ?? count} ${L.noun}(s) reassigned across ${targetIds.length} ${targetIds.length === 1 ? 'person' : 'people'}`)
      onDone()
    } catch (e: any) { toast.error(e?.message || 'Bulk reassign failed') }
    finally { setSubmitting(false) }
  }

  const close = () => { if (!submitting) onClose() }

  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/50 p-4" onClick={close}>
      <div className="w-full max-w-lg rounded-xl bg-card shadow-xl border" onClick={e => e.stopPropagation()}>
        <div className="flex items-center justify-between px-5 py-4 border-b">
          <div>
            <h2 className="text-[15px] font-semibold text-foreground flex items-center gap-2">
              <Users className="h-4 w-4 text-gold" /> {L.title}
            </h2>
            <p className="text-[12px] text-muted-foreground">
              {count} {L.noun}{count === 1 ? '' : 's'} selected · search and pick the new {L.target}(s)
            </p>
          </div>
          <button onClick={close} className="text-muted-foreground hover:text-foreground"><X className="h-4 w-4" /></button>
        </div>

        <div className="px-5 py-4 space-y-3.5">
          <div>
            <label className="text-[12px] font-medium text-foreground mb-1 block">
              New {L.target}(s) {loadingOpts && <Loader2 className="inline h-3 w-3 animate-spin ml-1" />}
            </label>
            <MultiSelect
              searchable
              values={targets}
              onChange={setTargets}
              options={options}
              disabled={loadingOpts}
              placeholder={`Search and select ${L.target}(s)`}
            />
            <p className="text-[11px] text-muted-foreground mt-1">
              Pick <span className="font-medium">one</span> person and everything goes to them. Pick{' '}
              <span className="font-medium">several</span> and the {L.noun}s are spread evenly (round-robin) — no one gets dumped on.
            </p>
          </div>

          {split.length > 0 && (
            <div className="rounded-lg border border-gold/30 bg-gold/8 px-3 py-2.5 text-[12px] space-y-1">
              <p className="font-medium text-foreground">Preview · {count} {L.noun}s → {split.length} {split.length === 1 ? 'person' : 'people'}</p>
              {split.map(s => (
                <div key={s.label} className="flex justify-between text-muted-foreground">
                  <span className="truncate">{s.label}</span><span className="tabular-nums">{s.share}</span>
                </div>
              ))}
            </div>
          )}

          <div>
            <label className="text-[12px] font-medium text-foreground mb-1 block">Reason <span className="text-muted-foreground font-normal">(optional)</span></label>
            <Textarea rows={2} value={reason} onChange={e => setReason(e.target.value)} placeholder="Why are these being reassigned?" />
          </div>
        </div>

        <div className="flex items-center justify-end gap-2 px-5 py-4 border-t">
          <Button variant="outline" size="sm" onClick={close} disabled={submitting}>Cancel</Button>
          <Button size="sm" onClick={submit} disabled={submitting || !targets.length || !count} className="gap-1.5">
            {submitting ? <Loader2 className="h-3.5 w-3.5 animate-spin" /> : <Send className="h-3.5 w-3.5" />}
            Reassign {count} {L.noun}{count === 1 ? '' : 's'}
          </Button>
        </div>
      </div>
    </div>
  )
}
