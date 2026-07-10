import { useState, useRef, useCallback, type DragEvent } from 'react'
import { X, UploadCloud, Download, FileSpreadsheet, CheckCircle2, AlertTriangle, Loader2, FileWarning } from 'lucide-react'
import { Button } from '@/components/ui/button'
import { api } from '@/services/api'
import { useToast } from '@/components/ui/toast'
import { useBodyScrollLock } from '@/hooks/useBodyScrollLock'

// Columns the CSV must carry (Title + full taxonomy path). Description + RequesterEmail optional.
const REQUIRED = ['BusinessUnit', 'Section', 'Category', 'SubCategory', 'Item', 'Title']
const COLUMNS = ['BusinessUnit', 'Section', 'Category', 'SubCategory', 'Item', 'Title', 'Description', 'RequesterEmail']
const norm = (s: string) => s.toLowerCase().replace(/[\s_-]/g, '')

interface ParsedRow {
  businessUnit: string; section: string; category: string; subCategory: string
  item: string; title: string; description: string; requesterEmail: string
}
interface RowResult {
  row: number; businessUnit?: string; section?: string; category?: string; subCategory?: string
  item?: string; title?: string; description?: string; requesterEmail?: string
  success: boolean; workOrderId?: number; reason?: string
}

// Minimal RFC-4180-ish CSV parser: handles quoted fields, embedded commas/newlines, "" escapes.
function parseCsv(text: string): string[][] {
  const rows: string[][] = []
  let row: string[] = [], field = '', inQuotes = false
  const s = text.replace(/^﻿/, '') // strip BOM
  for (let i = 0; i < s.length; i++) {
    const c = s[i]
    if (inQuotes) {
      if (c === '"') { if (s[i + 1] === '"') { field += '"'; i++ } else inQuotes = false }
      else field += c
    } else if (c === '"') inQuotes = true
    else if (c === ',') { row.push(field); field = '' }
    else if (c === '\n') { row.push(field); rows.push(row); row = []; field = '' }
    else if (c === '\r') { /* skip, \n handles the break */ }
    else field += c
  }
  if (field.length > 0 || row.length > 0) { row.push(field); rows.push(row) }
  return rows.filter(r => r.some(c => c.trim() !== '')) // drop blank lines
}

const csvEscape = (v: unknown) => `"${String(v ?? '').replace(/"/g, '""')}"`
function downloadCsv(filename: string, headers: string[], rows: (string | number | undefined)[][]) {
  const csv = '﻿' + [headers.map(csvEscape).join(','), ...rows.map(r => r.map(csvEscape).join(','))].join('\r\n')
  const url = URL.createObjectURL(new Blob([csv], { type: 'text/csv;charset=utf-8' }))
  const a = document.createElement('a'); a.href = url; a.download = filename; a.click(); URL.revokeObjectURL(url)
}

export function BulkCreateModal({ open, onClose, onDone }: { open: boolean; onClose: () => void; onDone: () => void }) {
  useBodyScrollLock(open)
  const toast = useToast()
  const fileInput = useRef<HTMLInputElement>(null)
  const [fileName, setFileName] = useState('')
  const [rows, setRows] = useState<ParsedRow[]>([])
  const [parseError, setParseError] = useState('')
  const [dragOver, setDragOver] = useState(false)
  const [submitting, setSubmitting] = useState(false)
  const [results, setResults] = useState<RowResult[] | null>(null)

  const reset = () => { setFileName(''); setRows([]); setParseError(''); setResults(null); if (fileInput.current) fileInput.current.value = '' }
  const close = () => { reset(); onClose() }

  const handleFile = useCallback((file: File) => {
    setParseError(''); setResults([]); setResults(null); setRows([])
    if (!file.name.toLowerCase().endsWith('.csv')) { setParseError('Please upload a .csv file.'); return }
    setFileName(file.name)
    const reader = new FileReader()
    reader.onload = () => {
      try {
        const grid = parseCsv(String(reader.result || ''))
        if (grid.length < 2) { setParseError('The file has no data rows (needs a header row + at least one ticket).'); return }
        const header = grid[0].map(h => norm(h))
        const idx: Record<string, number> = {}
        for (const col of COLUMNS) idx[col] = header.indexOf(norm(col))
        const missing = REQUIRED.filter(c => idx[c] === -1)
        if (missing.length) { setParseError(`Missing required column(s): ${missing.join(', ')}. Download the template for the exact format.`); return }
        const parsed: ParsedRow[] = grid.slice(1).map(r => ({
          businessUnit: (r[idx.BusinessUnit] || '').trim(),
          section: (r[idx.Section] || '').trim(),
          category: (r[idx.Category] || '').trim(),
          subCategory: (r[idx.SubCategory] || '').trim(),
          item: (r[idx.Item] || '').trim(),
          title: (r[idx.Title] || '').trim(),
          description: (idx.Description >= 0 ? r[idx.Description] || '' : '').trim(),
          requesterEmail: (idx.RequesterEmail >= 0 ? r[idx.RequesterEmail] || '' : '').trim(),
        }))
        setRows(parsed)
      } catch { setParseError('Could not parse the CSV file. Check the format and try again.') }
    }
    reader.readAsText(file)
  }, [])

  const onDrop = (e: DragEvent<HTMLDivElement>) => { e.preventDefault(); setDragOver(false); const f = e.dataTransfer.files?.[0]; if (f) handleFile(f) }

  const downloadTemplate = () => {
    // Example rows use real, valid values so a first import works as-is; replace them with your data.
    downloadCsv('bulk-ticket-template.csv', COLUMNS, [
      ['Al Maha', 'AR', 'Allocating and Clearing', 'Allocating and Clearing', 'Allocating and Clearing', 'Example ticket 1', 'Optional description', ''],
      ['Al Maha', 'AR', 'Collection', 'Collection', 'Collection', 'Example ticket 2', '', 'requester@ali-sons.com'],
    ])
  }

  const downloadAllowedValues = async () => {
    try {
      const res = await api.get<{ data: { businessUnit: string; section: string; category: string; subCategory: string; item: string }[] }>('/workorders/bulk-create/allowed-values')
      const list = (res as any).data || res
      if (!Array.isArray(list) || !list.length) { toast.error('No allowed values found.'); return }
      downloadCsv('bulk-ticket-allowed-values.csv', ['BusinessUnit', 'Section', 'Category', 'SubCategory', 'Item'],
        list.map(v => [v.businessUnit, v.section, v.category, v.subCategory, v.item]))
    } catch { toast.error('Failed to fetch allowed values.') }
  }

  const submit = async () => {
    if (!rows.length) return
    setSubmitting(true); setResults(null)
    try {
      const res = await api.post<{ data: { total: number; created: number; failed: number; results: RowResult[] } }>('/workorders/bulk-create', {
        rows: rows.map(r => ({
          businessUnit: r.businessUnit, section: r.section, category: r.category, subCategory: r.subCategory,
          item: r.item, title: r.title, description: r.description || null, requesterEmail: r.requesterEmail || null,
        })),
      })
      const data = (res as any).data || res
      setResults(data.results || [])
      if (data.created > 0) { toast.success(`${data.created} ticket${data.created !== 1 ? 's' : ''} created`); onDone() }
      if (data.failed > 0) toast.error(`${data.failed} row${data.failed !== 1 ? 's' : ''} failed — download error.csv for reasons`)
    } catch (e) {
      toast.error(e instanceof Error ? e.message : 'Bulk create failed')
    } finally { setSubmitting(false) }
  }

  const downloadErrors = () => {
    const failed = (results || []).filter(r => !r.success)
    downloadCsv('bulk-ticket-errors.csv',
      ['Row', ...COLUMNS, 'Reason'],
      failed.map(r => [r.row, r.businessUnit, r.section, r.category, r.subCategory, r.item, r.title, r.description, r.requesterEmail, r.reason]))
  }

  if (!open) return null
  const created = results?.filter(r => r.success).length ?? 0
  const failed = results?.filter(r => !r.success).length ?? 0

  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/50 p-4" onMouseDown={close}>
      <div className="bg-card border border-border rounded-xl shadow-xl w-full max-w-2xl max-h-[90vh] flex flex-col" onMouseDown={e => e.stopPropagation()}>
        {/* Header */}
        <div className="flex items-center justify-between px-5 py-3.5 rounded-t-xl bg-slate-800 dark:bg-slate-900">
          <div className="flex items-center gap-2 text-white">
            <FileSpreadsheet className="h-4 w-4" />
            <span className="text-[15px] font-semibold">Bulk Create Tickets</span>
          </div>
          <button onClick={close} className="text-white/70 hover:text-white transition-colors cursor-pointer"><X className="h-4 w-4" /></button>
        </div>

        {/* Body */}
        <div className="flex-1 overflow-y-auto p-5 space-y-4">
          {/* Step 1: templates */}
          <div className="rounded-lg border border-border p-3 space-y-2">
            <p className="text-[12px] font-medium text-foreground">1 · Get the format</p>
            <p className="text-[11px] text-muted-foreground">Fill one ticket per row. Business Unit, Section (AP/AR/BRS/FA), Category, Sub-Category, Item and Title are required. Requester Email is optional (defaults to you). Any value not in the allowed list will be reported in an error file.</p>
            <div className="flex flex-wrap gap-2">
              <Button variant="outline" size="sm" onClick={downloadTemplate} className="gap-1.5"><Download className="h-3.5 w-3.5" /> Download Template</Button>
              <Button variant="outline" size="sm" onClick={downloadAllowedValues} className="gap-1.5"><Download className="h-3.5 w-3.5" /> Download Allowed Values</Button>
            </div>
          </div>

          {/* Step 2: drop file */}
          <div className="space-y-2">
            <p className="text-[12px] font-medium text-foreground">2 · Upload your CSV</p>
            <div
              onDragOver={e => { e.preventDefault(); setDragOver(true) }}
              onDragLeave={() => setDragOver(false)}
              onDrop={onDrop}
              onClick={() => fileInput.current?.click()}
              className={cnDrop(dragOver)}
            >
              <input ref={fileInput} type="file" accept=".csv,text/csv" className="hidden" onChange={e => { const f = e.target.files?.[0]; if (f) handleFile(f) }} />
              <UploadCloud className="h-7 w-7 text-muted-foreground/60 mb-1.5" />
              <p className="text-[12px] text-foreground">{fileName || 'Drop your .csv here, or click to browse'}</p>
              {rows.length > 0 && <p className="text-[11px] text-emerald-600 dark:text-emerald-400 mt-1">{rows.length} row{rows.length !== 1 ? 's' : ''} ready to import</p>}
            </div>
            {parseError && (
              <div className="flex items-start gap-2 rounded-lg p-2.5 text-[11px] bg-destructive/10 text-destructive">
                <AlertTriangle className="h-3.5 w-3.5 shrink-0 mt-0.5" /> <span>{parseError}</span>
              </div>
            )}
          </div>

          {/* Results */}
          {results && (
            <div className="rounded-lg border border-border p-3 space-y-2">
              <div className="flex items-center gap-4 text-[13px]">
                <span className="flex items-center gap-1.5 text-emerald-600 dark:text-emerald-400"><CheckCircle2 className="h-4 w-4" /> {created} created</span>
                <span className="flex items-center gap-1.5 text-destructive"><AlertTriangle className="h-4 w-4" /> {failed} failed</span>
              </div>
              {failed > 0 && (
                <>
                  <div className="max-h-40 overflow-y-auto rounded border border-border">
                    <table className="w-full text-[11px]">
                      <thead className="sticky top-0 bg-muted"><tr><th className="text-left px-2 py-1 font-semibold">Row</th><th className="text-left px-2 py-1 font-semibold">Title</th><th className="text-left px-2 py-1 font-semibold">Reason</th></tr></thead>
                      <tbody>
                        {results.filter(r => !r.success).map(r => (
                          <tr key={r.row} className="border-t border-border"><td className="px-2 py-1 tabular-nums text-muted-foreground">{r.row}</td><td className="px-2 py-1 text-foreground">{r.title || '—'}</td><td className="px-2 py-1 text-destructive">{r.reason}</td></tr>
                        ))}
                      </tbody>
                    </table>
                  </div>
                  <Button variant="outline" size="sm" onClick={downloadErrors} className="gap-1.5"><FileWarning className="h-3.5 w-3.5" /> Download error.csv</Button>
                </>
              )}
            </div>
          )}
        </div>

        {/* Footer */}
        <div className="flex items-center justify-end gap-2 px-5 py-3 border-t border-border">
          <Button variant="outline" size="sm" onClick={close}>{results ? 'Close' : 'Cancel'}</Button>
          <Button size="sm" onClick={submit} disabled={!rows.length || submitting} className="gap-1.5">
            {submitting ? <><Loader2 className="h-3.5 w-3.5 animate-spin" /> Creating…</> : <>Create {rows.length || ''} Ticket{rows.length !== 1 ? 's' : ''}</>}
          </Button>
        </div>
      </div>
    </div>
  )
}

function cnDrop(dragOver: boolean) {
  return `flex flex-col items-center justify-center text-center rounded-lg border-2 border-dashed py-8 px-4 cursor-pointer transition-colors ${dragOver ? 'border-gold bg-gold/5' : 'border-border hover:border-muted-foreground/40'}`
}
