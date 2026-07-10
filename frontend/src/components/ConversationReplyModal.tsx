import { useState } from 'react'
import { X, Loader2, Send, Paperclip } from 'lucide-react'
import { Button } from '@/components/ui/button'
import { Input } from '@/components/ui/input'
import { Textarea } from '@/components/ui/textarea'
import { Label } from '@/components/ui/label'
import { EmailTagInput, isValidEmail } from '@/components/ui/email-tag-input'
import { apiUrl } from '@/services/api'
import { useToast } from '@/components/ui/toast'
import { useBodyScrollLock } from '@/hooks/useBodyScrollLock'
import { useDarkMode } from '@/hooks/useDarkMode'

// Compose / reply to a conversation on a work order. Posts to the same
// /conversations/reply endpoint the ticket detail page uses.
export function ConversationReplyModal({ workOrderId, taskId, mode = 'reply', subtitle, defaultTo, defaultSubject, requesterEmail, lockedCc, lockSubject, onSent, onClose }: {
  workOrderId: number
  taskId?: number          // when set, the email puts THIS task On Hold (awaiting reply)
  mode?: 'reply' | 'send'
  subtitle?: string
  defaultTo?: string
  defaultSubject?: string
  requesterEmail?: string
  lockedCc?: string[]      // emails forced + locked in Cc (e.g. requester + technician on a task)
  lockSubject?: boolean    // subject is fixed (threading / audit) and cannot be edited
  onSent: () => void
  onClose: () => void
}) {
  const isDark = useDarkMode()
  const toast = useToast()
  useBodyScrollLock(true)
  // The requester is always kept in the loop: seeded into To and locked there
  // (the chip can't be removed). The backend re-adds them too, as a safety net.
  const req = (requesterEmail || '').trim()
  const lockedTo = req && isValidEmail(req) ? [req] : []
  const [toList, setToList] = useState<string[]>(() => {
    const base = defaultTo ? defaultTo.split(/[\s,;]+/).map(s => s.trim()).filter(Boolean) : []
    if (req && isValidEmail(req) && !base.some(e => e.toLowerCase() === req.toLowerCase())) base.push(req)
    return base
  })
  // Emails forced + locked into Cc (requester + technician when sending from a task).
  const lockedCcArr = [...new Set((lockedCc || []).map(e => e.trim()).filter(e => e && isValidEmail(e)).map(e => e))]
  const [ccList, setCcList] = useState<string[]>(() => [...lockedCcArr])
  // Move a chip dragged in from the OTHER field (To <-> Cc).
  const moveChip = (email: string, from: string, into: 'to' | 'cc') => {
    if (from === into) return
    const drop = (l: string[]) => l.filter(e => e.toLowerCase() !== email.toLowerCase())
    const addUniq = (l: string[]) => l.some(e => e.toLowerCase() === email.toLowerCase()) ? l : [...l, email]
    if (from === 'to') setToList(drop); else if (from === 'cc') setCcList(drop)
    if (into === 'to') setToList(addUniq); else setCcList(addUniq)
  }
  const [subject, setSubject] = useState(defaultSubject || '')
  const [body, setBody] = useState('')
  const [files, setFiles] = useState<File[]>([])
  const [submitting, setSubmitting] = useState(false)

  const validTo = toList.filter(isValidEmail)
  const hasInvalid = [...toList, ...ccList].some(e => !isValidEmail(e))
  const canSend = validTo.length > 0 && !hasInvalid && subject.trim().length > 0 && body.trim().length > 0

  const submit = async () => {
    if (validTo.length === 0) { toast.info('Add at least one valid recipient in To'); return }
    if (hasInvalid) { toast.error('Fix or remove the invalid email address(es)'); return }
    if (!subject.trim() || !body.trim()) { toast.info('Please fill in Subject and Message'); return }
    setSubmitting(true)
    try {
      const fd = new FormData()
      fd.append('workOrderId', String(workOrderId))
      if (taskId) fd.append('taskId', String(taskId))
      fd.append('to', toList.join(','))
      if (ccList.length) fd.append('cc', ccList.join(','))
      fd.append('subject', subject)
      fd.append('body', body)
      files.forEach(f => fd.append('attachments', f))
      const res = await fetch(apiUrl('/conversations/reply'), {
        method: 'POST',
        headers: { Authorization: `Bearer ${localStorage.getItem('token')}` },
        body: fd,
      })
      const data = await res.json()
      if (res.ok && data.success !== false) { toast.success('Reply sent'); onSent(); onClose() }
      else toast.error(data.message || 'Failed to send reply')
    } catch (e) { toast.error(e instanceof Error ? e.message : 'Failed to send reply') }
    finally { setSubmitting(false) }
  }

  return (
    <div className="fixed inset-0 z-[70] flex items-center justify-center" style={{ background: 'rgba(0,0,0,0.5)' }} onClick={onClose}>
      <div className="bg-card rounded-xl w-full max-w-[560px] overflow-hidden shadow-2xl" onClick={e => e.stopPropagation()}>
        <div className="flex items-center justify-between px-5 py-3.5" style={{ background: '#0F2B5B' }}>
          <div>
            <p className="text-[15px] font-semibold text-white">{mode === 'send' ? 'Send Email' : 'Reply'}</p>
            {subtitle && <p className="text-[11px] text-white/50">{subtitle}</p>}
          </div>
          <button onClick={onClose} className="rounded-md p-1.5 text-white/60 hover:text-white hover:bg-white/10 transition-colors cursor-pointer"><X className="h-4 w-4" /></button>
        </div>
        <div className="p-5 space-y-3" style={{ background: isDark ? 'var(--color-card)' : '#FAFBFC', maxHeight: '70vh', overflowY: 'auto' }}>
          <div><Label required>To</Label><EmailTagInput fieldKey="to" values={toList} onChange={setToList} onMoveIn={(email, from) => moveChip(email, from, 'to')} placeholder="name or email…" autoFocus locked={lockedTo} /></div>
          <div><Label>Cc</Label><EmailTagInput fieldKey="cc" values={ccList} onChange={setCcList} onMoveIn={(email, from) => moveChip(email, from, 'cc')} placeholder="optional — drag chips here from To" locked={lockedCcArr} /></div>
          <div>
            <Label required>Subject</Label>
            <Input value={subject} onChange={e => setSubject(e.target.value)} readOnly={lockSubject}
              className={lockSubject ? 'bg-muted/50 text-muted-foreground cursor-not-allowed' : undefined}
              title={lockSubject ? 'Subject is fixed so the thread stays linked and auditable' : undefined} />
          </div>
          <div><Label required>Message</Label><Textarea value={body} onChange={e => setBody(e.target.value)} rows={6} placeholder="Write your reply..." /></div>
          <div>
            <Label>Attachments</Label>
            <label className="flex items-center justify-center gap-2 rounded-lg border border-dashed py-3 cursor-pointer hover:border-gold/40 hover:bg-gold/5 transition-colors">
              <Paperclip className="h-4 w-4 text-muted-foreground/60" />
              <span className="text-[12px] text-muted-foreground">{files.length === 0 ? 'Click to attach files' : `${files.length} file(s) selected`}</span>
              <input type="file" multiple className="hidden" onChange={e => { if (e.target.files) setFiles(prev => [...prev, ...Array.from(e.target.files!)]) }} />
            </label>
            {files.length > 0 && (
              <div className="mt-2 space-y-1">
                {files.map((f, i) => (
                  <div key={i} className="flex items-center gap-2 text-[12px] text-foreground">
                    <span className="flex-1 truncate">{f.name}</span>
                    <button onClick={() => setFiles(p => p.filter((_, j) => j !== i))} className="text-muted-foreground hover:text-destructive cursor-pointer"><X className="h-3 w-3" /></button>
                  </div>
                ))}
              </div>
            )}
          </div>
        </div>
        <div className="flex justify-end gap-2 px-5 py-3 border-t" style={{ borderColor: isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0' }}>
          <Button variant="outline" size="sm" onClick={onClose}>Cancel</Button>
          <Button size="sm" disabled={submitting || !canSend} onClick={submit} className="gap-1.5">
            {submitting ? <Loader2 className="h-3.5 w-3.5 animate-spin" /> : <Send className="h-3.5 w-3.5" />} {mode === 'send' ? 'Send Email' : 'Send reply'}
          </Button>
        </div>
      </div>
    </div>
  )
}
