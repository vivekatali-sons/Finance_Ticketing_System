using TicketingSystem.API.Models.DTOs;
using TicketingSystem.API.Models.Entities;

namespace TicketingSystem.API.Repositories.Interfaces;

public interface IWorkOrderRepository
{
    Task<(IEnumerable<WorkOrderListItem> Items, int TotalCount, WorkOrderListCounts Counts)> GetListAsync(WorkOrderListRequest request, string ticketScope = "all", long? currentUserId = null);
    Task<WorkOrderDetail?> GetByIdAsync(long workOrderId, bool headerOnly = false);
    /// <summary>Just the heavy DESCRIPTION + Resolution, loaded async after the header.</summary>
    Task<WorkOrderDescriptionDTO?> GetDescriptionAsync(long workOrderId);
    /// <summary>Overdue / due-soon active tickets for the notification bell (small, server-computed).</summary>
    Task<IEnumerable<WorkOrderAlertDTO>> GetAlertsAsync(long? technicianId);
    /// <summary>Open ticket + open task counts for the logged-in user (sidebar badges).</summary>
    Task<MyCountsDTO> GetMyCountsAsync(long userId);
    Task<long> CreateAsync(CreateWorkOrderRequest request, long? assignedTechnicianId);
    Task<BulkResolveResult> ResolveBulkRowAsync(string? buCode, string? sectionCode, string? mainCat, string? subCat, string? item, string? requesterEmail);
    Task<IEnumerable<TaxonomyFlatRow>> GetTaxonomyFlatAsync();
    Task<long> GetDefaultRequesterIdAsync(long userId);
    Task<IEnumerable<WorkOrderHistoryBatchRow>> GetHistoryBatchAsync(string workOrderIdsCsv);
    /// <summary>True only if the taxonomy item has an SLA AND a resolvable assignee for the BU (so a ticket can never be created unassigned / no-due-date).</summary>
    Task<bool> CanCreateFinanceTicketAsync(long taxonomyId, long? businessUnitId);
    Task AddHistoryAsync(long workOrderId, string fieldName, string action, long? byUserId);
    Task<bool> UpdateAsync(long workOrderId, UpdateWorkOrderRequest request);
    Task<bool> UpdateStatusAsync(long workOrderId, UpdateStatusRequest request);
    /// <summary>Resume an On-Hold ticket (validates on-hold, delegates to UpdateStatus for SLA resume).</summary>
    Task<bool> ReleaseHoldAsync(long workOrderId, long? userId);
    /// <summary>Save resolution + mark Completed (gated on tickets.add_resolution, decoupled from change-status).</summary>
    Task<bool> ResolveAsync(long workOrderId, string resolution, long? userId);
    Task<bool> AssignConsultantAsync(long workOrderId, long technicianId, long? modifiedBy = null, string? reason = null);
    Task<long?> GetNextConsultantByCategory(long categoryId);
    Task<string?> GetRequesterEmailAsync(long workOrderId);
    /// <summary>Resolve a single user's email by id (fallback when the work-order detail has no technician email).</summary>
    Task<string?> GetUserEmailAsync(long userId);
    /// <summary>Pause the SLA clock when the technician emails out for more info (no-op if already paused / not active / no due date).</summary>
    Task PauseSlaForEmailAsync(long workOrderId, long? userId);
    /// <summary>Move an active ticket to On Hold when the technician sends an email (awaiting reply). No-op if already On Hold / resolved / cancelled.</summary>
    Task SetOnHoldForEmailAsync(long workOrderId, long? userId);
    Task<WorkOrderDetail?> GetBasicInfoAsync(long workOrderId);
    /// <summary>Change a ticket's category via the full taxonomy node: sets FinanceTaxonomyId + section and recomputes SLA/due date.</summary>
    Task<bool> ChangeTaxonomyAsync(long workOrderId, long financeTaxonomyId, long? modifiedBy);
    /// <summary>DB-driven status transition matrix: the statuses this ticket may move to from its current status, filtered by the actor's admin flag. Drives the Change Status dropdown.</summary>
    Task<IEnumerable<AllowedStatusTransition>> GetAllowedStatusTransitionsAsync(long workOrderId, bool isAdmin);
    /// <summary>DB-driven enforcement of a requested status change against the same matrix the dropdown reads.</summary>
    Task<StatusTransitionValidation?> ValidateStatusTransitionAsync(long workOrderId, long toStatusId, bool isAdmin);
    Task<IEnumerable<WorkOrderUpdateHistoryDetail>> GetUpdateHistoryAsync(long workOrderId);
    Task<IEnumerable<WorkOrderOnHoldHistoryDetail>> GetOnHoldHistoryAsync(long workOrderId);
    Task<ContractTrackingResult> GetContractTrackingListAsync(long? technicianId, string? searchTerm, DateTime? createdDateFrom, DateTime? createdDateTo, int page, int pageSize, string? status = null, string? businessUnitIds = null, string? categoryNames = null, string? subCategoryNames = null);

    // --- Archive (closed tickets in per-year tables) ---
    /// <summary>Paged/searched list of archived (closed) tickets, filtered by created year, from vw_WorkOrder_All.</summary>
    Task<WorkOrderListResponse> ListArchiveAsync(ArchiveListRequest req);
    /// <summary>Per-year counts of archived (closed) tickets, for the Archive page tabs.</summary>
    Task<IEnumerable<ArchiveYearDTO>> GetArchiveYearsAsync();

    // --- Unassigned vendor-email triage queue ---
    /// <summary>Paged/searched/sorted list of vendor-email tickets awaiting triage (status 600) + KPI counts.</summary>
    Task<UnassignedListResponse> ListUnassignedAsync(UnassignedListRequest req);
    /// <summary>Edit a vendor ticket's subject / requester before triaging.</summary>
    Task EditUnassignedAsync(long workOrderId, EditUnassignedRequest req, long? actorUserId);
    /// <summary>Cancel (dismiss) a vendor ticket that isn't actionable.</summary>
    Task CancelUnassignedAsync(long workOrderId, string? reason, long? actorUserId);
    /// <summary>SLA preview for a taxonomy node (shown in the Assign stepper when an Item is picked).</summary>
    Task<TaxonomySlaPreviewDTO?> GetSlaPreviewAsync(long financeTaxonomyId);
    /// <summary>Triage + assign an unassigned ticket to a taxonomy node: sets section/SLA, round-robin assignee, spawns tasks, status -> In Progress.</summary>
    Task<TriageResultDTO?> TriageAssignAsync(long workOrderId, long financeTaxonomyId, long? actorUserId, long? businessUnitId = null);
}
