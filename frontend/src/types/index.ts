export interface WorkOrderListRequest {
  page?: number
  pageSize?: number
  statusId?: number
  statusIds?: number[]
  priorityId?: number
  categoryId?: number
  subCategoryId?: number
  technicianId?: number
  siteId?: number
  createdDateFrom?: string
  createdDateTo?: string
  dueDateFrom?: string
  dueDateTo?: string
  searchTerm?: string
  sortBy?: string
  sortDirection?: string
  unassignedOnly?: boolean
  pendingOnly?: boolean
  slaBreached?: boolean
  overdue?: boolean
}

export interface WorkOrderListItem {
  workOrderId: number
  title: string
  requesterName: string
  requesterEmail: string
  statusName: string
  statusId: number
  priorityName: string
  priorityId: number
  categoryName: string
  subCategoryName?: string
  technicianName?: string
  siteName?: string
  createdDate: string
  dueDate?: string
  isOverdue: boolean
}

export interface WorkOrderListResponse {
  items: WorkOrderListItem[]
  totalCount: number
  page: number
  pageSize: number
  totalPages: number
}

export interface LookupItem {
  id: number
  name: string
  description?: string
  isActive?: boolean
  // Set only on Category lookup items. When true the create-ticket form makes
  // the Attachments field mandatory. Backend leaves this null for non-category
  // lookups, so it's omitted from those payloads.
  attachmentsRequired?: boolean
}

// SLA attached at the Item (leaf) level. Stored as text from Finance ("3Days",
// "1Day", "After Period Close"), with resolvedHours filled in where the text
// could be parsed to an absolute duration. UI should prefer slaText for
// display and fall back to the numeric fields only if needed.
export interface ItemSlaInfo {
  itemId: number
  itemName: string
  slaText?: string
  resolutionDays?: number
  resolutionHours?: number
}

export interface ApiResponse<T> {
  success: boolean
  message?: string
  data?: T
}
