import { api } from './api'
import type { ApiResponse } from '@/types'

export interface BusinessUnit {
  id: number
  name: string
  buGroup?: string
  isActive: boolean
}

export interface BusinessUnitWriteRequest {
  name: string
  buGroup?: string
  isActive: boolean
}

// Admin Business Units CRUD client. Talks to /api/admin/business-units, which
// is gated server-side to Admin role. Uses POST for writes to stay friendly
// to IIS / WebDAV (see api.ts for context).
export const businessUnitService = {
  list:       () => api.get<ApiResponse<BusinessUnit[]>>('/admin/business-units'),
  getById:    (id: number) => api.get<ApiResponse<BusinessUnit>>(`/admin/business-units/${id}`),
  create:     (body: BusinessUnitWriteRequest) => api.post<ApiResponse<BusinessUnit>>('/admin/business-units', body),
  update:     (id: number, body: BusinessUnitWriteRequest) => api.post<ApiResponse<BusinessUnit>>(`/admin/business-units/${id}`, body),
  setActive:  (id: number, isActive: boolean) => api.post<ApiResponse<boolean>>(`/admin/business-units/${id}/toggle-active`, { isActive }),
  remove:     (id: number) => api.post<ApiResponse<boolean>>(`/admin/business-units/${id}/delete`, {}),
}
