import { api } from '@/services/api'
import type { ApiResponse } from '@/types'
import type { BulkReassignResult } from '@/services/taskService'

// Ticket-level "Send for Approval" item awaiting a decision. `approverName` is who the
// approval is currently PENDING ON (surfaced as a column in the admin All Approvals view).
export interface PendingTicketApproval {
  approvalId: number
  workOrderId: number
  ticketTitle?: string
  sequence?: number
  approverName?: string
  approverEmail?: string
  createdOn?: string
  requesterName?: string
  categoryName?: string
  dueDate?: string
  assignedToName?: string  // the ticket's technician | admin "All Approvals"
}

// An approval selected for bulk approver-reassign. Task approvals carry the TaskId,
// ticket approvals carry the ApprovalId — the server routes each to the right SP.
export interface ApprovalBulkItem {
  kind: 'task' | 'ticket'
  id: number
}

export const approvalService = {
  pending: () => api.get<ApiResponse<PendingTicketApproval[]>>('/approvals/pending'),
  // ADMIN: every pending ticket approval, regardless of approver.
  pendingAll: () => api.get<ApiResponse<PendingTicketApproval[]>>('/approvals/pending-all'),
  updateStatus: (approvalId: number, status: string, comments?: string) =>
    api.post<ApiResponse<unknown>>(`/approvals/${approvalId}/status`, { status, comments }),
  // ADMIN: reassign who the approval is pending on. One target => all; several => round-robin.
  reassignApproverBulk: (items: ApprovalBulkItem[], targetUserIds: number[], reason?: string) =>
    api.post<ApiResponse<BulkReassignResult>>('/approvals/reassign-bulk', { items, targetUserIds, reason }),
}
