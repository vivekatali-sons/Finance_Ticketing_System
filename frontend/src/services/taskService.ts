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
  assignedToEmail?: string
  createdByUserId: number
  createdByName?: string
  status: 'Pending' | 'In Progress' | 'Completed' | 'Cancelled'
  dueDate?: string
  slaText?: string
  createdDate: string
  modifiedDate?: string
  completedDate?: string
  isOverdue: boolean
}

export interface CreateTaskRequest {
  parentWorkOrderId: number
  title: string
  description?: string
  categoryId?: number
  subCategoryId?: number
  itemId?: number
  assignedToUserId: number
  dueDate?: string
}

export const taskService = {
  create: (body: CreateTaskRequest) => api.post<ApiResponse<number>>('/tasks', body),
  getById: (id: number) => api.get<ApiResponse<FinanceTask>>(`/tasks/${id}`),
  listByTicket: (workOrderId: number) => api.get<ApiResponse<FinanceTask[]>>(`/tasks/by-ticket/${workOrderId}`),
  mine: (status?: string) => api.get<ApiResponse<FinanceTask[]>>(`/tasks/mine${status ? `?status=${status}` : ''}`),
  createdByMe: (status?: string) => api.get<ApiResponse<FinanceTask[]>>(`/tasks/created-by-me${status ? `?status=${status}` : ''}`),
  updateStatus: (id: number, status: string) =>
    api.post<ApiResponse<boolean>>(`/tasks/${id}/status`, { status }),
  uploadAttachments: (id: number, files: File[]) => {
    const fd = new FormData()
    files.forEach(f => fd.append('files', f))
    return api.postForm<ApiResponse<boolean>>(`/tasks/${id}/attachments`, fd)
  },
}
