using TicketingSystem.API.Models.DTOs;
using TicketingSystem.API.Models.Entities;

namespace TicketingSystem.API.Services.Interfaces;

public interface IWorkOrderService
{
    Task<WorkOrderListResponse> GetListAsync(WorkOrderListRequest request);
    Task<WorkOrderDetailDTO?> GetByIdAsync(long workOrderId);
    Task<long> CreateAsync(CreateWorkOrderRequest request);
    Task<bool> UpdateAsync(long workOrderId, UpdateWorkOrderRequest request);
    Task<bool> UpdateStatusAsync(long workOrderId, UpdateStatusRequest request);
    Task<bool> AssignConsultantAsync(long workOrderId, long technicianId, long? modifiedBy = null);
    Task<IEnumerable<WorkOrderUpdateHistoryDetail>> GetUpdateHistoryAsync(long workOrderId);
    Task<IEnumerable<WorkOrderOnHoldHistoryDetail>> GetOnHoldHistoryAsync(long workOrderId);
    Task<IEnumerable<ContractTrackingItem>> GetContractTrackingListAsync(long? technicianId, string? searchTerm);
}
