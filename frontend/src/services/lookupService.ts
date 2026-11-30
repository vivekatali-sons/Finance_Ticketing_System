import { api } from './api'
import type { ApiResponse, ItemSlaInfo, LookupItem } from '@/types'

// ── Finance universal taxonomy (Section → MainCat → SubCat → Item) ──
export interface FinanceSection { sectionId: number; code: string; name: string }
export interface FinanceTaxName { mainCatName: string; mainCatCode?: string; subCatName: string; subCatCode?: string }
export interface FinanceTaxItem {
  taxonomyId: number; itemName: string; slaText?: string; slaDays?: number
  priority?: string; attachmentsRequired: boolean; attachmentsHint?: string
  mandatoryTaskSlaDays?: number   // extra SLA days from this node's mandatory sub-tasks
}
export interface DueDatePreview { slaDays: number; dueDate?: string }
export interface EmailSuggestion { name?: string; email: string }
export interface AttachmentPolicyDTO { extensions: string[]; maxFileMb: number }


// Option lists for the All Tickets multi-select filters. Fetched once; NOT derived from the
// rows on screen (that list is server-side paged, so page-derived options only ever offer
// what is already visible, which is why Sub-Category and Requester showed "No matches").
export interface TicketFilterOptions {
  subCategoryNames: string[]
  createdByNames: string[]
}

export const lookupService = {
  getStatuses: () => api.get<ApiResponse<LookupItem[]>>('/lookup/statuses'),
  getPriorities: () => api.get<ApiResponse<LookupItem[]>>('/lookup/priorities'),
  getTechnicians: () => api.get<ApiResponse<{ technicianId: number; technicianName: string; email: string }[]>>('/lookup/technicians'),

  // DB-driven upload file-type policy (owned by the process team via
  // dbo.Finance_AttachmentType). Every attachment box reads this so the accepted
  // types stay in lock-step with the server across all upload surfaces.
  getAttachmentTypes: () => api.get<ApiResponse<AttachmentPolicyDTO>>('/lookup/attachment-types'),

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

  // Finance universal taxonomy cascade (Section → MainCat → SubCat → Item)
  // Pass a businessUnitId to get only the sections that BU is allowed (Create Ticket
  // hides sections a BU isn't mapped to). Omit it for the full list (admin/SLA pages).
  getFinanceSections: (businessUnitId?: number) =>
    api.get<ApiResponse<FinanceSection[]>>(`/lookup/finance/sections${businessUnitId ? `?businessUnitId=${businessUnitId}` : ''}`),
  getFinanceMainCategories: (businessUnitId: number, sectionId: number) =>
    api.get<ApiResponse<FinanceTaxName[]>>(`/lookup/finance/main-categories?businessUnitId=${businessUnitId}&sectionId=${sectionId}`),
  getFinanceSubCategories: (businessUnitId: number, sectionId: number, mainCat: string) =>
    api.get<ApiResponse<FinanceTaxName[]>>(`/lookup/finance/sub-categories?businessUnitId=${businessUnitId}&sectionId=${sectionId}&mainCat=${encodeURIComponent(mainCat)}`),
  getFinanceItems: (businessUnitId: number, sectionId: number, mainCat: string, subCat: string) =>
    api.get<ApiResponse<FinanceTaxItem[]>>(`/lookup/finance/items?businessUnitId=${businessUnitId}&sectionId=${sectionId}&mainCat=${encodeURIComponent(mainCat)}&subCat=${encodeURIComponent(subCat)}`),
  getFinanceDueDatePreview: (slaDays: number) =>
    api.get<ApiResponse<DueDatePreview>>(`/lookup/finance/preview-duedate?slaDays=${slaDays}`),
  getEmailSuggestions: (q: string) =>
    api.get<ApiResponse<EmailSuggestion[]>>(`/lookup/email-suggestions?q=${encodeURIComponent(q)}`),
  getTicketFilterOptions: () => api.get<ApiResponse<TicketFilterOptions>>('/lookup/ticket-filters'),
}
