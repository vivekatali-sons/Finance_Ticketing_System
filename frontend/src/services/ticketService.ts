import { api } from './api'
import type { ApiResponse, WorkOrderListRequest, WorkOrderListResponse } from '@/types'

export const ticketService = {
  list: (params: WorkOrderListRequest) => {
    const query = new URLSearchParams()
    Object.entries(params).forEach(([k, v]) => {
      if (v !== undefined && v !== null && v !== '') query.append(k, String(v))
    })
    return api.get<ApiResponse<WorkOrderListResponse>>(`/workorders?${query.toString()}`)
  },
  getById: (id: number) => api.get<ApiResponse<Record<string, unknown>>>(`/workorders/${id}`),
}
