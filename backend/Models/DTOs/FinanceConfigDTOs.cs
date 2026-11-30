namespace TicketingSystem.API.Models.DTOs;

// ── Assignment matrix (per-node for AP/AR, per-BU for BRS/FA) ──
public class AssignmentMatrixRowDTO
{
    public string EditScope { get; set; } = "node";   // 'node' | 'bu'
    public long? TaxonomyId { get; set; }
    public int SectionId { get; set; }
    public string? SectionCode { get; set; }
    public long? BusinessUnitId { get; set; }
    public string? BUCode { get; set; }
    public string? BusinessUnitName { get; set; }
    public string? MainCatName { get; set; }
    public string? SubCatName { get; set; }
    public string? ItemName { get; set; }
    public int? PrimaryUserId { get; set; }
    public string? PrimaryName { get; set; }
    public int? BackupUserId { get; set; }
    public string? BackupName { get; set; }
    public string? Source { get; set; }               // 'node' | 'bu' | 'pool' | 'none'
    public string? PoolMembers { get; set; }           // "uid:name|uid:name" for pool rows (AP)
}

// ── Task assignment (per predefined task, with its assignee pool) ──
public class TaskAssignmentRowDTO
{
    public int SectionId { get; set; }
    public string? SectionCode { get; set; }
    public long? BusinessUnitId { get; set; }
    public string? BUCode { get; set; }
    public string? BusinessUnitName { get; set; }
    public string? MainCatName { get; set; }
    public string? SubCatName { get; set; }
    public string? ItemName { get; set; }
    public int PredefinedTaskId { get; set; }
    public string? TaskName { get; set; }
    public int SeqNo { get; set; }
    public bool IsMandatory { get; set; }
    public bool RequiresApproval { get; set; }
    public bool AutoCreate { get; set; }
    public string? SlaText { get; set; }
    public string? Priority { get; set; }
    public string? Assignees { get; set; }       // " | "-joined pool names
    public int AssigneeCount { get; set; }
    public string? AssigneeIds { get; set; }      // CSV of assignee user ids (seeds the inline editor)
}

// Editable Task Assignment: set ONLY the assignee pool of ONE predefined task (one BU node).
// Gated to Admin/Manager/Supervisor. Must keep at least one assignee. Cascade is opt-in only.
public class SetTaskAssigneesRequest
{
    // The Assignment-tab row being edited (one BU node). Required unless ApplyToAllBus.
    public int? PredefinedTaskId { get; set; }
    // Explicit opt-in for the item-wide cascade across every BU node (never the default).
    public bool ApplyToAllBus { get; set; } = false;
    public int SectionId { get; set; }
    public string MainCat { get; set; } = "";
    public string SubCat { get; set; } = "";
    public string Item { get; set; } = "";
    public string TaskName { get; set; } = "";
    public List<int> AssigneeIds { get; set; } = new();
}

public class PoolMemberRequest
{
    public long TaxonomyId { get; set; }
    public int UserId { get; set; }
}

public class SetNodeAssigneeRequest
{
    public long TaxonomyId { get; set; }
    public long? AssigneeUserId { get; set; }
    public long? BackupUserId { get; set; }
}

public class SetBuAssigneeRequest
{
    public int SectionId { get; set; }
    public long BusinessUnitId { get; set; }
    public long? PrimaryUserId { get; set; }
    public long? BackupUserId { get; set; }
}

// ── Approvers (section default + per-node override) ──
public class SectionApproverDTO
{
    public int SectionId { get; set; }
    public string? SectionCode { get; set; }
    public int? ApproverUserId { get; set; }
    public string? ApproverName { get; set; }
    public string? Email { get; set; }
    // Multi-approver: "uid:name|uid:name" set of approvers for this section (any one can approve).
    public string? Approvers { get; set; }
}

public class SetSectionApproverRequest
{
    public int SectionId { get; set; }
    public int? ApproverUserId { get; set; }
}

// Add/remove a single member of a section's or node's approver set.
public class SectionApproverMemberRequest
{
    public int SectionId { get; set; }
    public int UserId { get; set; }
}

public class ApproverMatrixRowDTO
{
    public long TaxonomyId { get; set; }
    public int SectionId { get; set; }
    public string? SectionCode { get; set; }
    public long? BusinessUnitId { get; set; }
    public string? BUCode { get; set; }
    public string? BusinessUnitName { get; set; }
    public string? MainCatName { get; set; }
    public string? SubCatName { get; set; }
    public string? ItemName { get; set; }
    public int? ApproverUserId { get; set; }
    public string? ApproverName { get; set; }
    public string? Source { get; set; }               // 'node' | 'section' | 'none'
    public bool HasNodeOverride { get; set; }
    // Multi-approver: resolved set "uid:name|uid:name" (node override set, else section set).
    public string? ApproverMembers { get; set; }
}

public class SetNodeApproverRequest
{
    public long TaxonomyId { get; set; }
    public int? ApproverUserId { get; set; }
}

public class NodeApproverMemberRequest
{
    public long TaxonomyId { get; set; }
    public int UserId { get; set; }
}

// ── Taxonomy admin (sections + add category/sub/item to both trees) ──
// FinanceSectionDTO (SectionId/Code/Name) is reused from CommonDTOs.
public class AddSectionRequest
{
    public string Code { get; set; } = string.Empty;
    public string? Name { get; set; }
}

// One row per business unit, flagged whether it's allowed in a given section
// (the per-section "Allowed BUs" editor). Drives Create Ticket's section visibility.
public class SectionBuDTO
{
    public long BusinessUnitId { get; set; }
    public string Code { get; set; } = string.Empty;
    public string Name { get; set; } = string.Empty;
    public bool IsAllowed { get; set; }
}

public class SetSectionBuRequest
{
    public int SectionId { get; set; }
    public long BusinessUnitId { get; set; }
    public bool IsAllowed { get; set; }
}

// Section-wise assignee-mapping health for the Assignment-tab warning banner.
// Unmapped = a node with no resolvable assignee (no owner/primary AND no round-robin
// pool member), so a ticket raised there would land unassigned.
public class AssigneeHealthDTO
{
    public int SectionId { get; set; }
    public string SectionCode { get; set; } = string.Empty;
    public int Total { get; set; }
    public int Unmapped { get; set; }
}

public class AddTaxonomyNodeRequest
{
    public int SectionId { get; set; }
    public long BusinessUnitId { get; set; }
    // Multi-BU add: when supplied (non-empty), the node is created once per BU in the list.
    // Falls back to the single BusinessUnitId above when null/empty (back-compat).
    public List<long>? BusinessUnitIds { get; set; }
    public string MainCatName { get; set; } = string.Empty;
    public string SubCatName { get; set; } = string.Empty;
    public string ItemName { get; set; } = string.Empty;
    public int? SlaDays { get; set; }
    public bool AttachmentsRequired { get; set; }
}

// ── Predefined tasks per Item node (auto-create + approval are per-task flags) ──
public class PredefinedTaskDTO
{
    public int PredefinedTaskId { get; set; }
    public long TaxonomyId { get; set; }
    public string TaskName { get; set; } = string.Empty;
    public bool IsMandatory { get; set; }
    public bool AutoCreate { get; set; }
    public bool RequiresApproval { get; set; }
    public bool AttachmentsRequired { get; set; }
    public int SeqNo { get; set; }
    public string? SlaText { get; set; }
    public int SlaDays { get; set; }
    public string? Priority { get; set; }
    public string? AttachmentsHint { get; set; }
    public string? Assignees { get; set; }    // comma names, for avatar chips
    public string? AssigneeIds { get; set; }  // comma user ids, to seed the picker
}

public class SetPredefinedTaskRequest
{
    public int? PredefinedTaskId { get; set; }
    public long TaxonomyId { get; set; }
    public string TaskName { get; set; } = string.Empty;
    public bool IsMandatory { get; set; } = true;
    public bool AutoCreate { get; set; }
    public bool RequiresApproval { get; set; }
    public bool AttachmentsRequired { get; set; }
    public int SlaDays { get; set; }
    public string? Priority { get; set; }
    public string? AttachmentsHint { get; set; }
}

public class RemovePredefinedTaskRequest { public int PredefinedTaskId { get; set; } }

// Item-level (BU-agnostic) task management — applies across all the item's BU nodes.
public class SetTaskByItemRequest
{
    public int SectionId { get; set; }
    public string MainCat { get; set; } = string.Empty;
    public string SubCat { get; set; } = string.Empty;
    public string Item { get; set; } = string.Empty;
    public string? PrevTaskName { get; set; }
    public string TaskName { get; set; } = string.Empty;
    public bool IsMandatory { get; set; } = true;
    public bool AutoCreate { get; set; }
    public bool RequiresApproval { get; set; }
    public bool AttachmentsRequired { get; set; }
    public int SlaDays { get; set; }
    public string? Priority { get; set; }
    // CSV of user ids for the task's assignee pool. null = leave untouched, "" = clear.
    public string? AssigneeIds { get; set; }
}

// Set an item's whole task-approver pool at once (Edit Task modal). Any one can approve.
public class SetNodeApproversByItemRequest
{
    public int SectionId { get; set; }
    public string MainCat { get; set; } = string.Empty;
    public string SubCat { get; set; } = string.Empty;
    public string Item { get; set; } = string.Empty;
    public List<int> UserIds { get; set; } = new();
}

public class PersonLiteDTO
{
    public int UserId { get; set; }
    public string FullName { get; set; } = string.Empty;
}

public class RemoveTaskByItemRequest
{
    public int SectionId { get; set; }
    public string MainCat { get; set; } = string.Empty;
    public string SubCat { get; set; } = string.Empty;
    public string Item { get; set; } = string.Empty;
    public string TaskName { get; set; } = string.Empty;
}

// Toggle whether an item allows task creation (the Add Task button), across all its BU nodes.
public class SetItemAllowTasksRequest
{
    public int SectionId { get; set; }
    public string MainCat { get; set; } = string.Empty;
    public string SubCat { get; set; } = string.Empty;
    public string Item { get; set; } = string.Empty;
    public bool Allow { get; set; }
}

// Edit (rename / enable-disable) a Category / Sub-Category / Item node. No delete.
public class EditTaxonomyNodeRequest
{
    public int SectionId { get; set; }
    public string Level { get; set; } = "cat";   // 'cat' | 'sub' | 'item'
    public string MainCat { get; set; } = string.Empty;
    public string? SubCat { get; set; }
    public string? Item { get; set; }
    public string? NewName { get; set; }
    public bool? IsActive { get; set; }
    // Gates attachments at TICKET CREATION for this node and every leaf beneath it.
    // null = not part of this edit, so a rename never clobbers the flag.
    public bool? AttachmentsRequired { get; set; }
}

// One node in the admin taxonomy miller-column. AnyRequired/AllRequired are the MIN/MAX
// rollup over the node's leaves, so the tree can show required / optional / MIXED honestly:
// a "category" is a virtual grouping over many rows (one per item x business unit).
public class TaxonomyNodeDTO
{
    public string Name { get; set; } = string.Empty;
    public int AnyRequired { get; set; }
    public int AllRequired { get; set; }
}
