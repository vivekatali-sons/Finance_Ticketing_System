using System.Data;
using Dapper;
using TicketingSystem.API.Configuration;
using TicketingSystem.API.Models.DTOs;
using TicketingSystem.API.Models.Entities;
using TicketingSystem.API.Repositories.Interfaces;

namespace TicketingSystem.API.Repositories;

public class WorkOrderRepository : BaseRepository, IWorkOrderRepository
{
    public WorkOrderRepository(DatabaseSettings dbSettings) : base(dbSettings) { }

    public async Task<(IEnumerable<WorkOrderListItem> Items, int TotalCount, WorkOrderListCounts Counts)> GetListAsync(WorkOrderListRequest request, string ticketScope = "all", long? currentUserId = null)
    {
        using var connection = CreateConnection();

        var parameters = new DynamicParameters();
        parameters.Add("@Page", request.Page);
        parameters.Add("@PageSize", request.PageSize);
        parameters.Add("@StatusId", request.StatusId);
        parameters.Add("@StatusIds", request.StatusIds);
        parameters.Add("@PriorityId", request.PriorityId);
        parameters.Add("@PriorityIds", request.PriorityIds);
        parameters.Add("@CategoryId", request.CategoryId);
        parameters.Add("@CategoryIds", request.CategoryIds);
        parameters.Add("@SubCategoryId", request.SubCategoryId);
        parameters.Add("@SubCategoryIds", string.IsNullOrWhiteSpace(request.SubCategoryIds) ? null : request.SubCategoryIds);
        parameters.Add("@SubCategoryNames", string.IsNullOrWhiteSpace(request.SubCategoryNames) ? null : request.SubCategoryNames);
        parameters.Add("@TechnicianId", request.TechnicianId);
        parameters.Add("@TechnicianIds", request.TechnicianIds);
        parameters.Add("@BusinessUnitIds", request.BusinessUnitIds);
        parameters.Add("@SectionIds", request.SectionIds);
        parameters.Add("@SiteId", request.SiteId);
        parameters.Add("@CreatedById", request.CreatedById);
        parameters.Add("@CreatedByIds", string.IsNullOrWhiteSpace(request.CreatedByIds) ? null : request.CreatedByIds);
        parameters.Add("@CreatedByNames", string.IsNullOrWhiteSpace(request.CreatedByNames) ? null : request.CreatedByNames);
        parameters.Add("@RequesterIds", string.IsNullOrWhiteSpace(request.RequesterIds) ? null : request.RequesterIds);
        parameters.Add("@CreatedDateFrom", request.CreatedDateFrom);
        parameters.Add("@CreatedDateTo", request.CreatedDateTo);
        parameters.Add("@DueDateFrom", request.DueDateFrom);
        parameters.Add("@DueDateTo", request.DueDateTo);
        parameters.Add("@SearchTerm", request.SearchTerm);
        parameters.Add("@SortBy", request.SortBy);
        parameters.Add("@SortDirection", request.SortDirection);
        parameters.Add("@TicketScope", ticketScope);
        parameters.Add("@CurrentUserId", currentUserId);
        parameters.Add("@UnassignedOnly", request.UnassignedOnly ?? false);
        parameters.Add("@AssignedToMe", request.AssignedToMe ?? false);
        parameters.Add("@PendingOnly", request.PendingOnly ?? false);
        parameters.Add("@SLABreached", request.SLABreached ?? false);
        parameters.Add("@Overdue", request.Overdue ?? false);
        parameters.Add("@TotalCount", dbType: DbType.Int32, direction: ParameterDirection.Output);
        parameters.Add("@KpiTotal", dbType: DbType.Int32, direction: ParameterDirection.Output);
        parameters.Add("@KpiInProgress", dbType: DbType.Int32, direction: ParameterDirection.Output);
        parameters.Add("@KpiOpen", dbType: DbType.Int32, direction: ParameterDirection.Output);
        parameters.Add("@KpiOnHold", dbType: DbType.Int32, direction: ParameterDirection.Output);
        parameters.Add("@KpiOverdue", dbType: DbType.Int32, direction: ParameterDirection.Output);
        parameters.Add("@KpiHighPriority", dbType: DbType.Int32, direction: ParameterDirection.Output);

        var items = await connection.QueryAsync<WorkOrderListItem>(
            "usp_WorkOrder_List",
            parameters,
            commandType: CommandType.StoredProcedure
        );

        var totalCount = parameters.Get<int>("@TotalCount");
        var counts = new WorkOrderListCounts
        {
            Total        = parameters.Get<int?>("@KpiTotal") ?? 0,
            InProgress   = parameters.Get<int?>("@KpiInProgress") ?? 0,
            Open         = parameters.Get<int?>("@KpiOpen") ?? 0,
            OnHold       = parameters.Get<int?>("@KpiOnHold") ?? 0,
            Overdue      = parameters.Get<int?>("@KpiOverdue") ?? 0,
            HighPriority = parameters.Get<int?>("@KpiHighPriority") ?? 0,
        };

        return (items, totalCount, counts);
    }

    public async Task<WorkOrderDetail?> GetByIdAsync(long workOrderId, bool headerOnly = false)
    {
        // headerOnly swaps to the light SP that omits the (potentially multi-MB) DESCRIPTION,
        // so the ticket subject + meta render instantly; the body loads via GetDescriptionAsync.
        return await QueryFirstOrDefaultAsync<WorkOrderDetail>(
            headerOnly ? "usp_WorkOrder_GetHeader" : "usp_WorkOrder_GetById",
            new { WorkOrderId = workOrderId }
        );
    }

    public async Task<WorkOrderDescriptionDTO?> GetDescriptionAsync(long workOrderId)
    {
        return await QueryFirstOrDefaultAsync<WorkOrderDescriptionDTO>(
            "usp_WorkOrder_GetDescription",
            new { WorkOrderId = workOrderId }
        );
    }

    public async Task<MyCountsDTO> GetMyCountsAsync(long userId)
    {
        return await QuerySingleAsync<MyCountsDTO>(
            "usp_WorkOrder_MyCounts",
            new { UserId = userId }
        );
    }

    public async Task<IEnumerable<WorkOrderAlertDTO>> GetAlertsAsync(long? technicianId)
    {
        return await QueryAsync<WorkOrderAlertDTO>(
            "usp_WorkOrder_Alerts",
            new { TechnicianId = technicianId }
        );
    }

    public async Task AddHistoryAsync(long workOrderId, string fieldName, string action, long? byUserId)
    {
        await ExecuteAsync("usp_TicketHistory_Add",
            new { WorkOrderId = workOrderId, FieldName = fieldName, Action = action, ByUserId = byUserId });
    }

    public async Task<long> CreateAsync(CreateWorkOrderRequest request, long? assignedTechnicianId)
    {
        using var connection = CreateConnection();

        var parameters = new DynamicParameters();
        parameters.Add("@Title", request.Title);
        parameters.Add("@Description", request.Description);
        parameters.Add("@RequesterId", request.RequesterId);
        parameters.Add("@PriorityId", request.PriorityId);
        parameters.Add("@BusinessUnitId", request.BusinessUnitId);
        parameters.Add("@CategoryId", request.CategoryId);
        parameters.Add("@SubCategoryId", request.SubCategoryId);
        parameters.Add("@ItemId", request.ItemId);
        parameters.Add("@TechnicianId", assignedTechnicianId);
        parameters.Add("@SiteId", request.SiteId);
        parameters.Add("@RequestTypeId", request.RequestTypeId);
        parameters.Add("@ModeId", request.ModeId);
        parameters.Add("@CreatedBy", request.CreatedBy);
        parameters.Add("@SectionId", request.SectionId);
        parameters.Add("@FinanceTaxonomyId", request.FinanceTaxonomyId);
        parameters.Add("@NewWorkOrderId", dbType: DbType.Int64, direction: ParameterDirection.Output);

        await connection.ExecuteAsync(
            "usp_WorkOrder_Create",
            parameters,
            commandType: CommandType.StoredProcedure
        );

        return parameters.Get<long>("@NewWorkOrderId");
    }

    // Bulk create: resolve one CSV row (names) to ids + reason.
    public async Task<BulkResolveResult> ResolveBulkRowAsync(string? buCode, string? sectionCode, string? mainCat, string? subCat, string? item, string? requesterEmail)
    {
        using var connection = CreateConnection();
        var result = await connection.QueryFirstOrDefaultAsync<BulkResolveResult>(
            "usp_Finance_BulkTicket_Resolve",
            new { BUCode = buCode, SectionCode = sectionCode, MainCat = mainCat, SubCat = subCat, Item = item, RequesterEmail = requesterEmail },
            commandType: CommandType.StoredProcedure);
        return result ?? new BulkResolveResult { Reason = "Resolver returned no result" };
    }

    // Flat list of every active taxonomy combination (allowed-values reference download).
    public async Task<IEnumerable<TaxonomyFlatRow>> GetTaxonomyFlatAsync()
        => await QueryAsync<TaxonomyFlatRow>("usp_Finance_Taxonomy_Flat");

    // Fallback requester id for the uploading user (rows with no RequesterEmail).
    public async Task<long> GetDefaultRequesterIdAsync(long userId)
        => await QueryFirstOrDefaultAsync<long>("usp_Finance_DefaultRequesterForUser", new { UserId = userId });

    // All timeline events (ticket + task) for a CSV set of ticket ids (Reports timeline export).
    public async Task<IEnumerable<WorkOrderHistoryBatchRow>> GetHistoryBatchAsync(string workOrderIdsCsv)
        => await QueryAsync<WorkOrderHistoryBatchRow>("usp_WorkOrder_GetHistoryBatch", new { WorkOrderIds = workOrderIdsCsv });

    public async Task<bool> UpdateAsync(long workOrderId, UpdateWorkOrderRequest request)
    {
        var rowsAffected = await ExecuteAsync(
            "usp_WorkOrder_Update",
            new
            {
                WorkOrderId = workOrderId,
                request.Title,
                request.Description,
                request.PriorityId,
                request.CategoryId,
                request.SubCategoryId,
                request.TechnicianId,
                request.SiteId,
                request.RequestTypeId,
                request.ModeId,
                request.ModifiedBy
            }
        );
        // These SPs use SET NOCOUNT ON, so Dapper reports -1 (not the row count)
        // on success; they THROW on real failure. So "!= 0" = succeeded.
        return rowsAffected != 0;
    }

    public async Task<bool> CanCreateFinanceTicketAsync(long taxonomyId, long? businessUnitId)
        => await QueryFirstOrDefaultAsync<bool>("usp_Finance_Taxonomy_CanCreate",
            new { TaxonomyId = taxonomyId, BusinessUnitId = businessUnitId });

    public async Task<bool> ChangeTaxonomyAsync(long workOrderId, long financeTaxonomyId, long? modifiedBy)
    {
        var rows = await ExecuteAsync("usp_WorkOrder_ChangeTaxonomy",
            new { WorkOrderId = workOrderId, FinanceTaxonomyId = financeTaxonomyId, ModifiedBy = modifiedBy });
        return rows != 0;
    }

    public async Task<IEnumerable<AllowedStatusTransition>> GetAllowedStatusTransitionsAsync(long workOrderId, bool isAdmin)
        => await QueryAsync<AllowedStatusTransition>(
            "usp_WorkOrder_AllowedStatusTransitions",
            new { WorkOrderId = workOrderId, IsAdmin = isAdmin });

    public async Task<StatusTransitionValidation?> ValidateStatusTransitionAsync(long workOrderId, long toStatusId, bool isAdmin)
        => await QueryFirstOrDefaultAsync<StatusTransitionValidation>(
            "usp_WorkOrder_ValidateStatusTransition",
            new { WorkOrderId = workOrderId, ToStatusId = toStatusId, IsAdmin = isAdmin });

    public async Task<WorkOrderListResponse> ListArchiveAsync(ArchiveListRequest req)
    {
        using var connection = CreateConnection();
        var p = new DynamicParameters();
        p.Add("@Year", req.Year);
        p.Add("@SearchTerm", string.IsNullOrWhiteSpace(req.SearchTerm) ? null : req.SearchTerm.Trim());
        p.Add("@SectionIds", string.IsNullOrWhiteSpace(req.SectionIds) ? null : req.SectionIds);
        p.Add("@BusinessUnitIds", string.IsNullOrWhiteSpace(req.BusinessUnitIds) ? null : req.BusinessUnitIds);
        p.Add("@TechnicianIds", string.IsNullOrWhiteSpace(req.TechnicianIds) ? null : req.TechnicianIds);
        p.Add("@CategoryIds", string.IsNullOrWhiteSpace(req.CategoryIds) ? null : req.CategoryIds);
        p.Add("@CreatedDateFrom", req.CreatedDateFrom);
        p.Add("@CreatedDateTo", req.CreatedDateTo);
        p.Add("@Page", req.Page < 1 ? 1 : req.Page);
        p.Add("@PageSize", req.PageSize < 1 ? 20 : req.PageSize);
        p.Add("@SortBy", string.IsNullOrWhiteSpace(req.SortBy) ? "CreatedDate" : req.SortBy);
        p.Add("@SortDirection", string.Equals(req.SortDirection, "ASC", StringComparison.OrdinalIgnoreCase) ? "ASC" : "DESC");
        p.Add("@TotalCount", dbType: DbType.Int32, direction: ParameterDirection.Output);

        var items = await connection.QueryAsync<WorkOrderListItemDTO>(
            "usp_WorkOrder_ListArchive", p, commandType: CommandType.StoredProcedure);

        return new WorkOrderListResponse
        {
            Items = items.ToList(),
            TotalCount = p.Get<int>("@TotalCount"),
            Page = req.Page < 1 ? 1 : req.Page,
            PageSize = req.PageSize < 1 ? 20 : req.PageSize,
        };
    }

    public async Task<IEnumerable<ArchiveYearDTO>> GetArchiveYearsAsync()
    {
        using var connection = CreateConnection();
        return await connection.QueryAsync<ArchiveYearDTO>(
            "usp_WorkOrder_ArchiveYears", commandType: CommandType.StoredProcedure);
    }

    public async Task<UnassignedListResponse> ListUnassignedAsync(UnassignedListRequest req)
    {
        using var connection = CreateConnection();
        var p = new DynamicParameters();
        p.Add("@Page", req.Page < 1 ? 1 : req.Page);
        p.Add("@PageSize", req.PageSize < 1 ? 20 : req.PageSize);
        p.Add("@SearchTerm", req.SearchTerm);
        p.Add("@SortBy", string.IsNullOrWhiteSpace(req.SortBy) ? "CreatedDate" : req.SortBy);
        p.Add("@SortDir", string.Equals(req.SortDir, "ASC", StringComparison.OrdinalIgnoreCase) ? "ASC" : "DESC");
        p.Add("@FilteredCount",   dbType: DbType.Int32, direction: ParameterDirection.Output);
        p.Add("@TotalUnassigned", dbType: DbType.Int32, direction: ParameterDirection.Output);
        p.Add("@ReceivedToday",   dbType: DbType.Int32, direction: ParameterDirection.Output);
        p.Add("@ThisWeek",        dbType: DbType.Int32, direction: ParameterDirection.Output);
        p.Add("@AgedOver3Days",   dbType: DbType.Int32, direction: ParameterDirection.Output);
        p.Add("@OldestHours",     dbType: DbType.Int32, direction: ParameterDirection.Output);

        var items = await connection.QueryAsync<UnassignedTicketDTO>(
            "usp_WorkOrder_ListUnassigned", p, commandType: CommandType.StoredProcedure);

        return new UnassignedListResponse
        {
            Items = items.ToList(),
            FilteredCount = p.Get<int>("@FilteredCount"),
            Kpis = new UnassignedKpis
            {
                TotalUnassigned = p.Get<int>("@TotalUnassigned"),
                ReceivedToday   = p.Get<int>("@ReceivedToday"),
                ThisWeek        = p.Get<int>("@ThisWeek"),
                AgedOver3Days   = p.Get<int>("@AgedOver3Days"),
                OldestHours     = p.Get<int>("@OldestHours"),
            },
        };
    }

    public async Task EditUnassignedAsync(long workOrderId, EditUnassignedRequest req, long? actorUserId)
        => await ExecuteAsync("usp_WorkOrder_EditUnassigned",
            new { WorkOrderId = workOrderId, req.Title, req.ExternalRequesterName, req.ExternalRequesterEmail, ActorUserId = actorUserId });

    public async Task CancelUnassignedAsync(long workOrderId, string? reason, long? actorUserId)
        => await ExecuteAsync("usp_WorkOrder_CancelUnassigned",
            new { WorkOrderId = workOrderId, Reason = reason, ActorUserId = actorUserId });

    public async Task<TaxonomySlaPreviewDTO?> GetSlaPreviewAsync(long financeTaxonomyId)
        => await QueryFirstOrDefaultAsync<TaxonomySlaPreviewDTO>(
            "usp_Finance_Taxonomy_SlaPreview", new { FinanceTaxonomyId = financeTaxonomyId });

    public async Task<TriageResultDTO?> TriageAssignAsync(long workOrderId, long financeTaxonomyId, long? actorUserId, long? businessUnitId = null)
        => await QueryFirstOrDefaultAsync<TriageResultDTO>(
            "usp_WorkOrder_TriageAssign",
            new { WorkOrderId = workOrderId, FinanceTaxonomyId = financeTaxonomyId, ActorUserId = actorUserId, BusinessUnitId = businessUnitId });

    public async Task<bool> UpdateStatusAsync(long workOrderId, UpdateStatusRequest request)
    {
        var rowsAffected = await ExecuteAsync(
            "usp_WorkOrder_UpdateStatus",
            new
            {
                WorkOrderId = workOrderId,
                request.StatusId,
                request.Resolution,
                request.OnHoldReason,
                request.CancelledReason,
                request.ModifiedBy
            }
        );
        // These SPs use SET NOCOUNT ON, so Dapper reports -1 (not the row count)
        // on success; they THROW on real failure. So "!= 0" = succeeded.
        return rowsAffected != 0;
    }

    public async Task<bool> ReleaseHoldAsync(long workOrderId, long? userId)
    {
        // Validates on-hold + delegates to usp_WorkOrder_UpdateStatus (SLA resume).
        // THROWs 50041 if the ticket isn't on hold, 50042 if not found.
        var rowsAffected = await ExecuteAsync(
            "usp_WorkOrder_ReleaseHold",
            new { WorkOrderId = workOrderId, ModifiedBy = userId }
        );
        return rowsAffected != 0;
    }

    public async Task<bool> ResolveAsync(long workOrderId, string resolution, long? userId)
    {
        // Saves resolution + marks Completed via usp_WorkOrder_Resolve (THROWs 50040 if
        // open tasks remain). Decoupled from the change-status path.
        var rowsAffected = await ExecuteAsync(
            "usp_WorkOrder_Resolve",
            new { WorkOrderId = workOrderId, Resolution = resolution, ModifiedBy = userId }
        );
        return rowsAffected != 0;
    }

    public async Task<bool> AssignConsultantAsync(long workOrderId, long technicianId, long? modifiedBy = null, string? reason = null)
    {
        var rowsAffected = await ExecuteAsync(
            "usp_WorkOrder_AssignConsultant",
            new { WorkOrderId = workOrderId, TechnicianId = technicianId, ModifiedBy = modifiedBy, Reason = reason }
        );
        // These SPs use SET NOCOUNT ON, so Dapper reports -1 (not the row count)
        // on success; they THROW on real failure. So "!= 0" = succeeded.
        return rowsAffected != 0;
    }

    public async Task<long?> GetNextConsultantByCategory(long categoryId)
    {
        return await QueryFirstOrDefaultAsync<long?>(
            "usp_WorkOrder_GetNextConsultantByCategory",
            new { CategoryId = categoryId }
        );
    }

    public async Task<string?> GetRequesterEmailAsync(long workOrderId)
    {
        return await QueryFirstOrDefaultAsync<string>(
            "usp_WorkOrder_GetRequesterEmail",
            new { WorkOrderId = workOrderId }
        );
    }

    public async Task<string?> GetUserEmailAsync(long userId)
    {
        return await QueryFirstOrDefaultAsync<string>(
            "usp_User_GetEmail",
            new { UserId = userId }
        );
    }

    public async Task PauseSlaForEmailAsync(long workOrderId, long? userId)
    {
        await ExecuteAsync(
            "usp_FinanceSla_PauseForEmail",
            new { WorkOrderId = workOrderId, UserId = userId }
        );
    }

    public async Task SetOnHoldForEmailAsync(long workOrderId, long? userId)
    {
        await ExecuteAsync(
            "usp_WorkOrder_SetOnHoldForEmail",
            new { WorkOrderId = workOrderId, UserId = userId }
        );
    }

    public async Task<WorkOrderDetail?> GetBasicInfoAsync(long workOrderId)
    {
        return await GetByIdAsync(workOrderId);
    }

    public async Task<IEnumerable<WorkOrderUpdateHistoryDetail>> GetUpdateHistoryAsync(long workOrderId)
    {
        return await QueryAsync<WorkOrderUpdateHistoryDetail>(
            "usp_WorkOrder_GetUpdateHistory",
            new { WorkOrderId = workOrderId }
        );
    }

    public async Task<IEnumerable<WorkOrderOnHoldHistoryDetail>> GetOnHoldHistoryAsync(long workOrderId)
    {
        return await QueryAsync<WorkOrderOnHoldHistoryDetail>(
            "usp_WorkOrder_GetOnHoldHistory",
            new { WorkOrderId = workOrderId }
        );
    }

    public async Task<ContractTrackingResult> GetContractTrackingListAsync(long? technicianId, string? searchTerm, DateTime? createdDateFrom, DateTime? createdDateTo, int page, int pageSize, string? status = null, string? businessUnitIds = null, string? categoryNames = null, string? subCategoryNames = null)
    {
        using var connection = CreateConnection();
        var parameters = new DynamicParameters();
        parameters.Add("@TechnicianId", technicianId);
        parameters.Add("@ContractStatus", string.IsNullOrWhiteSpace(status) ? null : status);
        parameters.Add("@CategoryNames", string.IsNullOrWhiteSpace(categoryNames) ? null : categoryNames);
        parameters.Add("@SubCategoryNames", string.IsNullOrWhiteSpace(subCategoryNames) ? null : subCategoryNames);
        parameters.Add("@SearchTerm", searchTerm);
        parameters.Add("@CreatedDateFrom", createdDateFrom);
        parameters.Add("@CreatedDateTo", createdDateTo);
        parameters.Add("@BusinessUnitIds", string.IsNullOrWhiteSpace(businessUnitIds) ? null : businessUnitIds);
        parameters.Add("@Page", page);
        parameters.Add("@PageSize", pageSize);
        parameters.Add("@TotalCount", dbType: DbType.Int32, direction: ParameterDirection.Output);
        parameters.Add("@InProgressCount", dbType: DbType.Int32, direction: ParameterDirection.Output);
        parameters.Add("@OnHoldCount", dbType: DbType.Int32, direction: ParameterDirection.Output);
        parameters.Add("@ResolvedCount", dbType: DbType.Int32, direction: ParameterDirection.Output);
        parameters.Add("@OverdueCount", dbType: DbType.Int32, direction: ParameterDirection.Output);
        var items = await connection.QueryAsync<ContractTrackingItem>(
            "usp_ContractTracking_List", parameters, commandType: CommandType.StoredProcedure);
        return new ContractTrackingResult
        {
            Items = items.ToList(),
            TotalCount = parameters.Get<int>("@TotalCount"),
            InProgress = parameters.Get<int?>("@InProgressCount") ?? 0,
            OnHold = parameters.Get<int?>("@OnHoldCount") ?? 0,
            Resolved = parameters.Get<int?>("@ResolvedCount") ?? 0,
            Overdue = parameters.Get<int?>("@OverdueCount") ?? 0,
        };
    }
}
