using System.Security.Claims;
using TicketingSystem.API.Models.DTOs;
using TicketingSystem.API.Models.Entities;
using TicketingSystem.API.Repositories.Interfaces;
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

    public TaskController(IFinanceTaskRepository repo)
    {
        _repo = repo;
    }

    private int CurrentUserId()
    {
        var c = User.FindFirst(ClaimTypes.NameIdentifier)?.Value;
        return int.TryParse(c, out var id) ? id : 0;
    }

    // POST /api/tasks — create a task on a parent ticket
    [HttpPost]
    public async Task<ActionResult<ApiResponse<long>>> Create([FromBody] CreateTaskRequest request)
    {
        if (string.IsNullOrWhiteSpace(request.Title))
            return BadRequest(ApiResponse<long>.Fail("Title is required."));
        if (request.AssignedToUserId <= 0)
            return BadRequest(ApiResponse<long>.Fail("Assignee is required."));
        if (request.ParentWorkOrderId <= 0)
            return BadRequest(ApiResponse<long>.Fail("Parent ticket is required."));

        try
        {
            var newId = await _repo.CreateAsync(
                request.ParentWorkOrderId, request.Title, request.Description,
                request.CategoryId, request.SubCategoryId, request.ItemId,
                request.AssignedToUserId, CurrentUserId(), request.DueDate);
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

    // GET /api/tasks/mine — tasks assigned to the current user
    [HttpGet("mine")]
    public async Task<ActionResult<ApiResponse<IEnumerable<FinanceTask>>>> Mine([FromQuery] string? status)
    {
        var result = await _repo.ListByAssigneeAsync(CurrentUserId(), status);
        return Ok(ApiResponse<IEnumerable<FinanceTask>>.Ok(result));
    }

    // GET /api/tasks/created-by-me — tasks created by the current user
    [HttpGet("created-by-me")]
    public async Task<ActionResult<ApiResponse<IEnumerable<FinanceTask>>>> CreatedByMe([FromQuery] string? status)
    {
        var result = await _repo.ListByCreatorAsync(CurrentUserId(), status);
        return Ok(ApiResponse<IEnumerable<FinanceTask>>.Ok(result));
    }

    // POST /api/tasks/{id}/status — change status (assignee or admin)
    [HttpPost("{taskId}/status")]
    public async Task<ActionResult<ApiResponse<bool>>> UpdateStatus(long taskId, [FromBody] UpdateTaskStatusRequest request)
    {
        try
        {
            await _repo.UpdateStatusAsync(taskId, request.Status, CurrentUserId());
            return Ok(ApiResponse<bool>.Ok(true, $"Task marked {request.Status}"));
        }
        catch (SqlException ex) when (ex.Number is 50032 or 50033)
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

    // POST /api/tasks/{id}/attachments — upload one or more files
    private const long MaxFileSize = 25 * 1024 * 1024;
    private static readonly HashSet<string> AllowedExtensions = new(StringComparer.OrdinalIgnoreCase)
    {
        ".pdf", ".doc", ".docx", ".xls", ".xlsx", ".ppt", ".pptx",
        ".txt", ".csv", ".rtf", ".odt",
        ".jpg", ".jpeg", ".png", ".gif", ".bmp", ".svg", ".webp",
        ".zip", ".rar", ".7z",
        ".msg", ".eml"
    };

    [HttpPost("{taskId}/attachments")]
    public async Task<ActionResult<ApiResponse<bool>>> UploadAttachments(long taskId, [FromForm] List<IFormFile> files)
    {
        if (files == null || files.Count == 0)
            return BadRequest(ApiResponse<bool>.Fail("No files provided."));

        foreach (var f in files)
        {
            if (f.Length > MaxFileSize)
                return BadRequest(ApiResponse<bool>.Fail($"File '{f.FileName}' exceeds 25 MB."));
            var ext = Path.GetExtension(f.FileName);
            if (!AllowedExtensions.Contains(ext))
                return BadRequest(ApiResponse<bool>.Fail($"File type '{ext}' is not allowed."));
        }

        var basePath = Environment.GetEnvironmentVariable("ATTACHMENT_BASE_PATH")
            ?? Path.Combine(Directory.GetCurrentDirectory(), "Uploads", "task_attachments");
        Directory.CreateDirectory(basePath);

        foreach (var f in files)
        {
            var originalFileName = Path.GetFileName(f.FileName);
            var storedFileName = $"task_{taskId}_{originalFileName}";
            var filePath = Path.Combine(basePath, storedFileName);
            var counter = 1;
            var name = Path.GetFileNameWithoutExtension(originalFileName);
            var ext  = Path.GetExtension(originalFileName);
            while (System.IO.File.Exists(filePath))
            {
                storedFileName = $"task_{taskId}_{name}_{counter}{ext}";
                filePath = Path.Combine(basePath, storedFileName);
                counter++;
            }
            using (var stream = new FileStream(filePath, FileMode.Create))
                await f.CopyToAsync(stream);
            await _repo.InsertAttachmentAsync(taskId, originalFileName, storedFileName, CurrentUserId());
        }

        return Ok(ApiResponse<bool>.Ok(true, "Files uploaded."));
    }
}
