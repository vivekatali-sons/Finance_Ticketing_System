using TicketingSystem.API.Models.DTOs;

namespace TicketingSystem.API.Repositories.Interfaces;

// SP-backed admin config for the real (BU-based) assignment model + approvers.
public interface IFinanceConfigRepository
{
    Task<IEnumerable<AssignmentMatrixRowDTO>> ListAssignmentMatrixAsync(int? sectionId, long? businessUnitId, string? search);
    Task<IEnumerable<TaskAssignmentRowDTO>> ListTaskAssignmentAsync();
    Task SetTaskAssigneesAsync(SetTaskAssigneesRequest req, int changedByUserId);
    Task SetNodeAssigneeAsync(long taxonomyId, long? assigneeUserId, long? backupUserId);
    Task SetBuAssigneeAsync(int sectionId, long businessUnitId, long? primaryUserId, long? backupUserId);
    Task AddPoolMemberAsync(long taxonomyId, int userId);
    Task RemovePoolMemberAsync(long taxonomyId, int userId);

    Task<IEnumerable<SectionApproverDTO>> ListSectionApproversAsync();
    Task SetSectionApproverAsync(int sectionId, int? approverUserId);
    Task<IEnumerable<ApproverMatrixRowDTO>> ListApproverMatrixAsync(int? sectionId, long? businessUnitId, string? search);
    Task SetNodeApproverAsync(long taxonomyId, int? approverUserId);
    // Multi-approver set membership (any one of the set can approve a task).
    Task AddSectionApproverAsync(int sectionId, int userId);
    Task RemoveSectionApproverAsync(int sectionId, int userId);
    Task AddNodeApproverAsync(long taxonomyId, int userId);
    Task RemoveNodeApproverAsync(long taxonomyId, int userId);

    // Taxonomy admin: sections + add a category/sub/item leaf to both trees.
    Task<IEnumerable<FinanceSectionDTO>> ListSectionsAsync();
    Task<int> AddSectionAsync(string code, string? name, int changedByUserId);
    // Per-section "Allowed BUs" allowlist (drives Create Ticket section visibility).
    Task<IEnumerable<SectionBuDTO>> ListSectionBUsAsync(int sectionId);
    Task SetSectionBUAsync(int sectionId, long businessUnitId, bool isAllowed);
    Task<int> AddTaxonomyNodeAsync(AddTaxonomyNodeRequest req, int changedByUserId);
    // BU-agnostic drill-down browse (distinct names at a level across all BUs).
    Task<IEnumerable<TaxonomyNodeDTO>> BrowseTaxonomyAsync(int sectionId, string? mainCat, string? subCat);

    // Predefined tasks per Item node (CRUD; auto-create + approval are per-task flags).
    Task<IEnumerable<PredefinedTaskDTO>> ListPredefinedTasksAsync(long taxonomyId);
    Task SetPredefinedTaskAsync(SetPredefinedTaskRequest req);
    Task RemovePredefinedTaskAsync(int predefinedTaskId);
    Task<long?> ResolveTaxonomyAsync(int sectionId, long businessUnitId, string mainCat, string subCat, string item);
    // Item-level (BU-agnostic) task management.
    Task<IEnumerable<PredefinedTaskDTO>> ListPredefinedTasksByItemAsync(int sectionId, string mainCat, string subCat, string item);
    Task SetPredefinedTaskByItemAsync(SetTaskByItemRequest req, int changedByUserId);
    Task RemovePredefinedTaskByItemAsync(RemoveTaskByItemRequest req, int changedByUserId);
    Task EditTaxonomyNodeAsync(EditTaxonomyNodeRequest req, int changedByUserId);
    /// <summary>Whether the item allows task creation (Add Task button). False if any BU node for the item is off.</summary>
    Task<bool> GetItemAllowTasksAsync(int sectionId, string mainCat, string subCat, string item);
    /// <summary>Enable/disable Add Task for an item across all its BU nodes.</summary>
    Task SetItemAllowTasksAsync(int sectionId, string mainCat, string subCat, string item, bool allow);
    Task<IEnumerable<PersonLiteDTO>> ListNodeApproversByItemAsync(int sectionId, string mainCat, string subCat, string item);
    Task SetNodeApproversByItemAsync(SetNodeApproversByItemRequest req, int changedByUserId);
}
