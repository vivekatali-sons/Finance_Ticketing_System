using TicketingSystem.API.Middleware;
using TicketingSystem.API.Models.DTOs;
using TicketingSystem.API.Models.Entities;
using TicketingSystem.API.Repositories.Interfaces;
using TicketingSystem.API.Services.Interfaces;
using System.Security.Claims;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace TicketingSystem.API.Controllers;

[ApiController]
[Route("api/workorders")]
[Authorize]
public class WorkOrderController : ControllerBase
{
    private readonly IWorkOrderService _workOrderService;
    private readonly IConversationService _conversationService;
    private readonly IAttachmentRepository _attachmentRepository;

    // Allowed file extensions for upload
    private static readonly HashSet<string> AllowedExtensions = new(StringComparer.OrdinalIgnoreCase)
    {
        ".pdf", ".doc", ".docx", ".xls", ".xlsx", ".ppt", ".pptx",
        ".txt", ".csv", ".rtf", ".odt",
        ".jpg", ".jpeg", ".png", ".gif", ".bmp", ".svg", ".webp",
        ".zip", ".rar", ".7z",
        ".msg", ".eml"
    };

    private const long MaxFileSize = 25 * 1024 * 1024; // 25 MB

    public WorkOrderController(
        IWorkOrderService workOrderService,
        IConversationService conversationService,
        IAttachmentRepository attachmentRepository)
    {
        _workOrderService = workOrderService;
        _conversationService = conversationService;
        _attachmentRepository = attachmentRepository;
    }

    [HttpGet]
    public async Task<ActionResult<ApiResponse<WorkOrderListResponse>>> GetList([FromQuery] WorkOrderListRequest request)
    {
        var result = await _workOrderService.GetListAsync(request);
        return Ok(ApiResponse<WorkOrderListResponse>.Ok(result));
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

    [HttpGet("contract-tracking")]
    public async Task<ActionResult<ApiResponse<IEnumerable<ContractTrackingItem>>>> GetContractTracking(
        [FromQuery] long? technicianId, [FromQuery] string? searchTerm)
    {
        var result = await _workOrderService.GetContractTrackingListAsync(technicianId, searchTerm);
        return Ok(ApiResponse<IEnumerable<ContractTrackingItem>>.Ok(result));
    }

    [HttpPost]
    [RequirePermission("tickets.create")]
    public async Task<ActionResult<ApiResponse<long>>> Create([FromBody] CreateWorkOrderRequest request)
    {
        var workOrderId = await _workOrderService.CreateAsync(request);
        return CreatedAtAction(
            nameof(GetById),
            new { id = workOrderId },
            ApiResponse<long>.Ok(workOrderId, "Work order created successfully")
        );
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
    [RequirePermission("tickets.edit")]
    public async Task<ActionResult<ApiResponse<bool>>> AssignConsultant(long id, [FromBody] AssignConsultantRequest request)
    {
        long? modifiedBy = null;
        var userIdClaim = User.FindFirst(ClaimTypes.NameIdentifier)?.Value;
        if (long.TryParse(userIdClaim, out var uid)) modifiedBy = uid;
        var result = await _workOrderService.AssignConsultantAsync(id, request.TechnicianId, modifiedBy);
        return Ok(ApiResponse<bool>.Ok(result, "Consultant assigned successfully"));
    }

    [HttpPost("{id}/status")]
    [RequirePermission("tickets.change_status")]
    public async Task<ActionResult<ApiResponse<bool>>> UpdateStatus(long id, [FromBody] UpdateStatusRequest request)
    {
        var userIdClaim = User.FindFirst(ClaimTypes.NameIdentifier)?.Value;
        if (long.TryParse(userIdClaim, out var uid))
            request.ModifiedBy = uid;

        var result = await _workOrderService.UpdateStatusAsync(id, request);
        return Ok(ApiResponse<bool>.Ok(result, "Status updated successfully"));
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

        // Validate each file
        foreach (var file in files)
        {
            if (file.Length > MaxFileSize)
                return BadRequest(ApiResponse<bool>.Fail($"File '{file.FileName}' exceeds the maximum size of 25 MB"));

            var ext = Path.GetExtension(file.FileName);
            if (!AllowedExtensions.Contains(ext))
                return BadRequest(ApiResponse<bool>.Fail($"File type '{ext}' is not allowed"));
        }

        var basePath = Environment.GetEnvironmentVariable("ATTACHMENT_BASE_PATH")
            ?? Path.Combine(Directory.GetCurrentDirectory(), "Uploads", "req_attachments");
        Directory.CreateDirectory(basePath);

        foreach (var file in files)
        {
            var originalFileName = Path.GetFileName(file.FileName);
            var storedFileName = $"{id}_{originalFileName}";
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
    public IActionResult DownloadAttachment([FromQuery] string path)
    {
        if (string.IsNullOrWhiteSpace(path))
            return BadRequest("File path is required.");

        var basePath = Path.GetFullPath(
            Environment.GetEnvironmentVariable("ATTACHMENT_BASE_PATH")
            ?? Path.Combine(Directory.GetCurrentDirectory(), "Uploads", "req_attachments"));

        // Only use the filename portion — prevent path traversal
        var fileName = Path.GetFileName(path);
        var fullPath = Path.GetFullPath(Path.Combine(basePath, fileName));

        // Ensure resolved path stays within the allowed uploads directory
        if (!fullPath.StartsWith(basePath, StringComparison.OrdinalIgnoreCase))
            return BadRequest("Invalid file path.");

        if (!System.IO.File.Exists(fullPath))
            return NotFound("File not found.");

        var stream = new FileStream(fullPath, FileMode.Open, FileAccess.Read);
        return File(stream, "application/octet-stream", fileName);
    }
}
