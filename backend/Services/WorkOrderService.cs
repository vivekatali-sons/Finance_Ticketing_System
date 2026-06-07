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
    private readonly IHttpContextAccessor _httpContextAccessor;
    private readonly ILogger<WorkOrderService> _logger;

    // Status IDs - these should match your StatusDefinition table
    private const long STATUS_IN_PROGRESS = 1;
    private const long STATUS_ON_HOLD = 2;
    private const long STATUS_COMPLETED = 3;
    private const long STATUS_RESOLVED = 4;
    private const long STATUS_ASSIGNED = 301;
    private const long STATUS_CANCELLED = 602;

    public WorkOrderService(
        IWorkOrderRepository workOrderRepository,
        ILookupRepository lookupRepository,
        IPermissionRepository permissionRepository,
        IEmailService emailService,
        IHttpContextAccessor httpContextAccessor,
        ILogger<WorkOrderService> logger)
    {
        _workOrderRepository = workOrderRepository;
        _lookupRepository = lookupRepository;
        _permissionRepository = permissionRepository;
        _emailService = emailService;
        _httpContextAccessor = httpContextAccessor;
        _logger = logger;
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

        var (items, totalCount) = await _workOrderRepository.GetListAsync(request, ticketScope, currentUserId);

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
                TechnicianName = item.TechnicianName,
                SiteName = item.SiteName,
                CreatedDate = item.CreatedDate,
                DueDate = item.DueDate
            }).ToList(),
            TotalCount = totalCount,
            Page = request.Page,
            PageSize = request.PageSize
        };
    }

    public async Task<WorkOrderDetailDTO?> GetByIdAsync(long workOrderId)
    {
        var detail = await _workOrderRepository.GetByIdAsync(workOrderId);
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
            CategoryId = detail.CategoryId,
            CategoryName = detail.CategoryName,
            SubCategoryId = detail.SubCategoryId,
            SubCategoryName = detail.SubCategoryName,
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

        if (request.CategoryId <= 0)
            throw new ValidationException("Category is required");

        // Set CreatedBy from the logged-in user
        var user = _httpContextAccessor.HttpContext?.User;
        var userIdClaim = user?.FindFirst(ClaimTypes.NameIdentifier)?.Value;
        if (userIdClaim != null)
        {
            request.CreatedBy = long.Parse(userIdClaim);
        }

        // Create the work order as unassigned (due date is calculated in the stored procedure)
        var workOrderId = await _workOrderRepository.CreateAsync(request, null);

        _logger.LogInformation("Created WorkOrder {WorkOrderId} (unassigned)", workOrderId);

        return workOrderId;
    }

    public async Task<bool> UpdateAsync(long workOrderId, UpdateWorkOrderRequest request)
    {
        var existing = await _workOrderRepository.GetByIdAsync(workOrderId);
        if (existing == null)
            throw new NotFoundException($"Work order {workOrderId} not found");

        return await _workOrderRepository.UpdateAsync(workOrderId, request);
    }

    public async Task<bool> UpdateStatusAsync(long workOrderId, UpdateStatusRequest request)
    {
        var existing = await _workOrderRepository.GetByIdAsync(workOrderId);
        if (existing == null)
            throw new NotFoundException($"Work order {workOrderId} not found");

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
        }

        var result = await _workOrderRepository.UpdateStatusAsync(workOrderId, request);

        if (result)
        {
            // Get new status name for email
            var statuses = await _lookupRepository.GetStatusesAsync();
            var newStatusName = statuses.FirstOrDefault(s => s.StatusId == request.StatusId)?.StatusName ?? "Unknown";

            // Send email notification
            try
            {
                await _emailService.SendStatusChangeNotificationAsync(workOrderId, previousStatus, newStatusName);
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Failed to send status change notification for WorkOrder {WorkOrderId}", workOrderId);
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

    public async Task<bool> AssignConsultantAsync(long workOrderId, long technicianId, long? modifiedBy = null)
    {
        var existing = await _workOrderRepository.GetByIdAsync(workOrderId);
        if (existing == null)
            throw new NotFoundException($"Work order {workOrderId} not found");

        return await _workOrderRepository.AssignConsultantAsync(workOrderId, technicianId, modifiedBy);
    }

    public async Task<IEnumerable<ContractTrackingItem>> GetContractTrackingListAsync(long? technicianId, string? searchTerm)
    {
        return await _workOrderRepository.GetContractTrackingListAsync(technicianId, searchTerm);
    }
}
