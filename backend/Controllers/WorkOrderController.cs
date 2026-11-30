using TicketingSystem.API.Middleware;
using TicketingSystem.API.Models.DTOs;
using TicketingSystem.API.Models.Entities;
using TicketingSystem.API.Repositories.Interfaces;
using TicketingSystem.API.Services;
using TicketingSystem.API.Services.Interfaces;
using System.Security.Claims;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;

namespace TicketingSystem.API.Controllers;

[ApiController]
[Route("api/workorders")]
[Authorize]
public class WorkOrderController : ControllerBase
{
    private readonly IWorkOrderService _workOrderService;
    private readonly IConversationService _conversationService;
    private readonly IAttachmentRepository _attachmentRepository;
    private readonly AttachmentPathResolver _pathResolver;
    private readonly AttachmentPolicy _attachmentPolicy;

    // Allowed file types are now DB-driven (dbo.Finance_AttachmentType), owned by the
    // process team and shared across every upload surface via AttachmentPolicy.
    private const long MaxFileSize = AttachmentPolicy.MaxFileBytes; // 300 MB

    // Serialize a user-supplied filename to a safe, portable form: strip path
    // separators + reserved/invalid characters, collapse separators, trim, and
    // cap length while preserving the extension. Mirrors the client-side rule.
    private static string SanitizeFileName(string fileName)
    {
        if (string.IsNullOrWhiteSpace(fileName)) return "file";
        var ext = Path.GetExtension(fileName);
        var baseName = Path.GetFileNameWithoutExtension(fileName);

        foreach (var c in Path.GetInvalidFileNameChars())
            baseName = baseName.Replace(c, '_');
        baseName = System.Text.RegularExpressions.Regex.Replace(baseName, @"[^a-zA-Z0-9 ._-]", "");
        baseName = System.Text.RegularExpressions.Regex.Replace(baseName, @"[\s_]+", "_").Trim('.', '_', '-', ' ');
        if (baseName.Length == 0) baseName = "file";
        if (baseName.Length > 100) baseName = baseName.Substring(0, 100);

        ext = System.Text.RegularExpressions.Regex.Replace(ext, @"[^a-zA-Z0-9.]", "");
        return baseName + ext;
    }

    // Robust guard: cap a stored file name to maxLen, preserving the extension (trims the base).
    // Belt-and-suspenders so an overly long user filename can never overflow the DB column
    // (WO_Attachments.Attachment_Path) or the server filesystem path — which used to 500.
    private static string CapStoredName(string name, int maxLen)
    {
        if (name.Length <= maxLen) return name;
        var ext = Path.GetExtension(name);
        var baseName = Path.GetFileNameWithoutExtension(name);
        var keep = Math.Max(1, maxLen - ext.Length);
        if (baseName.Length > keep) baseName = baseName.Substring(0, keep);
        return baseName + ext;
    }

    public WorkOrderController(
        IWorkOrderService workOrderService,
        IConversationService conversationService,
        IAttachmentRepository attachmentRepository,
        AttachmentPathResolver pathResolver,
        AttachmentPolicy attachmentPolicy)
    {
        _workOrderService = workOrderService;
        _conversationService = conversationService;
        _attachmentRepository = attachmentRepository;
        _pathResolver = pathResolver;
        _attachmentPolicy = attachmentPolicy;
    }

    [HttpGet]
    public async Task<ActionResult<ApiResponse<WorkOrderListResponse>>> GetList([FromQuery] WorkOrderListRequest request)
    {
        var result = await _workOrderService.GetListAsync(request);
        return Ok(ApiResponse<WorkOrderListResponse>.Ok(result));
    }

    // GET /api/workorders/export — CSV of the FULL filtered result set (every matching row,
    // not just the current page). Takes the exact same filters as the list; the server pulls
    // all rows and streams a CSV, so a 150-row filter exports 150 rows (fixes the page-cap).
    [HttpGet("export")]
    public async Task<IActionResult> Export([FromQuery] WorkOrderListRequest request)
    {
        request.Page = 1;
        request.PageSize = 1_000_000; // list SP uses OFFSET/FETCH with no clamp -> returns all
        var result = await _workOrderService.GetListAsync(request);
        var headers = new[] { "#", "Ticket ID", "Title", "Requester", "Status", "Priority",
            "Category", "Sub-Category", "Business Unit", "Section", "Assigned To", "Created By", "Created", "Due Date" };
        var rows = result.Items.Select((t, idx) => new object?[]
        {
            idx + 1, t.WorkOrderId, t.Title, t.RequesterName, t.StatusName, t.PriorityName,
            t.CategoryName, t.SubCategoryName, t.BusinessUnitName, t.SectionName,
            t.TechnicianName ?? "Unassigned", t.CreatedByName, t.CreatedDate, t.DueDate
        });
        return File(CsvExport.Build(headers, rows), "text/csv", $"tickets_{DateTime.Now:yyyy-MM-dd}.csv");
    }

    [HttpGet("{id}")]
    public async Task<ActionResult<ApiResponse<WorkOrderDetailDTO>>> GetById(long id)
    {
        var result = await _workOrderService.GetByIdAsync(id);
        if (result == null)
        {
            return NotFound(ApiResponse<WorkOrderDetailDTO>.Fail($"Work order {id} not found"));
        }
        return Ok(ApiResponse<WorkOrderDetailDTO>.Ok(result));
    }

    // GET /api/workorders/{id}/header — same shape as GetById but WITHOUT the (multi-MB)
    // DESCRIPTION, so the ticket subject + meta render instantly. Body comes from /description.
    [HttpGet("{id}/header")]
    public async Task<ActionResult<ApiResponse<WorkOrderDetailDTO>>> GetHeader(long id)
    {
        var result = await _workOrderService.GetByIdAsync(id, headerOnly: true);
        if (result == null)
            return NotFound(ApiResponse<WorkOrderDetailDTO>.Fail($"Work order {id} not found"));
        return Ok(ApiResponse<WorkOrderDetailDTO>.Ok(result));
    }

    // GET /api/workorders/{id}/description — just the heavy body, loaded async after the header.
    [HttpGet("{id}/description")]
    public async Task<ActionResult<ApiResponse<WorkOrderDescriptionDTO>>> GetDescription(long id)
    {
        var result = await _workOrderService.GetDescriptionAsync(id);
        return Ok(ApiResponse<WorkOrderDescriptionDTO>.Ok(result ?? new WorkOrderDescriptionDTO()));
    }

    // GET /api/workorders/alerts — tiny overdue/due-soon feed for the notification bell
    // (replaces shipping 100 full ticket rows to the client to filter).
    [HttpGet("alerts")]
    public async Task<ActionResult<ApiResponse<IEnumerable<WorkOrderAlertDTO>>>> GetAlerts([FromQuery] long? technicianId)
    {
        var result = await _workOrderService.GetAlertsAsync(technicianId);
        return Ok(ApiResponse<IEnumerable<WorkOrderAlertDTO>>.Ok(result));
    }

    // GET /api/workorders/my-counts — open tickets + open tasks for the logged-in user
    // (sidebar badges beside "Assigned to Me" and "My Assigned Tasks").
    [HttpGet("my-counts")]
    public async Task<ActionResult<ApiResponse<MyCountsDTO>>> GetMyCounts()
    {
        var userId = long.TryParse(User.FindFirst(ClaimTypes.NameIdentifier)?.Value, out var uid) ? uid : 0;
        var result = await _workOrderService.GetMyCountsAsync(userId);
        return Ok(ApiResponse<MyCountsDTO>.Ok(result));
    }

    [HttpGet("contract-tracking")]
    public async Task<ActionResult<ApiResponse<object>>> GetContractTracking(
        [FromQuery] long? technicianId, [FromQuery] string? searchTerm,
        [FromQuery] DateTime? createdDateFrom, [FromQuery] DateTime? createdDateTo,
        [FromQuery] int page = 1, [FromQuery] int pageSize = 50, [FromQuery] string? status = null,
        [FromQuery] string? categoryNames = null, [FromQuery] string? subCategoryNames = null)
    {
        var r = await _workOrderService.GetContractTrackingListAsync(technicianId, searchTerm, createdDateFrom, createdDateTo, page, pageSize, status, categoryNames, subCategoryNames);
        return Ok(ApiResponse<object>.Ok(new {
            items = r.Items, totalCount = r.TotalCount, page, pageSize,
            inProgress = r.InProgress, onHold = r.OnHold, resolved = r.Resolved, overdue = r.Overdue
        }));
    }

    [HttpPost]
    [RequirePermission("tickets.create")]
    public async Task<ActionResult<ApiResponse<long>>> Create([FromBody] CreateWorkOrderRequest request)
    {
        // Section is a mandatory taxonomy field — a ticket must never be created
        // without one (the SP enforces this too, as the authoritative gate).
        if ((request.SectionId ?? 0) <= 0)
            return BadRequest(ApiResponse<long>.Fail("Section is required."));

        var workOrderId = await _workOrderService.CreateAsync(request);
        return CreatedAtAction(
            nameof(GetById),
            new { id = workOrderId },
            ApiResponse<long>.Ok(workOrderId, "Work order created successfully")
        );
    }

    // Bulk create from a parsed CSV (frontend parses -> JSON rows). Validates + creates
    // each row server-side; returns a per-row result set (success/failure + reason) so
    // the caller can build an error.csv of what didn't import.
    [HttpPost("bulk-create")]
    [RequirePermission("tickets.bulk_create")]
    public async Task<ActionResult<ApiResponse<BulkCreateTicketResponse>>> BulkCreate([FromBody] BulkCreateTicketRequest request)
    {
        if (request?.Rows == null || request.Rows.Count == 0)
            return BadRequest(ApiResponse<BulkCreateTicketResponse>.Fail("No rows provided."));
        var result = await _workOrderService.BulkCreateAsync(request);
        return Ok(ApiResponse<BulkCreateTicketResponse>.Ok(result, $"{result.Created} created, {result.Failed} failed"));
    }

    // Full timeline (ticket lifecycle + task events) for a CSV set of ticket ids —
    // powers the Reports timeline/audit export. POST (ids can be a large list).
    [HttpPost("history-batch")]
    [RequirePermission("reports.view")]
    public async Task<ActionResult<ApiResponse<IEnumerable<WorkOrderHistoryBatchRow>>>> HistoryBatch([FromBody] HistoryBatchRequest request)
    {
        if (string.IsNullOrWhiteSpace(request?.Ids))
            return Ok(ApiResponse<IEnumerable<WorkOrderHistoryBatchRow>>.Ok(Array.Empty<WorkOrderHistoryBatchRow>()));
        var rows = await _workOrderService.GetHistoryBatchAsync(request.Ids);
        return Ok(ApiResponse<IEnumerable<WorkOrderHistoryBatchRow>>.Ok(rows));
    }

    // Flat list of every valid (BusinessUnit, Section, Category, SubCategory, Item) —
    // the downloadable "allowed values" reference for the bulk-create template.
    [HttpGet("bulk-create/allowed-values")]
    [RequirePermission("tickets.bulk_create")]
    public async Task<ActionResult<ApiResponse<IEnumerable<TaxonomyFlatRow>>>> BulkAllowedValues()
    {
        var rows = await _workOrderService.GetTaxonomyFlatAsync();
        return Ok(ApiResponse<IEnumerable<TaxonomyFlatRow>>.Ok(rows));
    }

    [HttpPost("{id}")]
    [RequirePermission("tickets.edit")]
    public async Task<ActionResult<ApiResponse<bool>>> Update(long id, [FromBody] UpdateWorkOrderRequest request)
    {
        var userIdClaim = User.FindFirst(ClaimTypes.NameIdentifier)?.Value;
        if (long.TryParse(userIdClaim, out var uid))
            request.ModifiedBy = uid;

        var result = await _workOrderService.UpdateAsync(id, request);
        return Ok(ApiResponse<bool>.Ok(result, "Work order updated successfully"));
    }

    [HttpPost("{id}/assign")]
    [RequirePermission("tickets.reassign")]
    public async Task<ActionResult<ApiResponse<bool>>> AssignConsultant(long id, [FromBody] AssignConsultantRequest request)
    {
        long? modifiedBy = null;
        var userIdClaim = User.FindFirst(ClaimTypes.NameIdentifier)?.Value;
        if (long.TryParse(userIdClaim, out var uid)) modifiedBy = uid;
        var result = await _workOrderService.AssignConsultantAsync(id, request.TechnicianId, modifiedBy, request.Reason);
        return Ok(ApiResponse<bool>.Ok(result, "Consultant assigned successfully"));
    }

    // POST /api/workorders/reassign-bulk — ADMIN: reassign many tickets to technician(s);
    // targets are round-robined across the selected tickets (one => all; several => spread).
    [HttpPost("reassign-bulk")]
    [RequirePermission("tickets.reassign")]
    public async Task<ActionResult<ApiResponse<BulkReassignResult>>> ReassignBulk([FromBody] BulkReassignTicketRequest request)
    {
        var isAdmin = string.Equals(User.FindFirst(ClaimTypes.Role)?.Value, "Admin", StringComparison.OrdinalIgnoreCase);
        if (!isAdmin) return Forbid();
        var targets = (request.TechnicianIds ?? new()).Distinct().ToList();
        if (request.WorkOrderIds == null || request.WorkOrderIds.Count == 0 || targets.Count == 0)
            return BadRequest(ApiResponse<BulkReassignResult>.Fail("Select at least one ticket and one target technician."));
        long? modifiedBy = long.TryParse(User.FindFirst(ClaimTypes.NameIdentifier)?.Value, out var uid) ? uid : null;
        var res = new BulkReassignResult();
        var ids = request.WorkOrderIds.Distinct().ToList();
        for (int i = 0; i < ids.Count; i++)
        {
            res.Total++;
            try { await _workOrderService.AssignConsultantAsync(ids[i], targets[i % targets.Count], modifiedBy, request.Reason); res.Reassigned++; }
            catch { res.Failed++; res.FailedIds.Add(ids[i]); }
        }
        return Ok(ApiResponse<BulkReassignResult>.Ok(res, $"{res.Reassigned} of {res.Total} reassigned"));
    }

    // GET /api/workorders/archive — paged/searched list of archived (closed) tickets by year.
    [HttpGet("archive")]
    [RequirePermission("tickets.archive")]
    public async Task<ActionResult<ApiResponse<WorkOrderListResponse>>> ListArchive([FromQuery] ArchiveListRequest request)
    {
        var result = await _workOrderService.ListArchiveAsync(request);
        return Ok(ApiResponse<WorkOrderListResponse>.Ok(result));
    }

    // GET /api/workorders/archive/export — CSV of the FULL filtered archive set (every matching
    // closed ticket, not just the current page). Same filters as the archive list. DueDate carries
    // the CLOSED date for archived rows.
    [HttpGet("archive/export")]
    [RequirePermission("tickets.archive")]
    public async Task<IActionResult> ExportArchive([FromQuery] ArchiveListRequest request)
    {
        request.Page = 1;
        request.PageSize = 1_000_000; // list SP uses OFFSET/FETCH with no clamp -> returns all
        var result = await _workOrderService.ListArchiveAsync(request);
        var headers = new[] { "#", "Ticket ID", "Title", "Requester", "Status", "Priority",
            "Category", "Sub-Category", "Business Unit", "Section", "Assigned To", "Created By", "Created", "Closed" };
        var rows = result.Items.Select((t, idx) => new object?[]
        {
            idx + 1, t.WorkOrderId, t.Title, t.RequesterName, t.StatusName, t.PriorityName,
            t.CategoryName, t.SubCategoryName, t.BusinessUnitName, t.SectionName,
            t.TechnicianName ?? "Unassigned", t.CreatedByName, t.CreatedDate, t.DueDate
        });
        return File(CsvExport.Build(headers, rows), "text/csv", $"archive_{DateTime.Now:yyyy-MM-dd}.csv");
    }

    // GET /api/workorders/archive/years — per-year archived counts for the Archive page tabs.
    [HttpGet("archive/years")]
    [RequirePermission("tickets.archive")]
    public async Task<ActionResult<ApiResponse<IEnumerable<ArchiveYearDTO>>>> ArchiveYears()
    {
        var result = await _workOrderService.GetArchiveYearsAsync();
        return Ok(ApiResponse<IEnumerable<ArchiveYearDTO>>.Ok(result));
    }

    // GET /api/workorders/unassigned — paged/searched/sorted vendor-email triage queue + KPIs.
    [HttpGet("unassigned")]
    [RequirePermission("tickets.triage")]
    public async Task<ActionResult<ApiResponse<UnassignedListResponse>>> ListUnassigned([FromQuery] UnassignedListRequest request)
    {
        var result = await _workOrderService.ListUnassignedAsync(request);
        return Ok(ApiResponse<UnassignedListResponse>.Ok(result));
    }

    // POST /api/workorders/{id}/unassigned/edit — edit a vendor ticket's subject / requester.
    [HttpPost("{id}/unassigned/edit")]
    [RequirePermission("tickets.triage")]
    public async Task<ActionResult<ApiResponse<bool>>> EditUnassigned(long id, [FromBody] EditUnassignedRequest request)
    {
        long? actor = long.TryParse(User.FindFirst(ClaimTypes.NameIdentifier)?.Value, out var uid) ? uid : null;
        await _workOrderService.EditUnassignedAsync(id, request, actor);
        return Ok(ApiResponse<bool>.Ok(true, "Ticket updated."));
    }

    // POST /api/workorders/{id}/unassigned/cancel — dismiss a vendor ticket (junk / not actionable).
    [HttpPost("{id}/unassigned/cancel")]
    [RequirePermission("tickets.triage")]
    public async Task<ActionResult<ApiResponse<bool>>> CancelUnassigned(long id, [FromBody] CancelUnassignedRequest? request)
    {
        long? actor = long.TryParse(User.FindFirst(ClaimTypes.NameIdentifier)?.Value, out var uid) ? uid : null;
        await _workOrderService.CancelUnassignedAsync(id, request?.Reason, actor);
        return Ok(ApiResponse<bool>.Ok(true, "Ticket cancelled."));
    }

    // GET /api/workorders/sla-preview?taxonomyId= — SLA for a node (Assign stepper).
    [HttpGet("sla-preview")]
    [RequirePermission("tickets.triage")]
    public async Task<ActionResult<ApiResponse<TaxonomySlaPreviewDTO>>> SlaPreview([FromQuery] long taxonomyId)
    {
        if (taxonomyId <= 0) return BadRequest(ApiResponse<TaxonomySlaPreviewDTO>.Fail("taxonomyId is required."));
        var result = await _workOrderService.GetSlaPreviewAsync(taxonomyId);
        if (result == null) return NotFound(ApiResponse<TaxonomySlaPreviewDTO>.Fail("Taxonomy node not found."));
        return Ok(ApiResponse<TaxonomySlaPreviewDTO>.Ok(result));
    }

    // POST /api/workorders/{id}/triage — assign an unassigned ticket to a taxonomy node:
    // sets section + SLA, auto-assigns by round-robin, spawns predefined tasks, status -> In Progress.
    [HttpPost("{id}/triage")]
    [RequirePermission("tickets.triage")]
    public async Task<ActionResult<ApiResponse<TriageResultDTO>>> Triage(long id, [FromBody] TriageRequest request)
    {
        if (request.FinanceTaxonomyId <= 0)
            return BadRequest(ApiResponse<TriageResultDTO>.Fail("A taxonomy node (BU / Category / Sub-Category / Item) is required."));
        long? actorUserId = long.TryParse(User.FindFirst(ClaimTypes.NameIdentifier)?.Value, out var uid) ? uid : null;
        var result = await _workOrderService.TriageAssignAsync(id, request.FinanceTaxonomyId, actorUserId, request.BusinessUnitId);
        if (result == null) return NotFound(ApiResponse<TriageResultDTO>.Fail($"Ticket {id} not found."));
        return Ok(ApiResponse<TriageResultDTO>.Ok(result, "Ticket assigned successfully."));
    }

    // POST /api/workorders/triage-bulk — assign MANY unassigned tickets to the same node.
    [HttpPost("triage-bulk")]
    [RequirePermission("tickets.triage")]
    public async Task<ActionResult<ApiResponse<BulkTriageResultDTO>>> TriageBulk([FromBody] BulkTriageRequest request)
    {
        if (request.FinanceTaxonomyId <= 0)
            return BadRequest(ApiResponse<BulkTriageResultDTO>.Fail("A taxonomy node (BU / Category / Sub-Category / Item) is required."));
        if (request.WorkOrderIds == null || request.WorkOrderIds.Count == 0)
            return BadRequest(ApiResponse<BulkTriageResultDTO>.Fail("Select at least one ticket."));
        long? actorUserId = long.TryParse(User.FindFirst(ClaimTypes.NameIdentifier)?.Value, out var uid) ? uid : null;
        var result = await _workOrderService.TriageAssignBulkAsync(request.WorkOrderIds, request.FinanceTaxonomyId, actorUserId, request.BusinessUnitId);
        return Ok(ApiResponse<BulkTriageResultDTO>.Ok(result, $"{result.Assigned} of {result.Total} ticket(s) assigned successfully."));
    }

    [HttpPost("{id}/status")]
    [RequirePermission("tickets.change_status")]
    public async Task<ActionResult<ApiResponse<bool>>> UpdateStatus(long id, [FromBody] UpdateStatusRequest request)
    {
        var userIdClaim = User.FindFirst(ClaimTypes.NameIdentifier)?.Value;
        if (long.TryParse(userIdClaim, out var uid))
            request.ModifiedBy = uid;

        // Only an Admin may change the status of a locked (Closed/Cancelled) ticket.
        var actorIsAdmin = string.Equals(User.FindFirst(ClaimTypes.Role)?.Value, "Admin", StringComparison.OrdinalIgnoreCase);

        try
        {
            var result = await _workOrderService.UpdateStatusAsync(id, request, actorIsAdmin);
            return Ok(ApiResponse<bool>.Ok(result, "Status updated successfully"));
        }
        catch (SqlException ex) when (ex.Number == 50040)
        {
            return BadRequest(ApiResponse<bool>.Fail(ex.Message));
        }
    }

    // POST /api/workorders/{id}/release-hold — resume an On-Hold ticket (SLA resumes).
    // Gated by its OWN permission (decoupled from tickets.change_status) so an assignee
    // can release a held ticket without the Change Status tab.
    [HttpPost("{id}/release-hold")]
    [RequirePermission("tickets.release_hold")]
    public async Task<ActionResult<ApiResponse<bool>>> ReleaseHold(long id)
    {
        long? userId = long.TryParse(User.FindFirst(ClaimTypes.NameIdentifier)?.Value, out var uid) ? uid : null;
        try
        {
            var result = await _workOrderService.ReleaseHoldAsync(id, userId);
            return Ok(ApiResponse<bool>.Ok(result, "Hold released — ticket resumed"));
        }
        catch (SqlException ex) when (ex.Number == 50041 || ex.Number == 50042)
        {
            return BadRequest(ApiResponse<bool>.Fail(ex.Message));
        }
    }

    // POST /api/workorders/{id}/resolve — save resolution + mark Completed.
    // Gated on tickets.add_resolution (DECOUPLED from tickets.change_status) so an
    // assignee can resolve their own work without the Change Status tab.
    [HttpPost("{id}/resolve")]
    [RequirePermission("tickets.add_resolution")]
    public async Task<ActionResult<ApiResponse<bool>>> Resolve(long id, [FromBody] ResolveRequest request)
    {
        if (string.IsNullOrWhiteSpace(request?.Resolution))
            return BadRequest(ApiResponse<bool>.Fail("Resolution is required."));
        long? userId = long.TryParse(User.FindFirst(ClaimTypes.NameIdentifier)?.Value, out var uid) ? uid : null;
        try
        {
            var result = await _workOrderService.ResolveAsync(id, request.Resolution, userId);
            return Ok(ApiResponse<bool>.Ok(result, "Resolution saved — ticket marked Completed"));
        }
        catch (SqlException ex) when (ex.Number == 50040 || ex.Number == 50043)
        {
            return BadRequest(ApiResponse<bool>.Fail(ex.Message));
        }
    }

    // The status targets the current user may move this ticket to, from the DB-driven
    // transition matrix. Admin-only rules (e.g. reopening a Closed/Cancelled ticket) are
    // included only when the actor is an Admin, so the dropdown shows exactly what's valid.
    [HttpGet("{id}/allowed-statuses")]
    [RequirePermission("tickets.change_status")]
    public async Task<ActionResult<ApiResponse<IEnumerable<AllowedStatusTransition>>>> AllowedStatuses(long id)
    {
        var actorIsAdmin = string.Equals(User.FindFirst(ClaimTypes.Role)?.Value, "Admin", StringComparison.OrdinalIgnoreCase);
        var result = await _workOrderService.GetAllowedStatusTransitionsAsync(id, actorIsAdmin);
        return Ok(ApiResponse<IEnumerable<AllowedStatusTransition>>.Ok(result));
    }

    // Re-categorize a ticket to a new taxonomy node (recomputes SLA). Gated by its own
    // `tickets.change_category` permission so it can be granted independently of the broad
    // `tickets.edit` — Assignee/User/BPO roles cannot reach it.
    [HttpPost("{id}/category")]
    [RequirePermission("tickets.change_category")]
    public async Task<ActionResult<ApiResponse<bool>>> ChangeCategory(long id, [FromBody] ChangeCategoryRequest request)
    {
        if (request.FinanceTaxonomyId <= 0)
            return BadRequest(ApiResponse<bool>.Fail("A taxonomy node (Item) is required."));

        long? modifiedBy = long.TryParse(User.FindFirst(ClaimTypes.NameIdentifier)?.Value, out var uid) ? uid : null;
        var result = await _workOrderService.ChangeCategoryAsync(id, request.FinanceTaxonomyId, modifiedBy);
        return Ok(ApiResponse<bool>.Ok(result, "Category updated, SLA recalculated"));
    }

    // Conversation endpoints nested under work orders
    [HttpGet("{id}/conversations")]
    public async Task<ActionResult<ApiResponse<IEnumerable<ConversationListItemDTO>>>> GetConversations(long id)
    {
        var result = await _conversationService.GetByWorkOrderIdAsync(id);
        return Ok(ApiResponse<IEnumerable<ConversationListItemDTO>>.Ok(result));
    }

    [HttpGet("{id}/history")]
    public async Task<ActionResult<ApiResponse<IEnumerable<WorkOrderUpdateHistoryDetail>>>> GetUpdateHistory(long id)
    {
        var result = await _workOrderService.GetUpdateHistoryAsync(id);
        return Ok(ApiResponse<IEnumerable<WorkOrderUpdateHistoryDetail>>.Ok(result));
    }

    [HttpGet("{id}/onhold-history")]
    public async Task<ActionResult<ApiResponse<IEnumerable<WorkOrderOnHoldHistoryDetail>>>> GetOnHoldHistory(long id)
    {
        var result = await _workOrderService.GetOnHoldHistoryAsync(id);
        return Ok(ApiResponse<IEnumerable<WorkOrderOnHoldHistoryDetail>>.Ok(result));
    }

    [HttpPost("{id}/attachments")]
    [RequirePermission("tickets.create")]
    public async Task<ActionResult<ApiResponse<bool>>> UploadAttachments(long id, [FromForm] List<IFormFile> files)
    {
        if (files == null || files.Count == 0)
            return BadRequest(ApiResponse<bool>.Fail("No files provided"));

        // Closed (3) / Cancelled (602) tickets are locked: no attachments can be added.
        var lockWo = await _workOrderService.GetByIdAsync(id);
        if (lockWo != null && (lockWo.StatusId == 3 || lockWo.StatusId == 602))
            return BadRequest(ApiResponse<bool>.Fail("This ticket is closed or cancelled. Attachments cannot be added."));

        // Validate each file
        foreach (var file in files)
        {
            if (file.Length > MaxFileSize)
                return BadRequest(ApiResponse<bool>.Fail($"File '{file.FileName}' exceeds the maximum size of 300 MB"));

            if (!await _attachmentPolicy.IsAllowedAsync(file.FileName))
                return BadRequest(ApiResponse<bool>.Fail($"File type '{Path.GetExtension(file.FileName)}' is not allowed"));
        }

        var basePath = Environment.GetEnvironmentVariable("ATTACHMENT_BASE_PATH")
            ?? Path.Combine(Directory.GetCurrentDirectory(), "Uploads", "req_attachments");
        Directory.CreateDirectory(basePath);

        foreach (var file in files)
        {
            // Serialize the client name to a safe, portable form before it ever
            // touches the filesystem (defence-in-depth — the client sanitizes too).
            // Cap the STORED name ("{id}_{name}") so it always fits Attachment_Path + the path.
            var originalFileName = SanitizeFileName(Path.GetFileName(file.FileName));
            var storedFileName = CapStoredName($"{id}_{originalFileName}", 180);
            var filePath = Path.Combine(basePath, storedFileName);

            // Handle duplicate filenames
            var counter = 1;
            var nameWithoutExt = Path.GetFileNameWithoutExtension(originalFileName);
            var ext = Path.GetExtension(originalFileName);
            while (System.IO.File.Exists(filePath))
            {
                storedFileName = $"{id}_{nameWithoutExt}_{counter}{ext}";
                filePath = Path.Combine(basePath, storedFileName);
                counter++;
            }

            using (var stream = new FileStream(filePath, FileMode.Create))
            {
                await file.CopyToAsync(stream);
            }

            await _attachmentRepository.SaveAttachmentAsync(id, storedFileName, storedFileName);
        }

        return Ok(ApiResponse<bool>.Ok(true, "Files uploaded successfully"));
    }

    [HttpGet("{id}/attachments")]
    public async Task<ActionResult<ApiResponse<IEnumerable<AttachmentDTO>>>> GetAttachments(long id)
    {
        var result = await _attachmentRepository.GetByWorkOrderIdAsync(id);
        return Ok(ApiResponse<IEnumerable<AttachmentDTO>>.Ok(result));
    }

    [HttpGet("attachments/download")]
    public async Task<IActionResult> DownloadAttachment([FromQuery] string path)
    {
        if (string.IsNullOrWhiteSpace(path))
            return BadRequest("File path is required.");

        // Poller inbound email attachments are stored as base64 in the DB (no file on
        // disk), surfaced by Sp_get_attchment_list with a synthetic `inbound://<id>` path.
        if (path.StartsWith("inbound://", StringComparison.OrdinalIgnoreCase))
        {
            if (!int.TryParse(path.Substring("inbound://".Length), out var inboundId))
                return BadRequest("Invalid inbound attachment id.");
            var att = await _attachmentRepository.GetInboundAsync(inboundId);
            if (att == null || string.IsNullOrEmpty(att.ContentBase64))
                return NotFound("File not found.");
            byte[] bytes;
            try { bytes = Convert.FromBase64String(att.ContentBase64); }
            catch (FormatException) { return NotFound("File content is unreadable."); }
            return File(bytes, string.IsNullOrWhiteSpace(att.MimeType) ? "application/octet-stream" : att.MimeType, att.OriginalName);
        }

        // Resolve the stored path to a real file via the shared resolver (DB-driven
        // roots + most-specific-first probing + traversal guard) — same logic the
        // approval-email attachments use, so both behave identically.
        var resolved = await _pathResolver.ResolveAsync(path);
        if (resolved == null)
            return NotFound("File not found.");

        var stream = new FileStream(resolved, FileMode.Open, FileAccess.Read);
        return File(stream, "application/octet-stream", Path.GetFileName(path));
    }
}
