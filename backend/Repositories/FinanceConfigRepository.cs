using TicketingSystem.API.Configuration;
using TicketingSystem.API.Models.DTOs;
using TicketingSystem.API.Repositories.Interfaces;

namespace TicketingSystem.API.Repositories;

// SP-backed admin config for the real (BU-based) assignment model + approvers.
public class FinanceConfigRepository : BaseRepository, IFinanceConfigRepository
{
    public FinanceConfigRepository(DatabaseSettings dbSettings) : base(dbSettings) { }

    public async Task<IEnumerable<AssignmentMatrixRowDTO>> ListAssignmentMatrixAsync(int? sectionId, long? businessUnitId, string? search)
        => await QueryAsync<AssignmentMatrixRowDTO>("usp_Finance_AssignmentMatrix_List",
            new { SectionId = sectionId, BusinessUnitId = businessUnitId, Search = search });

    public async Task<IEnumerable<TaskAssignmentRowDTO>> ListTaskAssignmentAsync()
        => await QueryAsync<TaskAssignmentRowDTO>("usp_Finance_TaskAssignment_List");

    // Editable Task Assignment: set ONLY the assignee pool for ONE task row (one BU node; the
    // item-wide cascade is opt-in via ApplyToAllBus). The SP enforces the never-blank rule (throws if the pool would be empty).
    public async Task SetTaskAssigneesAsync(SetTaskAssigneesRequest req, int changedByUserId)
        => await ExecuteAsync("usp_Finance_TaskAssignment_SetAssignees", new
        {
            req.SectionId, req.MainCat, req.SubCat, req.Item, req.TaskName,
            req.PredefinedTaskId, req.ApplyToAllBus,
            AssigneeIds = string.Join(",", req.AssigneeIds ?? new List<int>()),
            ChangedByUserId = changedByUserId == 0 ? (int?)null : changedByUserId
        });

    public async Task SetNodeAssigneeAsync(long taxonomyId, long? assigneeUserId, long? backupUserId)
        => await ExecuteAsync("usp_Finance_TaxonomyOverride_Set",
            new { TaxonomyId = taxonomyId, AssigneeUserId = assigneeUserId, BackupUserId = backupUserId });

    public async Task SetBuAssigneeAsync(int sectionId, long businessUnitId, long? primaryUserId, long? backupUserId)
        => await ExecuteAsync("usp_Finance_SectionBuAssignee_Set",
            new { SectionId = sectionId, BusinessUnitId = businessUnitId, PrimaryUserId = primaryUserId, BackupUserId = backupUserId });

    public async Task AddPoolMemberAsync(long taxonomyId, int userId)
        => await ExecuteAsync("usp_Finance_TaxonomyAssignee_Add", new { TaxonomyId = taxonomyId, UserId = userId });

    public async Task RemovePoolMemberAsync(long taxonomyId, int userId)
        => await ExecuteAsync("usp_Finance_TaxonomyAssignee_Remove", new { TaxonomyId = taxonomyId, UserId = userId });

    public async Task<IEnumerable<SectionApproverDTO>> ListSectionApproversAsync()
        => await QueryAsync<SectionApproverDTO>("usp_Finance_SectionApprover_List");

    public async Task SetSectionApproverAsync(int sectionId, int? approverUserId)
        => await ExecuteAsync("usp_Finance_SectionApprover_Set",
            new { SectionId = sectionId, ApproverUserId = approverUserId });

    public async Task<IEnumerable<ApproverMatrixRowDTO>> ListApproverMatrixAsync(int? sectionId, long? businessUnitId, string? search)
        => await QueryAsync<ApproverMatrixRowDTO>("usp_Finance_ApproverMatrix_List",
            new { SectionId = sectionId, BusinessUnitId = businessUnitId, Search = search });

    public async Task SetNodeApproverAsync(long taxonomyId, int? approverUserId)
        => await ExecuteAsync("usp_Finance_TaxonomyApprover_Set",
            new { TaxonomyId = taxonomyId, ApproverUserId = approverUserId });

    public async Task AddSectionApproverAsync(int sectionId, int userId)
        => await ExecuteAsync("usp_Finance_SectionApprover_Add", new { SectionId = sectionId, ApproverUserId = userId });

    public async Task RemoveSectionApproverAsync(int sectionId, int userId)
        => await ExecuteAsync("usp_Finance_SectionApprover_Remove", new { SectionId = sectionId, ApproverUserId = userId });

    public async Task AddNodeApproverAsync(long taxonomyId, int userId)
        => await ExecuteAsync("usp_Finance_TaxonomyApprover_Add", new { TaxonomyId = taxonomyId, ApproverUserId = userId });

    public async Task RemoveNodeApproverAsync(long taxonomyId, int userId)
        => await ExecuteAsync("usp_Finance_TaxonomyApprover_Remove", new { TaxonomyId = taxonomyId, ApproverUserId = userId });

    public async Task<IEnumerable<FinanceSectionDTO>> ListSectionsAsync()
        => await QueryAsync<FinanceSectionDTO>("usp_Finance_Section_List");

    public async Task<IEnumerable<SectionBuDTO>> ListSectionBUsAsync(int sectionId)
        => await QueryAsync<SectionBuDTO>("usp_Finance_SectionBU_List", new { SectionId = sectionId });

    public async Task SetSectionBUAsync(int sectionId, long businessUnitId, bool isAllowed)
        => await ExecuteAsync("usp_Finance_SectionBU_Set",
            new { SectionId = sectionId, BusinessUnitId = businessUnitId, IsAllowed = isAllowed });

    public async Task<int> AddSectionAsync(string code, string? name, int changedByUserId)
    {
        var rows = await QueryAsync<FinanceSectionDTO>("usp_Finance_Section_Add",
            new { Code = code, Name = name, ChangedByUserId = changedByUserId == 0 ? (int?)null : changedByUserId });
        return rows.FirstOrDefault()?.SectionId ?? 0;
    }

    public async Task<int> AddTaxonomyNodeAsync(AddTaxonomyNodeRequest req, int changedByUserId)
    {
        // Multi-BU: create the same node once per selected BU (distinct, ignoring 0s).
        // Falls back to the single BusinessUnitId when no list is supplied.
        var buIds = (req.BusinessUnitIds != null && req.BusinessUnitIds.Count > 0)
            ? req.BusinessUnitIds.Where(x => x > 0).Distinct().ToList()
            : new List<long> { req.BusinessUnitId };
        var added = 0;
        foreach (var buId in buIds)
        {
            await ExecuteAsync("usp_Finance_Taxonomy_AddNode", new
            {
                req.SectionId, BusinessUnitId = buId, req.MainCatName, req.SubCatName, req.ItemName,
                req.SlaDays, req.AttachmentsRequired,
                ChangedByUserId = changedByUserId == 0 ? (int?)null : changedByUserId
            });
            added++;
        }
        return added;
    }

    public async Task<IEnumerable<TaxonomyNodeDTO>> BrowseTaxonomyAsync(int sectionId, string? mainCat, string? subCat)
        => await QueryAsync<TaxonomyNodeDTO>("usp_Finance_Taxonomy_Browse", new { SectionId = sectionId, MainCat = mainCat, SubCat = subCat });

    public async Task<IEnumerable<PredefinedTaskDTO>> ListPredefinedTasksAsync(long taxonomyId)
        => await QueryAsync<PredefinedTaskDTO>("usp_Finance_PredefinedTask_List", new { TaxonomyId = taxonomyId });

    public async Task SetPredefinedTaskAsync(SetPredefinedTaskRequest req)
        => await ExecuteAsync("usp_Finance_PredefinedTask_Set", new
        {
            req.PredefinedTaskId, req.TaxonomyId, req.TaskName, req.IsMandatory,
            req.AutoCreate, req.RequiresApproval, req.AttachmentsRequired, req.SlaDays, req.Priority, req.AttachmentsHint
        });

    public async Task RemovePredefinedTaskAsync(int predefinedTaskId)
        => await ExecuteAsync("usp_Finance_PredefinedTask_Remove", new { PredefinedTaskId = predefinedTaskId });

    public async Task<long?> ResolveTaxonomyAsync(int sectionId, long businessUnitId, string mainCat, string subCat, string item)
        => await QueryFirstOrDefaultAsync<long?>("usp_Finance_Taxonomy_Resolve",
            new { SectionId = sectionId, BusinessUnitId = businessUnitId, MainCat = mainCat, SubCat = subCat, Item = item });

    public async Task<IEnumerable<PredefinedTaskDTO>> ListPredefinedTasksByItemAsync(int sectionId, string mainCat, string subCat, string item)
        => await QueryAsync<PredefinedTaskDTO>("usp_Finance_PredefinedTask_ListByItem",
            new { SectionId = sectionId, MainCat = mainCat, SubCat = subCat, Item = item });

    public async Task SetPredefinedTaskByItemAsync(SetTaskByItemRequest req, int changedByUserId)
        => await ExecuteAsync("usp_Finance_PredefinedTask_SetByItem", new
        {
            req.SectionId, req.MainCat, req.SubCat, req.Item, req.PrevTaskName, req.TaskName,
            req.IsMandatory, req.AutoCreate, req.RequiresApproval, req.AttachmentsRequired,
            req.SlaDays, req.Priority, req.AssigneeIds,
            ChangedByUserId = changedByUserId == 0 ? (int?)null : changedByUserId
        });

    public async Task RemovePredefinedTaskByItemAsync(RemoveTaskByItemRequest req, int changedByUserId)
        => await ExecuteAsync("usp_Finance_PredefinedTask_RemoveByItem",
            new { req.SectionId, req.MainCat, req.SubCat, req.Item, req.TaskName, ChangedByUserId = changedByUserId == 0 ? (int?)null : changedByUserId });

    // Per-item Add Task control (BU-agnostic, applies to all BU nodes for the item).
    public async Task<bool> GetItemAllowTasksAsync(int sectionId, string mainCat, string subCat, string item)
        => await QueryFirstOrDefaultAsync<bool>("usp_Finance_Taxonomy_GetAllowTasks",
            new { SectionId = sectionId, MainCat = mainCat, SubCat = subCat, Item = item });

    public async Task SetItemAllowTasksAsync(int sectionId, string mainCat, string subCat, string item, bool allow)
        => await ExecuteAsync("usp_Finance_Taxonomy_SetAllowTasks",
            new { SectionId = sectionId, MainCat = mainCat, SubCat = subCat, Item = item, Allow = allow });

    public async Task EditTaxonomyNodeAsync(EditTaxonomyNodeRequest req, int changedByUserId)
        => await ExecuteAsync("usp_Finance_TaxonomyNode_Edit", new
        {
            req.SectionId, req.Level, req.MainCat, req.SubCat, req.Item, req.NewName, req.IsActive,
            req.AttachmentsRequired,
            ChangedByUserId = changedByUserId == 0 ? (int?)null : changedByUserId
        });

    // Item-level task-approver pool (Edit Task modal). Any one of the pool can approve.
    public async Task<IEnumerable<PersonLiteDTO>> ListNodeApproversByItemAsync(int sectionId, string mainCat, string subCat, string item)
        => await QueryAsync<PersonLiteDTO>("usp_Finance_TaxonomyApprover_ListByItem",
            new { SectionId = sectionId, MainCat = mainCat, SubCat = subCat, Item = item });

    public async Task SetNodeApproversByItemAsync(SetNodeApproversByItemRequest req, int changedByUserId)
        => await ExecuteAsync("usp_Finance_TaxonomyApprover_SetManyByItem", new
        {
            req.SectionId, req.MainCat, req.SubCat, req.Item,
            UserIds = string.Join(",", req.UserIds ?? new List<int>()),
            ChangedByUserId = changedByUserId == 0 ? (int?)null : changedByUserId
        });
}
