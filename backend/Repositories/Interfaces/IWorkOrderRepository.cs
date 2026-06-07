using TicketingSystem.API.Models.DTOs;
using TicketingSystem.API.Models.Entities;

namespace TicketingSystem.API.Repositories.Interfaces;

public interface IWorkOrderRepository
{
    Task<(IEnumerable<WorkOrderListItem> Items, int TotalCount)> GetListAsync(WorkOrderListRequest request, string ticketScope = "all", long? currentUserId = null);
    Task<WorkOrderDetail?> GetByIdAsync(long workOrderId);
    Task<long> CreateAsync(CreateWorkOrderRequest request, long? assignedTechnicianId);
    Task<bool> UpdateAsync(long workOrderId, UpdateWorkOrderRequest request);
    Task<bool> UpdateStatusAsync(long workOrderId, UpdateStatusRequest request);
    Task<bool> AssignConsultantAsync(long workOrderId, long technicianId, long? modifiedBy = null);
    Task<long?> GetNextConsultantByCategory(long categoryId);
    Task<string?> GetRequesterEmailAsync(long workOrderId);
    Task<WorkOrderDetail?> GetBasicInfoAsync(long workOrderId);
    Task<IEnumerable<WorkOrderUpdateHistoryDetail>> GetUpdateHistoryAsync(long workOrderId);
    Task<IEnumerable<WorkOrderOnHoldHistoryDetail>> GetOnHoldHistoryAsync(long workOrderId);
    Task<IEnumerable<ContractTrackingItem>> GetContractTrackingListAsync(long? technicianId, string? searchTerm);
}
