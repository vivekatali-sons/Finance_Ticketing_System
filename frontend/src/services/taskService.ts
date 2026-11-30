import { api } from './api'
import type { ApiResponse } from '@/types'

export interface FinanceTask {
  taskId: number
  parentWorkOrderId: number
  parentTicketTitle?: string
  title: string
  description?: string
  categoryId?: number
  categoryName?: string
  subCategoryId?: number
  subCategoryName?: string
  itemId?: number
  itemName?: string
  assignedToUserId: number
  assignedToName?: string
  assignedToRole?: string | null
  assignedToEmail?: string
  createdByUserId: number
  createdByName?: string
  status: 'Pending' | 'In Progress' | 'On Hold' | 'Awaiting Approval' | 'Completed' | 'Cancelled'
  dueDate?: string
  slaText?: string
  createdDate: string
  modifiedDate?: string
  completedDate?: string
  isOverdue: boolean
  businessUnitName?: string | null
  buCode?: string | null
  sectionName?: string | null
  sectionCode?: string | null
  isMandatory?: boolean
  requiresApproval?: boolean
  approvalStatus?: 'Pending' | 'Approved' | 'Rejected' | null
  approverUserId?: number | null
  approverName?: string | null
  approverRole?: string | null
  approvalRemarks?: string | null
  approvalDate?: string | null
  completionRemarks?: string | null
  wasReworked?: boolean
  reworkCount?: number
}

export interface AssignableUser {
  userId: number
  fullName: string
  email?: string
}

// Result of an admin bulk reassign (tasks / tickets / approvals).
export interface BulkReassignResult {
  total: number
  reassigned: number
  failed: number
  failedIds: number[]
}

// A predefined task offered for one-click add (optional tasks for a node).
export interface PredefinedTaskOption {
  predefinedTaskId: number
  taskName: string
  isMandatory: boolean
  slaText?: string
  slaDays: number
  priority?: string
  attachmentsHint?: string
}

export interface FinanceTaskAttachment {
  attachmentId: number
  taskId: number
  fileName: string
  storedFileName: string
  uploadedByName?: string | null
  uploadedDate: string
  // 'Completion' (assignee evidence) or 'Approval' (approver's signed copy).
  attachmentType?: string | null
}

export interface FinanceTaskListResponse {
  items: FinanceTask[]
  totalCount: number
  page: number
  pageSize: number
  totalPages: number
}

export interface TaskListParams {
  status?: string          // CSV, multi-select
  search?: string
  assigneeUserIds?: string // CSV of ids
  buIds?: string           // CSV of ids
  sectionIds?: string      // CSV of ids
  categoryNames?: string   // unit-separator joined (names can contain commas)
  subCategoryNames?: string
  page?: number
  pageSize?: number
}
export interface TaskReportParams extends TaskListParams {
  assigneeUserId?: number
  createdDateFrom?: string
  createdDateTo?: string
  categoryNames?: string
  subCategoryNames?: string
}
export interface ApprovalHistoryParams extends TaskListParams {
  approverUserId?: number
  decision?: string
  createdDateFrom?: string
  createdDateTo?: string
}

export interface CreateTaskRequest {
  parentWorkOrderId: number
  title: string
  description?: string
  categoryId?: number
  subCategoryId?: number
  itemId?: number
  financeTaxonomyId?: number
  // Optional: omit to auto-assign (round-robin from the item's pool).
  assignedToUserId?: number
  dueDate?: string
  requiresApproval?: boolean
}

function taskListQuery(p: TaskListParams): string {
  const q = new URLSearchParams()
  if (p.status) q.append('status', p.status)
  if (p.search) q.append('search', p.search)
  if (p.assigneeUserIds) q.append('assigneeUserIds', p.assigneeUserIds)
  if (p.buIds) q.append('buIds', p.buIds)
  if (p.sectionIds) q.append('sectionIds', p.sectionIds)
  if (p.categoryNames) q.append('categoryNames', p.categoryNames)
  if (p.subCategoryNames) q.append('subCategoryNames', p.subCategoryNames)
  q.append('page', String(p.page ?? 1))
  q.append('pageSize', String(p.pageSize ?? 20))
  return q.toString()
}

export const taskService = {
  create: (body: CreateTaskRequest) => api.post<ApiResponse<number>>('/tasks', body),
  getById: (id: number) => api.get<ApiResponse<FinanceTask>>(`/tasks/${id}`),
  listByTicket: (workOrderId: number) => api.get<ApiResponse<FinanceTask[]>>(`/tasks/by-ticket/${workOrderId}`),
  mine: (params: TaskListParams = {}) => api.get<ApiResponse<FinanceTaskListResponse>>(`/tasks/mine?${taskListQuery(params)}`),
  createdByMe: (params: TaskListParams = {}) => api.get<ApiResponse<FinanceTaskListResponse>>(`/tasks/created-by-me?${taskListQuery(params)}`),
  report: (params: TaskReportParams = {}) => {
    const q = new URLSearchParams()
    if (params.assigneeUserId) q.append('assigneeUserId', String(params.assigneeUserId))
    if (params.status) q.append('status', params.status)
    if (params.search) q.append('search', params.search)
    if (params.createdDateFrom) q.append('createdDateFrom', params.createdDateFrom)
    if (params.createdDateTo) q.append('createdDateTo', params.createdDateTo)
    if (params.categoryNames) q.append('categoryNames', params.categoryNames)
    if (params.subCategoryNames) q.append('subCategoryNames', params.subCategoryNames)
    q.append('page', String(params.page ?? 1))
    q.append('pageSize', String(params.pageSize ?? 50))
    return api.get<ApiResponse<FinanceTaskListResponse>>(`/tasks/report?${q.toString()}`)
  },
  approvalHistory: (params: ApprovalHistoryParams = {}) => {
    const q = new URLSearchParams()
    if (params.approverUserId) q.append('approverUserId', String(params.approverUserId))
    if (params.decision) q.append('decision', params.decision)
    if (params.search) q.append('search', params.search)
    if (params.createdDateFrom) q.append('createdDateFrom', params.createdDateFrom)
    if (params.createdDateTo) q.append('createdDateTo', params.createdDateTo)
    q.append('page', String(params.page ?? 1))
    q.append('pageSize', String(params.pageSize ?? 50))
    return api.get<ApiResponse<FinanceTaskListResponse>>(`/tasks/approvals/history?${q.toString()}`)
  },
  updateStatus: (id: number, status: string, reason?: string) =>
    api.post<ApiResponse<boolean>>(`/tasks/${id}/status`, { status, reason }),
  complete: (id: number, remarks?: string) => api.post<ApiResponse<boolean>>(`/tasks/${id}/complete`, { remarks }),
  // Approving requires the signed/approved document (sent as multipart). Reject does not.
  approve: (id: number, approved: boolean, remarks?: string, signedDocument?: File) => {
    const fd = new FormData()
    fd.append('approved', String(approved))
    if (remarks) fd.append('remarks', remarks)
    if (signedDocument) fd.append('signedDocument', signedDocument)
    return api.postForm<ApiResponse<boolean>>(`/tasks/${id}/approve`, fd)
  },
  pendingApproval: () => api.get<ApiResponse<FinanceTask[]>>('/tasks/pending-approval'),

  // --- ADMIN-only: org-wide views + bulk reassign ---
  all: (params: TaskListParams = {}) => api.get<ApiResponse<FinanceTaskListResponse>>(`/tasks/all?${taskListQuery(params)}`),
  pendingApprovalAll: () => api.get<ApiResponse<FinanceTask[]>>('/tasks/pending-approval-all'),
  // targetUserIds: one => all selected go to them; several => spread round-robin server-side.
  reassignBulk: (taskIds: number[], targetUserIds: number[], reason?: string) =>
    api.post<ApiResponse<BulkReassignResult>>('/tasks/reassign-bulk', { taskIds, targetUserIds, reason }),
  predefinedOptions: (workOrderId: number) =>
    api.get<ApiResponse<PredefinedTaskOption[]>>(`/tasks/predefined-options/${workOrderId}`),
  // Every task configured for the ticket's item (Add Task modal dropdown).
  predefinedAll: (workOrderId: number) =>
    api.get<ApiResponse<PredefinedTaskOption[]>>(`/tasks/predefined-all/${workOrderId}`),
  addPredefined: (predefinedTaskId: number, workOrderId: number, remarks?: string) =>
    api.post<ApiResponse<number>>(`/tasks/predefined/${predefinedTaskId}/add?workOrderId=${workOrderId}`, { remarks: remarks?.trim() || undefined }),
  assignableUsers: () => api.get<ApiResponse<AssignableUser[]>>('/tasks/assignable-users'),
  reassign: (id: number, assignedToUserId: number, reason?: string) =>
    api.post<ApiResponse<boolean>>(`/tasks/${id}/reassign`, { assignedToUserId, reason }),
  cancel: (id: number, reason?: string) =>
    api.post<ApiResponse<boolean>>(`/tasks/${id}/cancel`, { reason }),
  attachments: (id: number) => api.get<ApiResponse<FinanceTaskAttachment[]>>(`/tasks/${id}/attachments`),
  uploadAttachments: (id: number, files: File[]) => {
    const fd = new FormData()
    files.forEach(f => fd.append('files', f))
    return api.postForm<ApiResponse<boolean>>(`/tasks/${id}/attachments`, fd)
  },
}
