import { api } from './api'
import type { ApiResponse, WorkOrderListRequest, WorkOrderListResponse } from '@/types'
import type { BulkReassignResult } from '@/services/taskService'

// Inbound vendor-email ticket awaiting triage (status 600 'Unassigned', no taxonomy).
export interface UnassignedTicket {
  workOrderId: number
  title?: string
  description?: string
  externalRequesterEmail?: string
  externalRequesterName?: string
  requesterName?: string
  createdTime?: string
  statusId: number
  attachmentCount: number
}
export interface UnassignedKpis {
  totalUnassigned: number
  receivedToday: number
  thisWeek: number
  agedOver3Days: number
  oldestHours: number
}
export interface UnassignedListResponse {
  items: UnassignedTicket[]
  filteredCount: number
  kpis: UnassignedKpis
}
export interface UnassignedListParams {
  page?: number
  pageSize?: number
  searchTerm?: string
  sortBy?: string   // Id | Subject | Requester | CreatedDate
  sortDir?: string  // ASC | DESC
}
export interface TriageResult {
  workOrderId: number
  sectionId: number
  technicianId?: number
  assignedTo?: string
  dueByTime?: string
}
export interface BulkTriageResult {
  total: number
  assigned: number
  failed: number
  assignedTo?: string
  failedIds: number[]
}

// Name filters join on the ASCII unit separator, never a comma: three real people are named
// "Burali, Hande", "D'Mello, Hadly" and "Atta Ur Rehman  (CA, CPA)", and a CSV would shred them
// in the SP's STRING_SPLIT. Id filters keep the comma the SPs already expect.
export const NAME_SEP = '\u001F'   // matches STRING_SPLIT(..., CHAR(31)) in the SPs
const NAME_FILTER_KEYS = new Set(['subCategoryNames', 'createdByNames'])

// Serialize a ticket list/export request to a query string (arrays comma-joined, name
// filters joined with CHAR(31)). Shared by list() and the server-side export so the
// export always matches exactly what the list is showing.
export function buildWorkOrderQuery(params: WorkOrderListRequest): string {
  const query = new URLSearchParams()
  Object.entries(params).forEach(([k, v]) => {
    if (v === undefined || v === null || v === '') return
    if (Array.isArray(v) && v.length === 0) return
    query.append(k, Array.isArray(v) && NAME_FILTER_KEYS.has(k) ? v.join(NAME_SEP) : String(v))
  })
  return query.toString()
}

export const ticketService = {
  list: (params: WorkOrderListRequest) =>
    api.get<ApiResponse<WorkOrderListResponse>>(`/workorders?${buildWorkOrderQuery(params)}`),
  getById: (id: number) => api.get<ApiResponse<Record<string, unknown>>>(`/workorders/${id}`),

  // --- Archive (closed tickets moved to per-year archive tables) ---
  // Same WorkOrderListResponse shape as list(); dueDate carries the CLOSED date.
  listArchive: (params: { year?: number; searchTerm?: string; sectionIds?: string; businessUnitIds?: string; technicianIds?: string; categoryIds?: string; createdDateFrom?: string; createdDateTo?: string; page?: number; pageSize?: number; sortBy?: string; sortDirection?: string } = {}) => {
    const query = new URLSearchParams()
    Object.entries(params).forEach(([k, v]) => {
      if (v !== undefined && v !== null && v !== '') query.append(k, String(v))
    })
    return api.get<ApiResponse<WorkOrderListResponse>>(`/workorders/archive?${query.toString()}`)
  },
  getArchiveYears: () => api.get<ApiResponse<{ year: number; cnt: number }[]>>(`/workorders/archive/years`),

  // --- Unassigned vendor-email triage queue ---
  listUnassigned: (params: UnassignedListParams = {}) => {
    const q = new URLSearchParams()
    Object.entries(params).forEach(([k, v]) => {
      if (v !== undefined && v !== null && v !== '') q.append(k, String(v))
    })
    return api.get<ApiResponse<UnassignedListResponse>>(`/workorders/unassigned?${q.toString()}`)
  },
  // Centralized attachment upload — the SINGLE code path used by Create Ticket, the
  // Add-Resolution modal, and the ticket "+ Add" card. Field name 'files' + the shared
  // api wrapper (which sets the multipart boundary + Bearer token). Throws on failure so
  // every caller can surface the real error instead of silently dropping the file.
  uploadAttachments: (id: number, files: File[] | FileList) => {
    const fd = new FormData()
    Array.from(files).forEach(f => fd.append('files', f))
    return api.postForm<ApiResponse<boolean>>(`/workorders/${id}/attachments`, fd)
  },
  triage: (id: number, financeTaxonomyId: number, businessUnitId?: number) =>
    api.post<ApiResponse<TriageResult>>(`/workorders/${id}/triage`, { financeTaxonomyId, businessUnitId }),
  triageBulk: (workOrderIds: number[], financeTaxonomyId: number, businessUnitId?: number) =>
    api.post<ApiResponse<BulkTriageResult>>(`/workorders/triage-bulk`, { workOrderIds, financeTaxonomyId, businessUnitId }),
  // ADMIN: reassign many tickets to technician(s). One target => all; several => round-robin.
  reassignBulk: (workOrderIds: number[], technicianIds: number[], reason?: string) =>
    api.post<ApiResponse<BulkReassignResult>>(`/workorders/reassign-bulk`, { workOrderIds, technicianIds, reason }),
  editUnassigned: (id: number, body: { title?: string; externalRequesterName?: string; externalRequesterEmail?: string }) =>
    api.post<ApiResponse<boolean>>(`/workorders/${id}/unassigned/edit`, body),
  cancelUnassigned: (id: number, reason?: string) =>
    api.post<ApiResponse<boolean>>(`/workorders/${id}/unassigned/cancel`, { reason }),
}
