import { useState } from 'react'
import { X, Loader2, Check } from 'lucide-react'
import { Button } from '@/components/ui/button'
import { Label } from '@/components/ui/label'
import { Textarea } from '@/components/ui/textarea'
import { AttachmentDropzone } from '@/components/ui/attachment-dropzone'
import { useBodyScrollLock } from '@/hooks/useBodyScrollLock'
import { useDarkMode } from '@/hooks/useDarkMode'

// Asks for completion remarks (required) and optional attachments before
// completing a task. Shared by the Task Details page and the ticket task view.
export function CompleteTaskModal({ taskTitle, submitting, onConfirm, onClose, title = 'Complete task', submitLabel = 'Mark Complete', remarksLabel = 'Completion remarks' }: {
  taskTitle: string
  requiresApproval?: boolean
  submitting: boolean
  onConfirm: (remarks: string, files: File[]) => void
  onClose: () => void
  // Reused for "Resubmit" on a rejected task — override the copy.
  title?: string
  submitLabel?: string
  remarksLabel?: string
}) {
  const isDark = useDarkMode()
  useBodyScrollLock(true)
  const [remarks, setRemarks] = useState('')
  const [files, setFiles] = useState<File[]>([])
  return (
    <div className="fixed inset-0 z-[70] flex items-center justify-center" style={{ background: 'rgba(0,0,0,0.5)' }} onClick={onClose}>
      <div className="bg-card rounded-xl w-full max-w-[480px] overflow-hidden shadow-2xl" onClick={e => e.stopPropagation()}>
        <div className="flex items-center justify-between px-5 py-3.5" style={{ background: '#0F2B5B' }}>
          <div>
            <p className="text-[15px] font-semibold text-white">{title}</p>
            <p className="text-[11px] text-white/50 truncate max-w-[380px]">{taskTitle}</p>
          </div>
          <button onClick={onClose} className="rounded-md p-1.5 text-white/70 hover:text-white hover:bg-white/10 transition-colors cursor-pointer"><X className="h-4 w-4" /></button>
        </div>
        <div className="p-5 space-y-3.5" style={{ background: isDark ? 'var(--color-card)' : '#FAFBFC' }}>
          <div>
            <Label required>{remarksLabel}</Label>
            <Textarea value={remarks} onChange={e => setRemarks(e.target.value)} rows={3} maxLength={1000}
              placeholder="What was done? (recorded on the ticket)" />
          </div>
          <div>
            <Label>Attachment (optional)</Label>
            <AttachmentDropzone files={files} onFilesChange={setFiles} compact />
          </div>
        </div>
        <div className="flex justify-end gap-2 px-5 py-3 border-t" style={{ borderColor: isDark ? 'rgba(255,255,255,0.06)' : '#E2E8F0' }}>
          <Button variant="outline" size="sm" onClick={onClose}>Cancel</Button>
          <Button size="sm" disabled={!remarks.trim() || submitting} onClick={() => onConfirm(remarks.trim(), files)}
            className="gap-1.5" style={{ background: 'linear-gradient(135deg, #B8962E 0%, #D4AF5A 100%)', color: '#0C1524' }}>
            {submitting ? <Loader2 className="h-3.5 w-3.5 animate-spin" /> : <Check className="h-3.5 w-3.5" />} {submitLabel}
          </Button>
        </div>
      </div>
    </div>
  )
}
