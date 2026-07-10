using System.Security.Claims;
using TicketingSystem.API.Middleware;
using TicketingSystem.API.Models.DTOs;
using TicketingSystem.API.Models.Entities;
using TicketingSystem.API.Repositories.Interfaces;
using TicketingSystem.API.Services.Interfaces;

namespace TicketingSystem.API.Services;

public class WorkOrderService : IWorkOrderService
{
    private readonly IWorkOrderRepository _workOrderRepository;
    private readonly ILookupRepository _lookupRepository;
    private readonly IPermissionRepository _permissionRepository;
    private readonly IEmailService _emailService;
    private readonly INotificationService _notify;
    private readonly IHttpContextAccessor _httpContextAccessor;
    private readonly ILogger<WorkOrderService> _logger;

    // Status IDs - these should match your StatusDefinition table
    private const long STATUS_IN_PROGRESS = 1;
    private const long STATUS_ON_HOLD = 2;
    private const long STATUS_COMPLETED = 3;
    private const long STATUS_RESOLVED = 4;
    private const long STATUS_ASSIGNED = 301;
    private const long STATUS_CANCELLED = 602;
    private const int MIN_REASON_WORDS = 5;

    // Whitespace-delimited word count, for the "explain the cancellation" rule.
    private static int WordCount(string? s)
        => string.IsNullOrWhiteSpace(s) ? 0 : s.Trim().Split((char[]?)null, StringSplitOptions.RemoveEmptyEntries).Length;

    public WorkOrderService(
        IWorkOrderRepository workOrderRepository,
        ILookupRepository lookupRepository,
        IPermissionRepository permissionRepository,
        IEmailService emailService,
        INotificationService notify,
        IHttpContextAccessor httpContextAccessor,
        ILogger<WorkOrderService> logger)
    {
        _workOrderRepository = workOrderRepository;
        _lookupRepository = lookupRepository;
        _permissionRepository = permissionRepository;
        _emailService = emailService;
        _notify = notify;
        _httpContextAccessor = httpContextAccessor;
        _logger = logger;
    }

    // Resolves the effective Business-Unit CSV for a request given the user's role scope.
    //   restriction == null  -> role is unrestricted (all BUs): keep whatever was requested.
    //   restriction present  -> narrow the requested set to the allowed BUs; if the request
    //                           was empty, use the full restriction; if the requested BUs are
    //                           entirely out-of-scope, return "0" (a BU id that matches nothing).
    private async Task<string?> ResolveBusinessUnitScopeAsync(long? userId, string? requestedBuIds)
    {
        if (!userId.HasValue) return requestedBuIds;
        var restriction = await _permissionRepository.GetBusinessUnitScopeByUserIdAsync(userId.Value);
        if (string.IsNullOrWhiteSpace(restriction)) return requestedBuIds; // unrestricted role

        var allowed = restriction.Split(',', StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries)
                                 .ToHashSet(StringComparer.OrdinalIgnoreCase);
        if (string.IsNullOrWhiteSpace(requestedBuIds)) return restriction;

        var intersect = requestedBuIds.Split(',', StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries)
                                      .Where(allowed.Contains).ToList();
        return intersect.Count > 0 ? string.Join(",", intersect) : "0";
    }

    public async Task<WorkOrderListResponse> GetListAsync(WorkOrderListRequest request)
    {
        var user = _httpContextAccessor.HttpContext?.User;
        var userIdClaim = user?.FindFirst(ClaimTypes.NameIdentifier)?.Value;
        long? currentUserId = userIdClaim != null ? long.Parse(userIdClaim) : null;

        // Read ticketScope from database so admin role changes take effect immediately
        var roleClaim = user?.FindFirst(ClaimTypes.Role)?.Value;
        string ticketScope;
        if (roleClaim == "Admin")
        {
            ticketScope = "all";
        }
        else if (currentUserId.HasValue)
        {
            ticketScope = await _permissionRepository.GetTicketScopeByUserIdAsync((int)currentUserId.Value);
        }
        else
        {
            ticketScope = "all";
        }

        // Enforce Business-Unit scope from the user's role (Business Partner roles are
        // restricted to their BU). Overrides/narrows any client-supplied BU filter.
        request.BusinessUnitIds = await ResolveBusinessUnitScopeAsync(currentUserId, request.BusinessUnitIds);

        var (items, totalCount, counts) = await _workOrderRepository.GetListAsync(request, ticketScope, currentUserId);

        return new WorkOrderListResponse
        {
            Items = items.Select(item => new WorkOrderListItemDTO
            {
                WorkOrderId = item.WorkOrderId,
                Title = item.Title,
                RequesterName = item.RequesterName,
                RequesterEmail = item.RequesterEmail,
                StatusName = item.StatusName,
                StatusId = item.StatusId,
                PriorityName = item.PriorityName,
                PriorityId = item.PriorityId,
                CategoryName = item.CategoryName,
                SubCategoryName = item.SubCategoryName,
                SubCategoryId = item.SubCategoryId,
                RequesterId = item.RequesterId,
                CreatedById = item.CreatedById,
                TechnicianName = item.TechnicianName,
                SiteName = item.SiteName,
                BusinessUnitName = item.BusinessUnitName,
                BuCode = item.BuCode,
                SectionName = item.SectionName,
                SectionCode = item.SectionCode,
                CreatedByName = item.CreatedByName,
                CreatedDate = item.CreatedDate,
                DueDate = item.DueDate
            }).ToList(),
            TotalCount = totalCount,
            Page = request.Page,
            PageSize = request.PageSize,
            Counts = counts
        };
    }

    public Task<WorkOrderDescriptionDTO?> GetDescriptionAsync(long workOrderId)
        => _workOrderRepository.GetDescriptionAsync(workOrderId);

    public Task<IEnumerable<WorkOrderAlertDTO>> GetAlertsAsync(long? technicianId)
        => _workOrderRepository.GetAlertsAsync(technicianId);

    public Task<MyCountsDTO> GetMyCountsAsync(long userId)
        => _workOrderRepository.GetMyCountsAsync(userId);

    public async Task<WorkOrderDetailDTO?> GetByIdAsync(long workOrderId, bool headerOnly = false)
    {
        var detail = await _workOrderRepository.GetByIdAsync(workOrderId, headerOnly);
        if (detail == null)
            return null;

        // Enforce ticket scope — restrict access based on user's role scope
        var user = _httpContextAccessor.HttpContext?.User;
        var roleClaim = user?.FindFirst(ClaimTypes.Role)?.Value;
        if (roleClaim != "Admin")
        {
            var userIdClaim = user?.FindFirst(ClaimTypes.NameIdentifier)?.Value;
            if (long.TryParse(userIdClaim, out var currentUserId))
            {
                var ticketScope = await _permissionRepository.GetTicketScopeByUserIdAsync((int)currentUserId);
                if (ticketScope == "own" && detail.RequesterId != currentUserId && detail.TechnicianId != currentUserId)
                    return null;
                if (ticketScope == "assigned" && detail.TechnicianId != currentUserId && detail.RequesterId != currentUserId)
                    return null;

                // Enforce Business-Unit scope (Business Partner roles see only their BU's tickets).
                var buScope = await _permissionRepository.GetBusinessUnitScopeByUserIdAsync(currentUserId);
                if (!string.IsNullOrWhiteSpace(buScope))
                {
                    var allowed = buScope.Split(',', StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries)
                                         .ToHashSet(StringComparer.OrdinalIgnoreCase);
                    if (detail.BusinessUnitId == null || !allowed.Contains(detail.BusinessUnitId.Value.ToString()))
                        return null;
                }
            }
        }

        return new WorkOrderDetailDTO
        {
            WorkOrderId = detail.WorkOrderId,
            Title = detail.Title,
            Description = detail.Description,
            Resolution = detail.Resolution,
            OnHoldReason = detail.OnHoldReason,
            CancelledReason = detail.CancelledReason,
            Requester = new RequesterInfoDTO
            {
                RequesterId = detail.RequesterId ?? 0,
                Name = detail.RequesterName,
                Email = detail.RequesterEmail,
                Phone = detail.RequesterPhone,
                Department = detail.RequesterDepartment,
                Location = detail.RequesterLocation
            },
            StatusId = detail.StatusId,
            StatusName = detail.StatusName,
            PriorityId = detail.PriorityId,
            PriorityName = detail.PriorityName,
            SectionId = detail.SectionId,
            SectionCode = detail.SectionCode,
            SectionName = detail.SectionName,
            FinanceTaxonomyId = detail.FinanceTaxonomyId,
            BusinessUnitId = detail.BusinessUnitId,
            BUCode = detail.BUCode,
            BusinessUnitName = detail.BusinessUnitName,
            CategoryId = detail.CategoryId,
            CategoryName = detail.CategoryName,
            SubCategoryId = detail.SubCategoryId,
            SubCategoryName = detail.SubCategoryName,
            ItemName = detail.ItemName,
            AllowTaskCreation = detail.AllowTaskCreation,
            Technician = detail.TechnicianId.HasValue ? new TechnicianInfoDTO
            {
                TechnicianId = detail.TechnicianId.Value,
                Name = detail.TechnicianName,
                Email = detail.TechnicianEmail,
                GroupId = detail.TechnicianGroupId,
                GroupName = detail.TechnicianGroupName
            } : null,
            SiteId = detail.SiteId,
            SiteName = detail.SiteName,
            UserSupportLocationId = detail.UserSupportLocationId,
            UserSupportLocationName = detail.UserSupportLocationName,
            SLAId = detail.SLAId,
            SLAName = detail.SLAName,
            CreatedDate = detail.CreatedDate,
            DueDate = detail.DueDate,
            ResolvedDate = detail.ResolvedDate,
            ClosedDate = detail.ClosedDate,
            RequestTypeId = detail.RequestTypeId,
            RequestTypeName = detail.RequestTypeName,
            ModeId = detail.ModeId,
            ModeName = detail.ModeName
        };
    }

    public async Task<long> CreateAsync(CreateWorkOrderRequest request)
    {
        // Validate required fields
        if (string.IsNullOrWhiteSpace(request.Title))
            throw new ValidationException("Title is required");

        if (request.RequesterId <= 0)
            throw new ValidationException("Requester is required");

        if ((request.CategoryId ?? 0) <= 0 && (request.FinanceTaxonomyId ?? 0) <= 0)
            throw new ValidationException("Category is required");

        // HARD GATE: never create an unassigned or no-SLA finance ticket — even via a
        // crafted payload that bypassed the create-cascade dropdown. Mirrors the dropdown
        // filter (item must have an SLA AND a resolvable assignee for this business unit).
        if ((request.FinanceTaxonomyId ?? 0) > 0
            && !await _workOrderRepository.CanCreateFinanceTicketAsync(request.FinanceTaxonomyId!.Value, request.BusinessUnitId))
            throw new ValidationException("This item isn't available for ticket creation — it has no assignee or SLA configured for this business unit. Pick a different item or contact an administrator.");

        // Set CreatedBy from the logged-in user
        var user = _httpContextAccessor.HttpContext?.User;
        var userIdClaim = user?.FindFirst(ClaimTypes.NameIdentifier)?.Value;
        if (userIdClaim != null)
        {
            request.CreatedBy = long.Parse(userIdClaim);
        }

        // Create the work order as unassigned (due date is calculated in the stored procedure)
        var workOrderId = await _workOrderRepository.CreateAsync(request, null);

        // Audit: log ticket creation on the ticket history lifecycle.
        try { await _workOrderRepository.AddHistoryAsync(workOrderId, "Created", "Ticket created", request.CreatedBy); }
        catch (Exception ex) { _logger.LogWarning(ex, "Failed to log 'Created' history for WorkOrder {WorkOrderId}", workOrderId); }

        _logger.LogInformation("Created WorkOrder {WorkOrderId}", workOrderId);

        // Acknowledge to the REQUESTER that their ticket was created (includes the
        // description + who it's assigned to). Best-effort.
        try { await _notify.NotifyTicketCreatedAsync(workOrderId); }
        catch (Exception ex) { _logger.LogWarning(ex, "Ticket-created ack failed for WorkOrder {WorkOrderId}", workOrderId); }

        // Notify the assigned TECHNICIAN (the create SP auto-assigns by round-robin;
        // best-effort, skips internally if the ticket ended up unassigned).
        try { await _notify.NotifyTicketAssignedAsync(workOrderId); }
        catch (Exception ex) { _logger.LogWarning(ex, "Ticket-assigned notification failed for WorkOrder {WorkOrderId}", workOrderId); }

        return workOrderId;
    }

    public Task<IEnumerable<TaxonomyFlatRow>> GetTaxonomyFlatAsync()
        => _workOrderRepository.GetTaxonomyFlatAsync();

    public Task<IEnumerable<WorkOrderHistoryBatchRow>> GetHistoryBatchAsync(string workOrderIdsCsv)
        => _workOrderRepository.GetHistoryBatchAsync(workOrderIdsCsv);

    private const int BULK_MAX_ROWS = 1000;

    public async Task<BulkCreateTicketResponse> BulkCreateAsync(BulkCreateTicketRequest request)
    {
        var rows = request.Rows ?? new List<BulkCreateTicketRow>();
        if (rows.Count > BULK_MAX_ROWS)
            throw new ValidationException($"Too many rows: {rows.Count}. The bulk limit is {BULK_MAX_ROWS} per upload.");

        // Fallback requester = the uploading user (used for rows with no RequesterEmail).
        var userIdClaim = _httpContextAccessor.HttpContext?.User?.FindFirst(ClaimTypes.NameIdentifier)?.Value;
        long creatorUserId = long.TryParse(userIdClaim, out var uid) ? uid : 0;
        long defaultRequesterId = creatorUserId > 0 ? await _workOrderRepository.GetDefaultRequesterIdAsync(creatorUserId) : 0;

        var response = new BulkCreateTicketResponse { Total = rows.Count };

        for (int i = 0; i < rows.Count; i++)
        {
            var r = rows[i];
            var res = new BulkCreateRowResult
            {
                Row = i + 1,
                BusinessUnit = r.BusinessUnit, Section = r.Section, Category = r.Category,
                SubCategory = r.SubCategory, Item = r.Item, Title = r.Title,
                Description = r.Description, RequesterEmail = r.RequesterEmail
            };

            // Required columns (fast, precise reasons before touching the DB).
            var missing = new List<string>();
            if (string.IsNullOrWhiteSpace(r.Title)) missing.Add("Title");
            if (string.IsNullOrWhiteSpace(r.BusinessUnit)) missing.Add("BusinessUnit");
            if (string.IsNullOrWhiteSpace(r.Section)) missing.Add("Section");
            if (string.IsNullOrWhiteSpace(r.Category)) missing.Add("Category");
            if (string.IsNullOrWhiteSpace(r.SubCategory)) missing.Add("SubCategory");
            if (string.IsNullOrWhiteSpace(r.Item)) missing.Add("Item");
            if (missing.Count > 0)
            {
                res.Reason = "Missing required field(s): " + string.Join(", ", missing);
                response.Results.Add(res); response.Failed++; continue;
            }

            try
            {
                var resolved = await _workOrderRepository.ResolveBulkRowAsync(
                    r.BusinessUnit, r.Section, r.Category, r.SubCategory, r.Item, r.RequesterEmail);
                if (!string.IsNullOrWhiteSpace(resolved.Reason))
                {
                    res.Reason = resolved.Reason; response.Results.Add(res); response.Failed++; continue;
                }

                var create = new CreateWorkOrderRequest
                {
                    Title = r.Title!,
                    Description = r.Description,
                    RequesterId = resolved.RequesterId ?? defaultRequesterId,
                    SectionId = resolved.SectionId,
                    BusinessUnitId = resolved.BusinessUnitId,
                    FinanceTaxonomyId = resolved.FinanceTaxonomyId
                };
                var newId = await CreateAsync(create);
                res.Success = true; res.WorkOrderId = newId; response.Created++;
            }
            catch (ValidationException vex)
            {
                res.Reason = vex.Message; response.Failed++;
            }
            catch (Exception ex)
            {
                _logger.LogWarning(ex, "Bulk create failed for row {Row}", i + 1);
                res.Reason = "Create failed: " + ex.Message; response.Failed++;
            }
            response.Results.Add(res);
        }

        return response;
    }

    public async Task<bool> UpdateAsync(long workOrderId, UpdateWorkOrderRequest request)
    {
        var existing = await _workOrderRepository.GetByIdAsync(workOrderId);
        if (existing == null)
            throw new NotFoundException($"Work order {workOrderId} not found");

        // Change Category via the full taxonomy node: set FinanceTaxonomyId + section
        // and recompute SLA (mirrors create). Takes precedence over a legacy categoryId.
        if (request.FinanceTaxonomyId is > 0)
            return await _workOrderRepository.ChangeTaxonomyAsync(workOrderId, request.FinanceTaxonomyId.Value, request.ModifiedBy);

        return await _workOrderRepository.UpdateAsync(workOrderId, request);
    }

    public async Task<bool> ChangeCategoryAsync(long workOrderId, long financeTaxonomyId, long? modifiedBy)
    {
        var existing = await _workOrderRepository.GetByIdAsync(workOrderId);
        if (existing == null)
            throw new NotFoundException($"Work order {workOrderId} not found");
        // Closed (3) / Cancelled (602) are locked terminal states: view-only, no re-categorize.
        if (existing.StatusId == 3 || existing.StatusId == 602)
            throw new ValidationException("This ticket is closed or cancelled and cannot be re-categorized.");
        return await _workOrderRepository.ChangeTaxonomyAsync(workOrderId, financeTaxonomyId, modifiedBy);
    }

    public Task<IEnumerable<AllowedStatusTransition>> GetAllowedStatusTransitionsAsync(long workOrderId, bool isAdmin)
        => _workOrderRepository.GetAllowedStatusTransitionsAsync(workOrderId, isAdmin);

    public Task<WorkOrderListResponse> ListArchiveAsync(ArchiveListRequest req)
        => _workOrderRepository.ListArchiveAsync(req);

    public Task<IEnumerable<ArchiveYearDTO>> GetArchiveYearsAsync()
        => _workOrderRepository.GetArchiveYearsAsync();

    public Task<UnassignedListResponse> ListUnassignedAsync(UnassignedListRequest req)
        => _workOrderRepository.ListUnassignedAsync(req);

    public Task EditUnassignedAsync(long workOrderId, EditUnassignedRequest req, long? actorUserId)
        => _workOrderRepository.EditUnassignedAsync(workOrderId, req, actorUserId);

    public async Task CancelUnassignedAsync(long workOrderId, string? reason, long? actorUserId)
    {
        await _workOrderRepository.CancelUnassignedAsync(workOrderId, reason, actorUserId);
        // Acknowledge the cancellation to the requester (best-effort).
        try { await _notify.NotifyTicketCancelledAsync(workOrderId, reason); }
        catch (Exception ex) { _logger.LogWarning(ex, "Cancel ack failed for WorkOrder {WorkOrderId}", workOrderId); }
    }

    public Task<TaxonomySlaPreviewDTO?> GetSlaPreviewAsync(long financeTaxonomyId)
        => _workOrderRepository.GetSlaPreviewAsync(financeTaxonomyId);

    public async Task<TriageResultDTO?> TriageAssignAsync(long workOrderId, long financeTaxonomyId, long? actorUserId, long? businessUnitId = null)
    {
        var result = await _workOrderRepository.TriageAssignAsync(workOrderId, financeTaxonomyId, actorUserId, businessUnitId);
        if (result == null) return null;

        // The ticket just went Unassigned -> assigned. Tell the REQUESTER it's now
        // assigned (and to whom), and the TECHNICIAN it's theirs. Best-effort: a
        // notification failure never breaks the assignment.
        try { await _notify.NotifyTicketAssignedToRequesterAsync(workOrderId); }
        catch (Exception ex) { _logger.LogWarning(ex, "Triage: requester notification failed for WorkOrder {WorkOrderId}", workOrderId); }
        try { await _notify.NotifyTicketAssignedAsync(workOrderId); }
        catch (Exception ex) { _logger.LogWarning(ex, "Triage: technician notification failed for WorkOrder {WorkOrderId}", workOrderId); }

        return result;
    }

    // Bulk-assign many unassigned tickets to the SAME taxonomy node. Each ticket goes
    // through the same single-triage path (assign + SLA + tasks + both notifications);
    // one failure doesn't stop the rest. Returns per-batch counts.
    public async Task<BulkTriageResultDTO> TriageAssignBulkAsync(List<long> workOrderIds, long financeTaxonomyId, long? actorUserId, long? businessUnitId = null)
    {
        var res = new BulkTriageResultDTO();
        foreach (var id in workOrderIds.Distinct())
        {
            res.Total++;
            try
            {
                var r = await TriageAssignAsync(id, financeTaxonomyId, actorUserId, businessUnitId);
                if (r != null) { res.Assigned++; if (string.IsNullOrEmpty(res.AssignedTo)) res.AssignedTo = r.AssignedTo; }
                else { res.Failed++; res.FailedIds.Add(id); }
            }
            catch (Exception ex)
            {
                _logger.LogWarning(ex, "Bulk triage: ticket #{WorkOrderId} failed", id);
                res.Failed++; res.FailedIds.Add(id);
            }
        }
        return res;
    }

    public Task<bool> ReleaseHoldAsync(long workOrderId, long? userId)
        => _workOrderRepository.ReleaseHoldAsync(workOrderId, userId);

    public Task<bool> ResolveAsync(long workOrderId, string resolution, long? userId)
        => _workOrderRepository.ResolveAsync(workOrderId, resolution, userId);

    public async Task<bool> UpdateStatusAsync(long workOrderId, UpdateStatusRequest request, bool actorIsAdmin = false)
    {
        var existing = await _workOrderRepository.GetByIdAsync(workOrderId);
        if (existing == null)
            throw new NotFoundException($"Work order {workOrderId} not found");

        // Enforce the DB-driven status transition matrix — the single source of truth
        // shared with the Change Status dropdown (usp_WorkOrder_AllowedStatusTransitions).
        // This replaces the old hard-coded literals (Closed/Cancelled locked, no manual
        // Close/Unassign, admin-only reopen): all of those are now rows in the matrix,
        // editable on the fly. Same-status is treated as an allowed no-op by the SP.
        var transition = await _workOrderRepository.ValidateStatusTransitionAsync(workOrderId, request.StatusId, actorIsAdmin);
        if (transition is null || !transition.IsAllowed)
        {
            if (transition?.RequiresAdmin == true)
                throw new ValidationException(
                    $"Moving a ticket from '{transition.FromStatusName}' to '{transition.ToStatusName}' requires an administrator.");
            throw new ValidationException(
                $"This status change is not allowed from the ticket's current status ('{transition?.FromStatusName ?? existing.StatusName}').");
        }

        var previousStatus = existing.StatusName ?? "Unknown";

        // Validate status change requirements
        if (request.StatusId == STATUS_ON_HOLD)
        {
            if (string.IsNullOrWhiteSpace(request.OnHoldReason))
                throw new ValidationException("On Hold reason is required when setting status to On Hold");
        }

        if (request.StatusId == STATUS_COMPLETED || request.StatusId == STATUS_RESOLVED)
        {
            if (string.IsNullOrWhiteSpace(request.Resolution))
                throw new ValidationException("Resolution is required when closing or resolving a ticket");
        }

        if (request.StatusId == STATUS_CANCELLED)
        {
            if (string.IsNullOrWhiteSpace(request.CancelledReason))
                throw new ValidationException("Cancelled reason is required when cancelling a ticket");
            // Additional information is mandatory and must be meaningful (>= 5 words).
            if (WordCount(request.CancelledDetails) < MIN_REASON_WORDS)
                throw new ValidationException($"Please provide additional information of at least {MIN_REASON_WORDS} words explaining the cancellation.");
            // Store the dropdown reason + the free-text details together.
            request.CancelledReason = $"{request.CancelledReason!.Trim()} - {request.CancelledDetails!.Trim()}";
        }

        var result = await _workOrderRepository.UpdateStatusAsync(workOrderId, request);

        if (result)
        {
            // Get new status name for email
            var statuses = await _lookupRepository.GetStatusesAsync();
            var newStatusName = statuses.FirstOrDefault(s => s.StatusId == request.StatusId)?.StatusName ?? "Unknown";

            // Notify the requester (all templated via NotificationService).
            // Resolve/Complete get the dedicated "resolved" email (with the
            // resolution text); other transitions get the status-change email.
            try
            {
                if (request.StatusId == STATUS_RESOLVED || request.StatusId == STATUS_COMPLETED)
                    await _notify.NotifyTicketResolvedAsync(workOrderId);
                else if (request.StatusId == STATUS_CANCELLED)
                    await _notify.NotifyTicketCancelledAsync(workOrderId, request.CancelledReason);
                else
                    await _notify.NotifyTicketStatusChangedAsync(workOrderId, previousStatus, newStatusName);
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Failed to send status notification for WorkOrder {WorkOrderId}", workOrderId);
                // Don't throw - email failure shouldn't fail the status update
            }
        }

        return result;
    }

    public async Task<IEnumerable<WorkOrderUpdateHistoryDetail>> GetUpdateHistoryAsync(long workOrderId)
    {
        return await _workOrderRepository.GetUpdateHistoryAsync(workOrderId);
    }

    public async Task<IEnumerable<WorkOrderOnHoldHistoryDetail>> GetOnHoldHistoryAsync(long workOrderId)
    {
        return await _workOrderRepository.GetOnHoldHistoryAsync(workOrderId);
    }

    public async Task<bool> AssignConsultantAsync(long workOrderId, long technicianId, long? modifiedBy = null, string? reason = null)
    {
        var existing = await _workOrderRepository.GetByIdAsync(workOrderId);
        if (existing == null)
            throw new NotFoundException($"Work order {workOrderId} not found");

        // Closed (3) / Cancelled (602) tickets cannot be reassigned (reopen first).
        if (existing.StatusId == 3 || existing.StatusId == 602)
            throw new ValidationException("This ticket is closed or cancelled and cannot be reassigned.");

        // Capture the previous assignee BEFORE the reassign so we can also notify them.
        var prevTechnicianId = existing.TechnicianId;
        var prevTechnicianEmail = existing.TechnicianEmail;

        var ok = await _workOrderRepository.AssignConsultantAsync(workOrderId, technicianId, modifiedBy, reason);
        if (ok)
        {
            // New assignee.
            try { await _notify.NotifyTicketAssignedAsync(workOrderId); }
            catch (Exception ex) { _logger.LogWarning(ex, "Ticket-assigned notification failed for WorkOrder {WorkOrderId}", workOrderId); }
            // Previous assignee (only if there was one and it actually changed).
            if (prevTechnicianId is long prev && prev != technicianId)
            {
                try { await _notify.NotifyTicketReassignedAwayAsync(workOrderId, prev, prevTechnicianEmail, reason); }
                catch (Exception ex) { _logger.LogWarning(ex, "Reassigned-away notification failed for WorkOrder {WorkOrderId}", workOrderId); }
            }
        }
        return ok;
    }

    public async Task<ContractTrackingResult> GetContractTrackingListAsync(long? technicianId, string? searchTerm, DateTime? createdDateFrom, DateTime? createdDateTo, int page, int pageSize, string? status = null, string? categoryNames = null, string? subCategoryNames = null)
    {
        // Reports are BU-scoped to the user's role (Business Partner roles see only their BU).
        var userIdClaim = _httpContextAccessor.HttpContext?.User?.FindFirst(ClaimTypes.NameIdentifier)?.Value;
        long? currentUserId = long.TryParse(userIdClaim, out var uid) ? uid : null;
        var buScope = currentUserId.HasValue
            ? await _permissionRepository.GetBusinessUnitScopeByUserIdAsync(currentUserId.Value)
            : null;

        return await _workOrderRepository.GetContractTrackingListAsync(technicianId, searchTerm, createdDateFrom, createdDateTo, page, pageSize, status, buScope, categoryNames, subCategoryNames);
    }
}
