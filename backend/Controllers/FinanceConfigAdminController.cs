using System.Security.Claims;
using TicketingSystem.API.Models.DTOs;
using TicketingSystem.API.Repositories.Interfaces;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace TicketingSystem.API.Controllers;

// Admin config for the real BU-based assignment model + task approvers.
// All routes are GET (read) or POST (write/clear) only.
[ApiController]
[Route("api/admin/finance-config")]
[Authorize(Roles = "Admin")]
public class FinanceConfigAdminController : ControllerBase
{
    private readonly IFinanceConfigRepository _repo;

    public FinanceConfigAdminController(IFinanceConfigRepository repo) => _repo = repo;

    private int CurrentUserId() => int.TryParse(User.FindFirst(ClaimTypes.NameIdentifier)?.Value, out var id) ? id : 0;

    // ── Assignment ──
    [HttpGet("assignment")]
    public async Task<ActionResult<ApiResponse<IEnumerable<AssignmentMatrixRowDTO>>>> Assignment(
        [FromQuery] int? section, [FromQuery] long? bu, [FromQuery] string? search)
    {
        var rows = await _repo.ListAssignmentMatrixAsync(section, bu, search);
        return Ok(ApiResponse<IEnumerable<AssignmentMatrixRowDTO>>.Ok(rows));
    }

    // Read-only task-assignment list: every predefined task + its assignee pool.
    [HttpGet("task-assignment")]
    public async Task<ActionResult<ApiResponse<IEnumerable<TaskAssignmentRowDTO>>>> TaskAssignment()
    {
        var rows = await _repo.ListTaskAssignmentAsync();
        return Ok(ApiResponse<IEnumerable<TaskAssignmentRowDTO>>.Ok(rows));
    }

    [HttpPost("assignment/node")]
    public async Task<ActionResult<ApiResponse<bool>>> SetNodeAssignee([FromBody] SetNodeAssigneeRequest req)
    {
        await _repo.SetNodeAssigneeAsync(req.TaxonomyId, req.AssigneeUserId, req.BackupUserId);
        return Ok(ApiResponse<bool>.Ok(true, "Assignment updated"));
    }

    [HttpPost("assignment/bu")]
    public async Task<ActionResult<ApiResponse<bool>>> SetBuAssignee([FromBody] SetBuAssigneeRequest req)
    {
        await _repo.SetBuAssigneeAsync(req.SectionId, req.BusinessUnitId, req.PrimaryUserId, req.BackupUserId);
        return Ok(ApiResponse<bool>.Ok(true, "Assignment updated"));
    }

    [HttpPost("assignment/pool/add")]
    public async Task<ActionResult<ApiResponse<bool>>> AddPoolMember([FromBody] PoolMemberRequest req)
    {
        await _repo.AddPoolMemberAsync(req.TaxonomyId, req.UserId);
        return Ok(ApiResponse<bool>.Ok(true, "Added to pool"));
    }

    [HttpPost("assignment/pool/remove")]
    public async Task<ActionResult<ApiResponse<bool>>> RemovePoolMember([FromBody] PoolMemberRequest req)
    {
        await _repo.RemovePoolMemberAsync(req.TaxonomyId, req.UserId);
        return Ok(ApiResponse<bool>.Ok(true, "Removed from pool"));
    }

    // ── Approvers ──
    [HttpGet("approvers/sections")]
    public async Task<ActionResult<ApiResponse<IEnumerable<SectionApproverDTO>>>> SectionApprovers()
    {
        var rows = await _repo.ListSectionApproversAsync();
        return Ok(ApiResponse<IEnumerable<SectionApproverDTO>>.Ok(rows));
    }

    [HttpPost("approvers/section")]
    public async Task<ActionResult<ApiResponse<bool>>> SetSectionApprover([FromBody] SetSectionApproverRequest req)
    {
        await _repo.SetSectionApproverAsync(req.SectionId, req.ApproverUserId);
        return Ok(ApiResponse<bool>.Ok(true, "Approver updated"));
    }

    [HttpGet("approvers")]
    public async Task<ActionResult<ApiResponse<IEnumerable<ApproverMatrixRowDTO>>>> Approvers(
        [FromQuery] int? section, [FromQuery] long? bu, [FromQuery] string? search)
    {
        var rows = await _repo.ListApproverMatrixAsync(section, bu, search);
        return Ok(ApiResponse<IEnumerable<ApproverMatrixRowDTO>>.Ok(rows));
    }

    [HttpPost("approvers/node")]
    public async Task<ActionResult<ApiResponse<bool>>> SetNodeApprover([FromBody] SetNodeApproverRequest req)
    {
        await _repo.SetNodeApproverAsync(req.TaxonomyId, req.ApproverUserId);
        return Ok(ApiResponse<bool>.Ok(true, "Approver updated"));
    }

    // Multi-approver: add/remove one member of a section's or node's approver set.
    // Any one of the set can approve the task (load shared, not stuck on one person).
    [HttpPost("approvers/section/add")]
    public async Task<ActionResult<ApiResponse<bool>>> AddSectionApprover([FromBody] SectionApproverMemberRequest req)
    {
        await _repo.AddSectionApproverAsync(req.SectionId, req.UserId);
        return Ok(ApiResponse<bool>.Ok(true, "Approver added"));
    }

    [HttpPost("approvers/section/remove")]
    public async Task<ActionResult<ApiResponse<bool>>> RemoveSectionApprover([FromBody] SectionApproverMemberRequest req)
    {
        await _repo.RemoveSectionApproverAsync(req.SectionId, req.UserId);
        return Ok(ApiResponse<bool>.Ok(true, "Approver removed"));
    }

    [HttpPost("approvers/node/add")]
    public async Task<ActionResult<ApiResponse<bool>>> AddNodeApprover([FromBody] NodeApproverMemberRequest req)
    {
        await _repo.AddNodeApproverAsync(req.TaxonomyId, req.UserId);
        return Ok(ApiResponse<bool>.Ok(true, "Approver added"));
    }

    // GET /approvers/by-item — the task-approver pool for an item (Edit Task modal, all BUs).
    [HttpGet("approvers/by-item")]
    public async Task<ActionResult<ApiResponse<IEnumerable<PersonLiteDTO>>>> ApproversByItem(
        [FromQuery] int sectionId, [FromQuery] string mainCat, [FromQuery] string subCat, [FromQuery] string item)
        => Ok(ApiResponse<IEnumerable<PersonLiteDTO>>.Ok(
            await _repo.ListNodeApproversByItemAsync(sectionId, mainCat ?? "", subCat ?? "", item ?? "")));

    // POST /approvers/by-item/set-many — replace an item's whole task-approver pool (any one approves).
    [HttpPost("approvers/by-item/set-many")]
    public async Task<ActionResult<ApiResponse<bool>>> SetApproversByItem([FromBody] SetNodeApproversByItemRequest req)
    {
        await _repo.SetNodeApproversByItemAsync(req, CurrentUserId());
        return Ok(ApiResponse<bool>.Ok(true, "Approvers updated"));
    }

    [HttpPost("approvers/node/remove")]
    public async Task<ActionResult<ApiResponse<bool>>> RemoveNodeApprover([FromBody] NodeApproverMemberRequest req)
    {
        await _repo.RemoveNodeApproverAsync(req.TaxonomyId, req.UserId);
        return Ok(ApiResponse<bool>.Ok(true, "Approver removed"));
    }

    // ── Taxonomy admin (dynamic sections + add category/sub/item to both trees) ──
    [HttpGet("sections")]
    public async Task<ActionResult<ApiResponse<IEnumerable<FinanceSectionDTO>>>> Sections()
        => Ok(ApiResponse<IEnumerable<FinanceSectionDTO>>.Ok(await _repo.ListSectionsAsync()));

    [HttpPost("sections/add")]
    public async Task<ActionResult<ApiResponse<int>>> AddSection([FromBody] AddSectionRequest req)
    {
        var id = await _repo.AddSectionAsync(req.Code, req.Name, CurrentUserId());
        return Ok(ApiResponse<int>.Ok(id, "Section added"));
    }

    // ── Section-wise assignee-mapping health (Assignment tab warning banner) ──
    [HttpGet("assignee-health")]
    public async Task<ActionResult<ApiResponse<IEnumerable<AssigneeHealthDTO>>>> AssigneeHealth()
    {
        var sections = await _repo.ListSectionsAsync();
        var result = new List<AssigneeHealthDTO>();
        foreach (var s in sections)
        {
            var rows = await _repo.ListAssignmentMatrixAsync(s.SectionId, null, null);
            int total = 0, unmapped = 0;
            foreach (var r in rows)
            {
                total++;
                // Model-aware: AP uses round-robin pools (PoolMembers), AR/BRS/FA use a
                // single owner (PrimaryName). Unmapped only when BOTH are empty.
                if (string.IsNullOrWhiteSpace(r.PrimaryName) && string.IsNullOrWhiteSpace(r.PoolMembers))
                    unmapped++;
            }
            result.Add(new AssigneeHealthDTO { SectionId = s.SectionId, SectionCode = s.Code, Total = total, Unmapped = unmapped });
        }
        return Ok(ApiResponse<IEnumerable<AssigneeHealthDTO>>.Ok(result));
    }

    // ── Per-section "Allowed BUs" allowlist (Taxonomy section edit modal) ──
    [HttpGet("section-bus")]
    public async Task<ActionResult<ApiResponse<IEnumerable<SectionBuDTO>>>> SectionBUs([FromQuery] int sectionId)
        => Ok(ApiResponse<IEnumerable<SectionBuDTO>>.Ok(await _repo.ListSectionBUsAsync(sectionId)));

    [HttpPost("section-bus/set")]
    public async Task<ActionResult<ApiResponse<bool>>> SetSectionBU([FromBody] SetSectionBuRequest req)
    {
        await _repo.SetSectionBUAsync(req.SectionId, req.BusinessUnitId, req.IsAllowed);
        return Ok(ApiResponse<bool>.Ok(true, "Updated"));
    }

    [HttpPost("taxonomy/add")]
    public async Task<ActionResult<ApiResponse<bool>>> AddTaxonomyNode([FromBody] AddTaxonomyNodeRequest req)
    {
        var count = await _repo.AddTaxonomyNodeAsync(req, CurrentUserId());
        return Ok(ApiResponse<bool>.Ok(true, count > 1 ? $"Added to taxonomy for {count} business units" : "Added to taxonomy"));
    }

    [HttpGet("taxonomy/browse")]
    public async Task<ActionResult<ApiResponse<IEnumerable<TaxonomyNodeDTO>>>> BrowseTaxonomy([FromQuery] int sectionId, [FromQuery] string? mainCat, [FromQuery] string? subCat)
        => Ok(ApiResponse<IEnumerable<TaxonomyNodeDTO>>.Ok(await _repo.BrowseTaxonomyAsync(sectionId, mainCat, subCat)));

    // ── Predefined tasks per Item node ──
    [HttpGet("tasks")]
    public async Task<ActionResult<ApiResponse<IEnumerable<PredefinedTaskDTO>>>> PredefinedTasks([FromQuery] long taxonomyId)
        => Ok(ApiResponse<IEnumerable<PredefinedTaskDTO>>.Ok(await _repo.ListPredefinedTasksAsync(taxonomyId)));

    [HttpPost("tasks/set")]
    public async Task<ActionResult<ApiResponse<bool>>> SetPredefinedTask([FromBody] SetPredefinedTaskRequest req)
    {
        await _repo.SetPredefinedTaskAsync(req);
        return Ok(ApiResponse<bool>.Ok(true, "Task saved"));
    }

    [HttpPost("tasks/remove")]
    public async Task<ActionResult<ApiResponse<bool>>> RemovePredefinedTask([FromBody] RemovePredefinedTaskRequest req)
    {
        await _repo.RemovePredefinedTaskAsync(req.PredefinedTaskId);
        return Ok(ApiResponse<bool>.Ok(true, "Task removed"));
    }

    [HttpGet("taxonomy/resolve")]
    public async Task<ActionResult<ApiResponse<long?>>> ResolveTaxonomy([FromQuery] int sectionId, [FromQuery] long businessUnitId, [FromQuery] string mainCat, [FromQuery] string subCat, [FromQuery] string item)
        => Ok(ApiResponse<long?>.Ok(await _repo.ResolveTaxonomyAsync(sectionId, businessUnitId, mainCat, subCat, item)));

    // Item-level (BU-agnostic) tasks — no BU needed to view/edit.
    [HttpGet("tasks-by-item")]
    public async Task<ActionResult<ApiResponse<IEnumerable<PredefinedTaskDTO>>>> TasksByItem([FromQuery] int sectionId, [FromQuery] string mainCat, [FromQuery] string subCat, [FromQuery] string item)
        => Ok(ApiResponse<IEnumerable<PredefinedTaskDTO>>.Ok(await _repo.ListPredefinedTasksByItemAsync(sectionId, mainCat, subCat, item)));

    [HttpPost("tasks-by-item/set")]
    public async Task<ActionResult<ApiResponse<bool>>> SetTaskByItem([FromBody] SetTaskByItemRequest req)
    {
        await _repo.SetPredefinedTaskByItemAsync(req, CurrentUserId());
        return Ok(ApiResponse<bool>.Ok(true, "Task saved"));
    }

    [HttpPost("tasks-by-item/remove")]
    public async Task<ActionResult<ApiResponse<bool>>> RemoveTaskByItem([FromBody] RemoveTaskByItemRequest req)
    {
        await _repo.RemovePredefinedTaskByItemAsync(req, CurrentUserId());
        return Ok(ApiResponse<bool>.Ok(true, "Task removed"));
    }

    // Edit (rename / enable-disable) a category/sub-category/item node. No delete.
    [HttpPost("taxonomy/node/edit")]
    public async Task<ActionResult<ApiResponse<bool>>> EditTaxonomyNode([FromBody] EditTaxonomyNodeRequest req)
    {
        await _repo.EditTaxonomyNodeAsync(req, CurrentUserId());
        return Ok(ApiResponse<bool>.Ok(true, "Saved"));
    }

    // ── Per-item "Add Task" control (item-level, all BUs) ──
    [HttpGet("taxonomy/item/allow-tasks")]
    public async Task<ActionResult<ApiResponse<bool>>> GetItemAllowTasks([FromQuery] int sectionId, [FromQuery] string mainCat, [FromQuery] string subCat, [FromQuery] string item)
        => Ok(ApiResponse<bool>.Ok(await _repo.GetItemAllowTasksAsync(sectionId, mainCat, subCat, item)));

    [HttpPost("taxonomy/item/allow-tasks")]
    public async Task<ActionResult<ApiResponse<bool>>> SetItemAllowTasks([FromBody] SetItemAllowTasksRequest req)
    {
        await _repo.SetItemAllowTasksAsync(req.SectionId, req.MainCat, req.SubCat, req.Item, req.Allow);
        return Ok(ApiResponse<bool>.Ok(true, req.Allow ? "Task creation enabled for this item" : "Task creation disabled for this item"));
    }
}
