import { useState, useEffect } from 'react'
import { X, Loader2, ThumbsUp, ThumbsDown, Paperclip } from 'lucide-react'
import { Button } from '@/components/ui/button'
import { Label } from '@/components/ui/label'
import { Textarea } from '@/components/ui/textarea'
import { useBodyScrollLock } from '@/hooks/useBodyScrollLock'
import { useDarkMode } from '@/hooks/useDarkMode'
import { taskService } from '@/services/taskService'
import type { FinanceTaskAttachment } from '@/services/taskService'
import { downloadAuthenticated } from '@/services/api'
import { cn } from '@/lib/utils'

// Shared approve/reject decision dialog. Remarks are OPTIONAL when approving
// and REQUIRED when rejecting (the reason is recorded on the ticket audit and
// sent back to the assignee). Used by My Approvals and the ticket task view.
// The approver also sees the assignee's completion remarks AND any attachments
// the assignee uploaded, so they can review the evidence before deciding.
export function ApproveDecisionModal({ mode, taskId, taskTitle, completionRemarks, submitting, onConfirm, onClose }: {
  mode: 'approve' | 'reject'
  taskId?: number
  taskTitle: string
  completionRemarks?: string | null
  submitting: boolean
  onConfirm: (remarks: string, signedDocument?: File) => void
  onClose: () => void
}) {
  const isDark = useDarkMode()
  useBodyScrollLock(true)
  const [remarks, setRemarks] = useState('')
  const [signedDoc, setSignedDoc] = useState<File | null>(null)
  const isReject = mode === 'reject'
  // Approving REQUIRES the signed/approved document; rejecting requires a reason.
  const canSubmit = isReject ? remarks.trim().length > 0 : signedDoc != null

  // Load the task's attachments so the approver can review them before deciding.
  const [attachments, setAttachments] = useState<FinanceTaskAttachment[]>([])
  const [attLoading, setAttLoading] = useState(false)
  useEffect(() => {
    if (!taskId) { setAttachments([]); return }
    let alive = true
    setAttLoading(true)
    taskService.attachments(taskId)
      .then(r => { if (alive) setAttachments(r.data || []) })
      .catch(() => { if (alive) setAttachments([]) })
      .finally(() => { if (alive) setAttLoading(false) })
    return () => { alive = false }
  }, [taskId])

  return (
    <div className="fixed inset-0 z-[80] flex items-center justify-center" style={{ background: 'rgba(0,0,0,0.5)' }} onClick={onClose}>
      <div className="bg-card rounded-xl w-full max-w-[480px] overflow-hidden shadow-2xl" onClick={e => e.stopPropagation()}>
        <div className="flex items-center justify-between px-5 py-3.5" style={{ background: '#0F2B5B' }}>
          <div>
            <p className="text-[15px] font-semibold text-white">{isReject ? 'Reject task' : 'Approve task'}</p>
            <p className="text-[11px] text-white/50 truncate max-w-[380px]">{taskTitle}</p>
          </div>
          <button onClick={onClose} className="rounded-md p-1.5 text-white/70 hover:text-white hover:bg-white/10 transition-colors cursor-pointer"><X className="h-4 w-4" /></button>
        </div>

        <div className="p-5 space-y-3.5" style={{ background: isDark ? 'var(--color-card)' : '#FAFBFC' }}>
          {completionRemarks && (
            <div className="rounded-lg border p-3" style={{ borderColor: isDark ? 'rgba(255,255,255,0.08)' : '#E2E8F0', background: isDark ? 'rgba(255,255,255,0.02)' : '#fff' }}>
              <p className="text-[10px] uppercase tracking-wider text-muted-foreground mb-1">Completion remarks</p>
              <p className="text-[12.5px] text-foreground leading-relaxed">{completionRemarks}</p>
            </div>
          )}

          {/* Attachments uploaded by the assignee — shown so the approver can review the evidence. */}
          {(attLoading || attachments.length > 0) && (
            <div className="rounded-lg border p-3" style={{ borderColor: isDark ? 'rgba(255,255,255,0.08)' : '#E2E8F0', background: isDark ? 'rgba(255,255,255,0.02)' : '#fff' }}>
              <p className="text-[10px] uppercase tracking-wider text-muted-foreground mb-1.5 flex items-center gap-1">
                <Paperclip className="h-3 w-3" /> Attachments {attachments.length > 0 && `(${attachments.length})`}
              </p>
              {attLoading ? (
                <p className="text-[12px] text-muted-foreground flex items-center gap-1.5"><Loader2 className="h-3.5 w-3.5 animate-spin" /> Loading attachments...</p>
              ) : (
                <div className="space-y-1">
                  {attachments.map(a => (
                    <button key={a.attachmentId} type="button"
                      onClick={() => downloadAuthenticated(`/tasks/attachments/download?stored=${encodeURIComponent(a.storedFileName)}&name=${encodeURIComponent(a.fileName)}`, a.fileName)}
                      className="w-full flex items-center gap-2 rounded-md border px-2.5 py-1.5 text-left transition-colors hover:bg-accent/30 cursor-pointer"
                      style={{ borderColor: isDark ? 'rgba(255,255,255,0.08)' : '#E2E8F0' }}>
                      <Paperclip className="h-3.5 w-3.5 shrink-0 text-muted-foreground" />
                      <span className="text-[12.5px] text-foreground truncate flex-1">{a.fileName}</span>
                      <span className="text-[9.5px] uppercase tracking-wider shrink-0 rounded px-1.5 py-0.5"
                        style={a.attachmentType === 'Approval'
                          ? { background: 'rgba(22,163,74,0.12)', color: '#16A34A' }
                          : { background: isDark ? 'rgba(255,255,255,0.06)' : '#EEF2F7', color: 'var(--color-muted-foreground)' }}>
                        {a.attachmentType === 'Approval' ? 'Signed copy' : 'Completion'}
                      </span>
                      <span className="text-[10.5px] text-info shrink-0">Download</span>
                    </button>
                  ))}
                </div>
              )}
            </div>
          )}

          {!isReject && (
            <div>
              <Label required>Signed approval document</Label>
              <label className="mt-1 flex items-center gap-2 rounded-lg border border-dashed px-3 py-2.5 cursor-pointer hover:bg-accent/20 transition-colors" style={{ borderColor: signedDoc ? 'var(--color-success, #16A34A)' : (isDark ? 'rgba(255,255,255,0.15)' : '#CBD5E1') }}>
                <Paperclip className="h-4 w-4 shrink-0 text-muted-foreground" />
                <span className={cn('text-[12.5px] truncate flex-1', signedDoc ? 'text-foreground font-medium' : 'text-muted-foreground')}>
                  {signedDoc ? signedDoc.name : 'Choose the signed / approved file...'}
                </span>
                <input type="file" hidden onChange={e => setSignedDoc(e.target.files?.[0] ?? null)} />
              </label>
              <p className="mt-1 text-[11px] text-muted-foreground">Required to approve. Up to 300 MB (pdf, doc, xls, images, ...).</p>
            </div>
          )}

          <div>
            <Label required={isReject}>{isReject ? 'Reason for rejection' : 'Remarks (optional)'}</Label>
            <Textarea value={remarks} onChange={e => setRemarks(e.target.value)} rows={3} maxLength={500}
              placeholder={isReject ? 'Why is this being sent back? (shared with the assignee)' : 'Add an optional note (recorded on the ticket)'} />
            {isReject && <p className="mt-1 text-[11px] text-muted-foreground">The task goes back to the assignee for rework.</p>}
          </div>
        </div>

        <div className="flex justify-end gap-2 px-5 py-3 border-t" style={{ borderColor: isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0' }}>
          <Button variant="outline" size="sm" onClick={onClose}>Cancel</Button>
          {isReject ? (
            <Button size="sm" disabled={!canSubmit || submitting} onClick={() => onConfirm(remarks.trim())}
              className="gap-1.5" style={{ background: 'var(--color-destructive, #DC2626)', color: 'white' }}>
              {submitting ? <Loader2 className="h-3.5 w-3.5 animate-spin" /> : <ThumbsDown className="h-3.5 w-3.5" />} Reject
            </Button>
          ) : (
            <Button size="sm" disabled={!canSubmit || submitting} onClick={() => onConfirm(remarks.trim(), signedDoc ?? undefined)}
              className="gap-1.5" style={{ background: 'var(--color-success, #16A34A)', color: 'white' }}>
              {submitting ? <Loader2 className="h-3.5 w-3.5 animate-spin" /> : <ThumbsUp className="h-3.5 w-3.5" />} Approve
            </Button>
          )}
        </div>
      </div>
    </div>
  )
}
