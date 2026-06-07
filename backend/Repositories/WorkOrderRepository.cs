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

    public async Task<(IEnumerable<WorkOrderListItem> Items, int TotalCount)> GetListAsync(WorkOrderListRequest request, string ticketScope = "all", long? currentUserId = null)
    {
        using var connection = CreateConnection();

        var parameters = new DynamicParameters();
        parameters.Add("@Page", request.Page);
        parameters.Add("@PageSize", request.PageSize);
        parameters.Add("@StatusId", request.StatusId);
        parameters.Add("@StatusIds", request.StatusIds);
        parameters.Add("@PriorityId", request.PriorityId);
        parameters.Add("@CategoryId", request.CategoryId);
        parameters.Add("@SubCategoryId", request.SubCategoryId);
        parameters.Add("@TechnicianId", request.TechnicianId);
        parameters.Add("@SiteId", request.SiteId);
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
        parameters.Add("@PendingOnly", request.PendingOnly ?? false);
        parameters.Add("@SLABreached", request.SLABreached ?? false);
        parameters.Add("@Overdue", request.Overdue ?? false);
        parameters.Add("@TotalCount", dbType: DbType.Int32, direction: ParameterDirection.Output);

        var items = await connection.QueryAsync<WorkOrderListItem>(
            "usp_WorkOrder_List",
            parameters,
            commandType: CommandType.StoredProcedure
        );

        var totalCount = parameters.Get<int>("@TotalCount");

        return (items, totalCount);
    }

    public async Task<WorkOrderDetail?> GetByIdAsync(long workOrderId)
    {
        return await QueryFirstOrDefaultAsync<WorkOrderDetail>(
            "usp_WorkOrder_GetById",
            new { WorkOrderId = workOrderId }
        );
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
        parameters.Add("@NewWorkOrderId", dbType: DbType.Int64, direction: ParameterDirection.Output);

        await connection.ExecuteAsync(
            "usp_WorkOrder_Create",
            parameters,
            commandType: CommandType.StoredProcedure
        );

        return parameters.Get<long>("@NewWorkOrderId");
    }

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
        return rowsAffected > 0;
    }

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
        return rowsAffected > 0;
    }

    public async Task<bool> AssignConsultantAsync(long workOrderId, long technicianId, long? modifiedBy = null)
    {
        var rowsAffected = await ExecuteAsync(
            "usp_WorkOrder_AssignConsultant",
            new { WorkOrderId = workOrderId, TechnicianId = technicianId, ModifiedBy = modifiedBy }
        );
        return rowsAffected > 0;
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

    public async Task<IEnumerable<ContractTrackingItem>> GetContractTrackingListAsync(long? technicianId, string? searchTerm)
    {
        return await QueryAsync<ContractTrackingItem>(
            "usp_ContractTracking_List",
            new { TechnicianId = technicianId, ContractStatus = (string?)null, SearchTerm = searchTerm }
        );
    }
}
