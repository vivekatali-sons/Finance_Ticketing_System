import { api } from './api'
import type { ApiResponse, ItemSlaInfo, LookupItem } from '@/types'

export const lookupService = {
  getStatuses: () => api.get<ApiResponse<LookupItem[]>>('/lookup/statuses'),
  getPriorities: () => api.get<ApiResponse<LookupItem[]>>('/lookup/priorities'),
  getTechnicians: () => api.get<ApiResponse<{ technicianId: number; technicianName: string; email: string }[]>>('/lookup/technicians'),

  // Finance taxonomy: BU → Category → Sub-Category → Item, with SLA at the Item leaf.
  // Categories optionally filter by BU; if the backend ignores the param, the call
  // still returns the full unfiltered list, which is acceptable for now.
  getBusinessUnits: () => api.get<ApiResponse<LookupItem[]>>('/lookup/business-units'),
  getCategories: (businessUnitId?: number) =>
    api.get<ApiResponse<LookupItem[]>>(
      businessUnitId ? `/lookup/categories?businessUnitId=${businessUnitId}` : '/lookup/categories'
    ),
  getSubCategories: (categoryId: number) =>
    api.get<ApiResponse<LookupItem[]>>(`/lookup/subcategories/${categoryId}`),
  getItems: (subCategoryId: number) =>
    api.get<ApiResponse<LookupItem[]>>(`/lookup/items/${subCategoryId}`),
  getSlaByItem: (itemId: number) =>
    api.get<ApiResponse<ItemSlaInfo>>(`/lookup/items/${itemId}/sla`),
}
