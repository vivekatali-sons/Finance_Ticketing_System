using TicketingSystem.API.Models.DTOs;
using TicketingSystem.API.Models.Entities;

namespace TicketingSystem.API.Services.Interfaces;

public interface IWorkOrderService
{
    Task<WorkOrderListResponse> GetListAsync(WorkOrderListRequest request);
    Task<WorkOrderDetailDTO?> GetByIdAsync(long workOrderId, bool headerOnly = false);
    /// <summary>Heavy ticket body (DESCRIPTION + Resolution), loaded async after the header.</summary>
    Task<WorkOrderDescriptionDTO?> GetDescriptionAsync(long workOrderId);
    /// <summary>Overdue / due-soon active tickets for the notification bell.</summary>
    Task<IEnumerable<WorkOrderAlertDTO>> GetAlertsAsync(long? technicianId);
    /// <summary>Open ticket + open task counts for the logged-in user (sidebar badges).</summary>
    Task<MyCountsDTO> GetMyCountsAsync(long userId);
    Task<long> CreateAsync(CreateWorkOrderRequest request);
    Task<BulkCreateTicketResponse> BulkCreateAsync(BulkCreateTicketRequest request);
    Task<IEnumerable<TaxonomyFlatRow>> GetTaxonomyFlatAsync();
    Task<IEnumerable<WorkOrderHistoryBatchRow>> GetHistoryBatchAsync(string workOrderIdsCsv);
    Task<bool> UpdateAsync(long workOrderId, UpdateWorkOrderRequest request);
    Task<bool> UpdateStatusAsync(long workOrderId, UpdateStatusRequest request, bool actorIsAdmin = false);
    /// <summary>Resume an On-Hold ticket (own permission, decoupled from change-status).</summary>
    Task<bool> ReleaseHoldAsync(long workOrderId, long? userId);
    /// <summary>Save resolution + mark Completed (tickets.add_resolution, decoupled from change-status).</summary>
    Task<bool> ResolveAsync(long workOrderId, string resolution, long? userId);
    /// <summary>Re-categorize a ticket to a new taxonomy node (recomputes SLA). Blocked on locked (Closed/Cancelled) tickets.</summary>
    Task<bool> ChangeCategoryAsync(long workOrderId, long financeTaxonomyId, long? modifiedBy);
    /// <summary>The status targets the actor may select from this ticket's current status (DB-driven matrix).</summary>
    Task<IEnumerable<AllowedStatusTransition>> GetAllowedStatusTransitionsAsync(long workOrderId, bool isAdmin);
    Task<bool> AssignConsultantAsync(long workOrderId, long technicianId, long? modifiedBy = null, string? reason = null);
    Task<IEnumerable<WorkOrderUpdateHistoryDetail>> GetUpdateHistoryAsync(long workOrderId);
    Task<IEnumerable<WorkOrderOnHoldHistoryDetail>> GetOnHoldHistoryAsync(long workOrderId);
    Task<ContractTrackingResult> GetContractTrackingListAsync(long? technicianId, string? searchTerm, DateTime? createdDateFrom, DateTime? createdDateTo, int page, int pageSize, string? status = null, string? categoryNames = null, string? subCategoryNames = null);

    // --- Archive (closed tickets in per-year tables) ---
    Task<WorkOrderListResponse> ListArchiveAsync(ArchiveListRequest req);
    Task<IEnumerable<ArchiveYearDTO>> GetArchiveYearsAsync();

    // --- Unassigned vendor-email triage queue ---
    Task<UnassignedListResponse> ListUnassignedAsync(UnassignedListRequest req);
    Task EditUnassignedAsync(long workOrderId, EditUnassignedRequest req, long? actorUserId);
    Task CancelUnassignedAsync(long workOrderId, string? reason, long? actorUserId);
    Task<TaxonomySlaPreviewDTO?> GetSlaPreviewAsync(long financeTaxonomyId);
    Task<TriageResultDTO?> TriageAssignAsync(long workOrderId, long financeTaxonomyId, long? actorUserId, long? businessUnitId = null);
    Task<BulkTriageResultDTO> TriageAssignBulkAsync(List<long> workOrderIds, long financeTaxonomyId, long? actorUserId, long? businessUnitId = null);
}
