using System.Security.Claims;
using TicketingSystem.API.Middleware;
using TicketingSystem.API.Models.DTOs;
using TicketingSystem.API.Models.Entities;
using TicketingSystem.API.Repositories.Interfaces;
using TicketingSystem.API.Services;
using TicketingSystem.API.Services.Interfaces;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;

namespace TicketingSystem.API.Controllers;

[ApiController]
[Route("api/tasks")]
[Authorize]
public class TaskController : ControllerBase
{
    private readonly IFinanceTaskRepository _repo;
    private readonly INotificationService _notify;
    private readonly IWorkOrderRepository _workOrders;
    private readonly IPermissionRepository _perms;
    private readonly AttachmentPolicy _attachmentPolicy;

    public TaskController(IFinanceTaskRepository repo, INotificationService notify, IWorkOrderRepository workOrders, IPermissionRepository perms, AttachmentPolicy attachmentPolicy)
    {
        _repo = repo;
        _notify = notify;
        _workOrders = workOrders;
        _perms = perms;
        _attachmentPolicy = attachmentPolicy;
    }

    // Closed (3) / Cancelled (602) tickets are locked: no tasks can be added.
    private async Task<bool> IsParentLockedAsync(long workOrderId)
    {
        var wo = await _workOrders.GetByIdAsync(workOrderId);
        return wo != null && (wo.StatusId == 3 || wo.StatusId == 602);
    }

    private int CurrentUserId()
    {
        var c = User.FindFirst(ClaimTypes.NameIdentifier)?.Value;
        return int.TryParse(c, out var id) ? id : 0;
    }

    // Admins can approve any task; everyone else only what's routed to them.
    private bool IsAdmin() => User.IsInRole("Admin") || User.FindFirst(ClaimTypes.Role)?.Value == "Admin";

    // Post-action notifications are best-effort: re-fetch the task for its
    // resolved assignee/approver/email and never let a notification failure
    // turn a successful task action into an error.
    private async Task NotifyAssignedAsync(long taskId)
    {
        try { var t = await _repo.GetByIdAsync(taskId); if (t != null) await _notify.NotifyTaskAssignedAsync(t); }
        catch { /* best-effort */ }
    }
    private async Task NotifyOnHoldAsync(long taskId, string? reason)
    {
        try { var t = await _repo.GetByIdAsync(taskId); if (t != null) await _notify.NotifyTaskOnHoldAsync(t, reason); }
        catch { /* best-effort */ }
    }
    private async Task NotifyApprovalRequiredAsync(long taskId)
    {
        try { var t = await _repo.GetByIdAsync(taskId); if (t != null && t.Status == "Awaiting Approval") await _notify.NotifyApprovalRequiredAsync(t); }
        catch { /* best-effort */ }
    }
    private async Task NotifyDecisionAsync(long taskId, bool approved, string? remarks)
    {
        try { var t = await _repo.GetByIdAsync(taskId); if (t != null) await _notify.NotifyApprovalDecisionAsync(t, approved, remarks); }
        catch { /* best-effort */ }
    }

    // POST /api/tasks — create a task on a parent ticket
    [HttpPost]
    public async Task<ActionResult<ApiResponse<long>>> Create([FromBody] CreateTaskRequest request)
    {
        if (string.IsNullOrWhiteSpace(request.Title))
            return BadRequest(ApiResponse<long>.Fail("Title is required."));
        if (request.ParentWorkOrderId <= 0)
            return BadRequest(ApiResponse<long>.Fail("Parent ticket is required."));
        var parent = await _workOrders.GetByIdAsync(request.ParentWorkOrderId);
        if (parent != null && (parent.StatusId == 3 || parent.StatusId == 602))
            return BadRequest(ApiResponse<long>.Fail("This ticket is closed or cancelled. Tasks cannot be added."));
        // "Add Tasks if enabled for the item": the per-item AllowTaskCreation flag gates
        // the ticket-side button AND task creation server-side.
        if (parent != null && !parent.AllowTaskCreation)
            return BadRequest(ApiResponse<long>.Fail("Task creation is disabled for this item."));
        // Assignee is optional: when omitted the task auto-assigns by round-robin
        // from the item's pool (server-side).

        try
        {
            var newId = await _repo.CreateAsync(
                request.ParentWorkOrderId, request.Title, request.Description,
                request.CategoryId, request.SubCategoryId, request.ItemId, request.FinanceTaxonomyId,
                request.AssignedToUserId, CurrentUserId(), request.DueDate, request.RequiresApproval);
            await NotifyAssignedAsync(newId);
            return Ok(ApiResponse<long>.Ok(newId, "Task created"));
        }
        catch (SqlException ex) when (ex.Number is 50030 or 50031)
        {
            return NotFound(ApiResponse<long>.Fail(ex.Message));
        }
    }

    // GET /api/tasks/{id}
    [HttpGet("{taskId}")]
    public async Task<ActionResult<ApiResponse<FinanceTask>>> GetById(long taskId)
    {
        var task = await _repo.GetByIdAsync(taskId);
        if (task == null) return NotFound(ApiResponse<FinanceTask>.Fail("Task not found."));
        return Ok(ApiResponse<FinanceTask>.Ok(task));
    }

    // GET /api/tasks/by-ticket/{workOrderId}
    [HttpGet("by-ticket/{workOrderId}")]
    public async Task<ActionResult<ApiResponse<IEnumerable<FinanceTask>>>> ListByTicket(long workOrderId)
    {
        var result = await _repo.ListByTicketAsync(workOrderId);
        return Ok(ApiResponse<IEnumerable<FinanceTask>>.Ok(result));
    }

    // GET /api/tasks/predefined-options/{workOrderId} — optional predefined tasks
    // for the ticket's taxonomy node that haven't been added yet (one-click add).
    [HttpGet("predefined-options/{workOrderId}")]
    public async Task<ActionResult<ApiResponse<IEnumerable<PredefinedTaskOption>>>> PredefinedOptions(long workOrderId)
    {
        var result = await _repo.ListPredefinedOptionsAsync(workOrderId);
        return Ok(ApiResponse<IEnumerable<PredefinedTaskOption>>.Ok(result));
    }

    // GET /api/tasks/predefined-all/{workOrderId} — EVERY task configured for the
    // ticket's item (the Add Task modal dropdown; allows adding another instance).
    [HttpGet("predefined-all/{workOrderId}")]
    public async Task<ActionResult<ApiResponse<IEnumerable<PredefinedTaskOption>>>> PredefinedAll(long workOrderId)
    {
        var result = await _repo.ListAllPredefinedForTicketAsync(workOrderId);
        return Ok(ApiResponse<IEnumerable<PredefinedTaskOption>>.Ok(result));
    }

    // POST /api/tasks/predefined/{predefinedTaskId}/add?workOrderId= — spawn a
    // predefined (optional) task from its template onto the ticket.
    [HttpPost("predefined/{predefinedTaskId}/add")]
    public async Task<ActionResult<ApiResponse<long>>> AddPredefined(int predefinedTaskId, [FromQuery] long workOrderId, [FromBody] AddPredefinedTaskRequest? body = null)
    {
        if (workOrderId <= 0)
            return BadRequest(ApiResponse<long>.Fail("Parent ticket is required."));
        var newId = await _repo.SpawnPredefinedAsync(predefinedTaskId, workOrderId, CurrentUserId(), body?.Remarks);
        if (newId <= 0)
            return BadRequest(ApiResponse<long>.Fail("Predefined task not found or inactive."));
        await NotifyAssignedAsync(newId);
        return Ok(ApiResponse<long>.Ok(newId, "Task added"));
    }

    // GET /api/tasks/mine — tasks assigned to the current user (server-side paged)
    [HttpGet("mine")]
    public async Task<ActionResult<ApiResponse<FinanceTaskListResponse>>> Mine(
        [FromQuery] string? status, [FromQuery] string? search, [FromQuery] int page = 1, [FromQuery] int pageSize = 20)
    {
        var (items, total) = await _repo.ListByAssigneeAsync(CurrentUserId(), status, search, page, pageSize);
        return Ok(ApiResponse<FinanceTaskListResponse>.Ok(new FinanceTaskListResponse
        {
            Items = items.ToList(), TotalCount = total, Page = page, PageSize = pageSize,
        }));
    }

    // GET /api/tasks/created-by-me — tasks created by the current user (server-side paged)
    [HttpGet("created-by-me")]
    public async Task<ActionResult<ApiResponse<FinanceTaskListResponse>>> CreatedByMe(
        [FromQuery] string? status, [FromQuery] string? search, [FromQuery] int page = 1, [FromQuery] int pageSize = 20)
    {
        var (items, total) = await _repo.ListByCreatorAsync(CurrentUserId(), status, search, page, pageSize);
        return Ok(ApiResponse<FinanceTaskListResponse>.Ok(new FinanceTaskListResponse
        {
            Items = items.ToList(), TotalCount = total, Page = page, PageSize = pageSize,
        }));
    }

    // GET /api/tasks/report — all tasks (report view): task id, parent ticket, solver,
    // status, completed/approval. Filterable by assignee/status/date/search, paged.
    [HttpGet("report")]
    [RequirePermission("reports.view")]
    public async Task<ActionResult<ApiResponse<FinanceTaskListResponse>>> Report(
        [FromQuery] int? assigneeUserId, [FromQuery] string? status, [FromQuery] string? search,
        [FromQuery] DateTime? createdDateFrom, [FromQuery] DateTime? createdDateTo,
        [FromQuery] int page = 1, [FromQuery] int pageSize = 50,
        [FromQuery] string? categoryNames = null, [FromQuery] string? subCategoryNames = null)
    {
        // Without reports.view_all, the report is scoped to the caller's OWN assigned
        // tasks (the Assignee role sees only "their own reports where they are assignee").
        var uid = CurrentUserId();
        var canViewAll = IsAdmin() || (await _perms.GetPermissionKeysByUserIdAsync(uid)).Contains("reports.view_all", StringComparer.OrdinalIgnoreCase);
        var effectiveAssignee = canViewAll ? assigneeUserId : uid;
        var (items, total) = await _repo.ReportAsync(effectiveAssignee, status, search, createdDateFrom, createdDateTo, page, pageSize, categoryNames, subCategoryNames);
        return Ok(ApiResponse<FinanceTaskListResponse>.Ok(new FinanceTaskListResponse
        {
            Items = items.ToList(), TotalCount = total, Page = page, PageSize = pageSize,
        }));
    }

    // GET /api/tasks/approvals/history — every approval DECISION (Approved/Rejected)
    // across all tickets: approver, decision, remarks, date. Filterable, paged.
    [HttpGet("approvals/history")]
    public async Task<ActionResult<ApiResponse<FinanceTaskListResponse>>> ApprovalHistory(
        [FromQuery] int? approverUserId, [FromQuery] string? decision, [FromQuery] string? search,
        [FromQuery] DateTime? createdDateFrom, [FromQuery] DateTime? createdDateTo,
        [FromQuery] int page = 1, [FromQuery] int pageSize = 50)
    {
        var (items, total) = await _repo.ApprovalHistoryAsync(approverUserId, decision, search, createdDateFrom, createdDateTo, page, pageSize);
        return Ok(ApiResponse<FinanceTaskListResponse>.Ok(new FinanceTaskListResponse
        {
            Items = items.ToList(), TotalCount = total, Page = page, PageSize = pageSize,
        }));
    }

    // GET /api/tasks/pending-approval — tasks awaiting the current user's approval (PERSONAL / own only)
    [HttpGet("pending-approval")]
    public async Task<ActionResult<ApiResponse<IEnumerable<FinanceTask>>>> PendingApproval()
    {
        var result = await _repo.ListPendingApprovalAsync(CurrentUserId(), false);
        return Ok(ApiResponse<IEnumerable<FinanceTask>>.Ok(result));
    }

    // GET /api/tasks/all — ADMIN: every task across the org (org-wide overview + reassign).
    [HttpGet("all")]
    // status and assigneeUserIds are comma-separated (multi-select filters).
    public async Task<ActionResult<ApiResponse<FinanceTaskListResponse>>> All(
        [FromQuery] string? status, [FromQuery] string? search, [FromQuery] string? assigneeUserIds,
        [FromQuery] string? buIds, [FromQuery] string? sectionIds,
        [FromQuery] string? categoryNames, [FromQuery] string? subCategoryNames,
        [FromQuery] int page = 1, [FromQuery] int pageSize = 20)
    {
        if (!IsAdmin()) return Forbid();
        var (items, total) = await _repo.ListByAssigneeAsync(CurrentUserId(), status, search, page, pageSize, scopeAll: true,
            assigneeUserIds: assigneeUserIds, buIds: buIds, sectionIds: sectionIds,
            categoryNames: categoryNames, subCategoryNames: subCategoryNames);
        return Ok(ApiResponse<FinanceTaskListResponse>.Ok(new FinanceTaskListResponse
        {
            Items = items.ToList(), TotalCount = total, Page = page, PageSize = pageSize,
        }));
    }

    // Shared CSV shape for every task export (admin All-Tasks + personal My-Tasks).
    private static readonly string[] TaskCsvHeaders =
    {
        "#", "Task ID", "Parent Ticket", "Task", "Assigned To", "Status", "Approval",
        "Approver", "Reworked", "Rework Count", "Category", "Sub-Category", "Business Unit", "Section", "Mandatory", "Due Date", "Created", "Completed"
    };
    private static byte[] BuildTaskCsv(IEnumerable<FinanceTask> items)
    {
        var rows = items.Select((t, idx) => new object?[]
        {
            idx + 1, t.TaskId, t.ParentWorkOrderId, t.Title, t.AssignedToName, t.Status, t.ApprovalStatus,
            t.ApproverName, t.WasReworked, t.ReworkCount, t.CategoryName, t.SubCategoryName, t.BusinessUnitName, t.SectionName,
            t.IsMandatory, t.DueDate, t.CreatedDate, t.CompletedDate
        });
        return CsvExport.Build(TaskCsvHeaders, rows);
    }

    // GET /api/tasks/export — CSV of ALL admin tasks matching the filters (every row, not just
    // the current page). Same filters as /tasks/all; server pulls all rows and streams a CSV.
    [HttpGet("export")]
    public async Task<IActionResult> Export(
        [FromQuery] string? status, [FromQuery] string? search, [FromQuery] string? assigneeUserIds,
        [FromQuery] string? buIds, [FromQuery] string? sectionIds,
        [FromQuery] string? categoryNames, [FromQuery] string? subCategoryNames)
    {
        if (!IsAdmin()) return Forbid();
        var (items, _) = await _repo.ListByAssigneeAsync(CurrentUserId(), status, search, 1, 1_000_000, scopeAll: true,
            assigneeUserIds: assigneeUserIds, buIds: buIds, sectionIds: sectionIds,
            categoryNames: categoryNames, subCategoryNames: subCategoryNames);
        return File(BuildTaskCsv(items), "text/csv", $"tasks_{DateTime.Now:yyyy-MM-dd}.csv");
    }

    // GET /api/tasks/mine/export — CSV of the CURRENT user's assigned tasks (every filtered row).
    // Personal (no admin gate): the repo scopes to the caller as assignee when scopeAll=false.
    [HttpGet("mine/export")]
    public async Task<IActionResult> MineExport([FromQuery] string? status, [FromQuery] string? search)
    {
        var (items, _) = await _repo.ListByAssigneeAsync(CurrentUserId(), status, search, 1, 1_000_000);
        return File(BuildTaskCsv(items), "text/csv", $"my_tasks_{DateTime.Now:yyyy-MM-dd}.csv");
    }

    // GET /api/tasks/created-by-me/export — CSV of tasks the CURRENT user created (every filtered row).
    [HttpGet("created-by-me/export")]
    public async Task<IActionResult> CreatedByMeExport([FromQuery] string? status, [FromQuery] string? search)
    {
        var (items, _) = await _repo.ListByCreatorAsync(CurrentUserId(), status, search, 1, 1_000_000);
        return File(BuildTaskCsv(items), "text/csv", $"my_created_tasks_{DateTime.Now:yyyy-MM-dd}.csv");
    }

    // GET /api/tasks/pending-approval-all — ADMIN: every task awaiting approval (any approver).
    [HttpGet("pending-approval-all")]
    public async Task<ActionResult<ApiResponse<IEnumerable<FinanceTask>>>> PendingApprovalAll()
    {
        if (!IsAdmin()) return Forbid();
        var result = await _repo.ListPendingApprovalAsync(CurrentUserId(), true);
        return Ok(ApiResponse<IEnumerable<FinanceTask>>.Ok(result));
    }

    // POST /api/tasks/reassign-bulk — ADMIN: reassign many tasks; targets are round-robined
    // across the selected tasks (one target => all; several => spread evenly).
    [HttpPost("reassign-bulk")]
    [RequirePermission("tickets.reassign")]
    public async Task<ActionResult<ApiResponse<BulkReassignResult>>> ReassignBulk([FromBody] BulkReassignTaskRequest request)
    {
        if (!IsAdmin()) return Forbid();
        var targets = (request.TargetUserIds ?? new()).Distinct().ToList();
        if (request.TaskIds == null || request.TaskIds.Count == 0 || targets.Count == 0)
            return BadRequest(ApiResponse<BulkReassignResult>.Fail("Select at least one task and one target user."));
        var me = CurrentUserId();
        var res = new BulkReassignResult();
        var ids = request.TaskIds.Distinct().ToList();
        for (int i = 0; i < ids.Count; i++)
        {
            res.Total++;
            try { await _repo.ReassignAsync(ids[i], targets[i % targets.Count], me, request.Reason); res.Reassigned++; }
            catch { res.Failed++; res.FailedIds.Add(ids[i]); }
        }
        return Ok(ApiResponse<BulkReassignResult>.Ok(res, $"{res.Reassigned} of {res.Total} reassigned"));
    }

    // POST /api/tasks/{id}/complete — only the assigned user may complete.
    // Approval-required tasks go to 'Awaiting Approval'; others to 'Completed'.
    [HttpPost("{taskId}/complete")]
    public async Task<ActionResult<ApiResponse<bool>>> Complete(long taskId, [FromBody] CompleteTaskRequest? request = null)
    {
        try
        {
            await _repo.CompleteAsync(taskId, CurrentUserId(), request?.Remarks);
            await NotifyApprovalRequiredAsync(taskId);
            return Ok(ApiResponse<bool>.Ok(true, "Task completed"));
        }
        catch (SqlException ex) when (ex.Number == 50030) { return NotFound(ApiResponse<bool>.Fail(ex.Message)); }
        catch (SqlException ex) when (ex.Number is 50032 or 50034 or 50036) { return BadRequest(ApiResponse<bool>.Fail(ex.Message)); }
    }

    // POST /api/tasks/{id}/approve — approver approves/rejects a completed task.
    // Multipart: approving REQUIRES the signed/approved document (R7). Reject does not.
    [HttpPost("{taskId}/approve")]
    public async Task<ActionResult<ApiResponse<bool>>> Approve(
        long taskId, [FromForm] bool approved, [FromForm] string? remarks, [FromForm] IFormFile? signedDocument)
    {
        if (approved && signedDocument == null)
            return BadRequest(ApiResponse<bool>.Fail("A signed approval document is required to approve this task."));
        if (signedDocument != null)
        {
            var err = await ValidateUploadAsync(signedDocument);
            if (err != null) return BadRequest(ApiResponse<bool>.Fail(err));
        }
        try
        {
            // Store the signed doc against the task first so it's always retained.
            if (signedDocument != null) await SaveTaskFileAsync(taskId, signedDocument, "Approval");
            await _repo.ApproveAsync(taskId, CurrentUserId(), approved, remarks, IsAdmin());
            await NotifyDecisionAsync(taskId, approved, remarks);
            return Ok(ApiResponse<bool>.Ok(true, approved ? "Task approved" : "Task rejected"));
        }
        catch (SqlException ex) when (ex.Number == 50030) { return NotFound(ApiResponse<bool>.Fail(ex.Message)); }
        catch (SqlException ex) when (ex.Number == 50034) { return BadRequest(ApiResponse<bool>.Fail(ex.Message)); }
    }

    // GET /api/tasks/assignable-users — active users a task can be reassigned to.
    [HttpGet("assignable-users")]
    public async Task<ActionResult<ApiResponse<IEnumerable<AssignableUser>>>> AssignableUsers()
    {
        var result = await _repo.ListAssignableUsersAsync();
        return Ok(ApiResponse<IEnumerable<AssignableUser>>.Ok(result));
    }

    // POST /api/tasks/{id}/reassign — hand a task to a different user.
    [HttpPost("{taskId}/reassign")]
    [RequirePermission("tickets.reassign")]
    public async Task<ActionResult<ApiResponse<bool>>> Reassign(long taskId, [FromBody] ReassignTaskRequest request)
    {
        if (request.AssignedToUserId <= 0)
            return BadRequest(ApiResponse<bool>.Fail("A new assignee is required."));
        try
        {
            await _repo.ReassignAsync(taskId, request.AssignedToUserId, CurrentUserId(), request.Reason);
            await NotifyAssignedAsync(taskId);
            return Ok(ApiResponse<bool>.Ok(true, "Task reassigned"));
        }
        catch (SqlException ex) when (ex.Number == 50030) { return NotFound(ApiResponse<bool>.Fail(ex.Message)); }
        catch (SqlException ex) when (ex.Number is 50031 or 50034) { return BadRequest(ApiResponse<bool>.Fail(ex.Message)); }
    }

    // POST /api/tasks/{id}/cancel — cancel a task that is no longer needed (admin-only by default).
    [HttpPost("{taskId}/cancel")]
    [RequirePermission("tasks.cancel")]
    public async Task<ActionResult<ApiResponse<bool>>> Cancel(long taskId, [FromBody] CancelTaskRequest request)
    {
        try
        {
            await _repo.CancelAsync(taskId, CurrentUserId(), request.Reason);
            return Ok(ApiResponse<bool>.Ok(true, "Task cancelled"));
        }
        catch (SqlException ex) when (ex.Number == 50030) { return NotFound(ApiResponse<bool>.Fail(ex.Message)); }
        catch (SqlException ex) when (ex.Number is 50034 or 50035) { return BadRequest(ApiResponse<bool>.Fail(ex.Message)); }
    }

    // POST /api/tasks/{id}/status — put a task On Hold / resume it. Restricted to roles
    // that hold tasks.hold (Admin / Manager / Supervisor) — an Assignee cannot hold/resume.
    // Holding requires a reason; on hold the requestor + parent ticket's assignee are emailed.
    [HttpPost("{taskId}/status")]
    [RequirePermission("tasks.hold")]
    public async Task<ActionResult<ApiResponse<bool>>> UpdateStatus(long taskId, [FromBody] UpdateTaskStatusRequest request)
    {
        var isHold = string.Equals(request.Status, "On Hold", StringComparison.OrdinalIgnoreCase);
        if (isHold)
        {
            if (string.IsNullOrWhiteSpace(request.Reason))
                return BadRequest(ApiResponse<bool>.Fail("A reason is required to put a task on hold."));
            const int minWords = 5;
            var words = request.Reason.Trim().Split((char[]?)null, StringSplitOptions.RemoveEmptyEntries).Length;
            if (words < minWords)
                return BadRequest(ApiResponse<bool>.Fail($"Please give a reason of at least {minWords} words for putting the task on hold."));
        }
        try
        {
            await _repo.UpdateStatusAsync(taskId, request.Status, CurrentUserId(), request.Reason);
            // Email the ticket requestor + the parent ticket's assignee on hold (best-effort).
            if (isHold) await NotifyOnHoldAsync(taskId, request.Reason);
            return Ok(ApiResponse<bool>.Ok(true, $"Task marked {request.Status}"));
        }
        catch (SqlException ex) when (ex.Number is 50032 or 50033 or 50034)
        {
            return BadRequest(ApiResponse<bool>.Fail(ex.Message));
        }
    }

    // GET /api/tasks/{id}/attachments
    [HttpGet("{taskId}/attachments")]
    public async Task<ActionResult<ApiResponse<IEnumerable<FinanceTaskAttachment>>>> ListAttachments(long taskId)
    {
        var result = await _repo.ListAttachmentsAsync(taskId);
        return Ok(ApiResponse<IEnumerable<FinanceTaskAttachment>>.Ok(result));
    }

    // POST /api/tasks/{id}/attachments — upload one or more files.
    // Allowed types are DB-driven (dbo.Finance_AttachmentType) via AttachmentPolicy,
    // shared with the ticket / resolution / conversation upload surfaces.
    private const long MaxFileSize = AttachmentPolicy.MaxFileBytes;

    [HttpPost("{taskId}/attachments")]
    public async Task<ActionResult<ApiResponse<bool>>> UploadAttachments(long taskId, [FromForm] List<IFormFile> files)
    {
        if (files == null || files.Count == 0)
            return BadRequest(ApiResponse<bool>.Fail("No files provided."));
        foreach (var f in files)
        {
            var err = await ValidateUploadAsync(f);
            if (err != null) return BadRequest(ApiResponse<bool>.Fail(err));
        }
        foreach (var f in files) await SaveTaskFileAsync(taskId, f, "Completion");
        return Ok(ApiResponse<bool>.Ok(true, "Files uploaded."));
    }

    // Validate one upload against the size cap + the DB-driven extension allow-list.
    private async Task<string?> ValidateUploadAsync(IFormFile f)
    {
        if (f.Length > MaxFileSize) return $"File '{f.FileName}' exceeds 300 MB.";
        if (!await _attachmentPolicy.IsAllowedAsync(f.FileName))
            return $"File type '{Path.GetExtension(f.FileName)}' is not allowed.";
        return null;
    }

    // Save one file under task_attachments (dedup name) + record it against the task.
    // attachmentType distinguishes 'Completion' (assignee evidence) from 'Approval'
    // (the approver's signed copy) so the UI can label them.
    private async Task SaveTaskFileAsync(long taskId, IFormFile f, string? attachmentType = null)
    {
        var basePath = Environment.GetEnvironmentVariable("ATTACHMENT_BASE_PATH")
            ?? Path.Combine(Directory.GetCurrentDirectory(), "Uploads", "task_attachments");
        Directory.CreateDirectory(basePath);
        var originalFileName = Path.GetFileName(f.FileName);
        var name = Path.GetFileNameWithoutExtension(originalFileName);
        var ext  = Path.GetExtension(originalFileName);
        var storedFileName = $"task_{taskId}_{originalFileName}";
        var filePath = Path.Combine(basePath, storedFileName);
        var counter = 1;
        while (System.IO.File.Exists(filePath))
        {
            storedFileName = $"task_{taskId}_{name}_{counter}{ext}";
            filePath = Path.Combine(basePath, storedFileName);
            counter++;
        }
        using (var stream = new FileStream(filePath, FileMode.Create))
            await f.CopyToAsync(stream);
        await _repo.InsertAttachmentAsync(taskId, originalFileName, storedFileName, CurrentUserId(), attachmentType);
    }

    // GET /api/tasks/attachments/download?stored=... — download a task attachment.
    [HttpGet("attachments/download")]
    public IActionResult DownloadAttachment([FromQuery] string stored, [FromQuery] string? name)
    {
        if (string.IsNullOrWhiteSpace(stored) || stored.Contains("..") || stored.Contains('/') || stored.Contains('\\'))
            return BadRequest("Invalid file.");
        var basePath = Environment.GetEnvironmentVariable("ATTACHMENT_BASE_PATH")
            ?? Path.Combine(Directory.GetCurrentDirectory(), "Uploads", "task_attachments");
        var filePath = Path.Combine(basePath, stored);
        if (!System.IO.File.Exists(filePath)) return NotFound();
        var bytes = System.IO.File.ReadAllBytes(filePath);
        return File(bytes, "application/octet-stream", name ?? stored);
    }
}
