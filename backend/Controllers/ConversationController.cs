using TicketingSystem.API.Models.DTOs;
using TicketingSystem.API.Middleware;
using TicketingSystem.API.Repositories.Interfaces;
using TicketingSystem.API.Services.Interfaces;
using System.Security.Claims;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace TicketingSystem.API.Controllers;

[ApiController]
[Route("api/conversations")]
[Authorize]
public class ConversationController : ControllerBase
{
    private readonly IConversationService _conversationService;
    private readonly IAttachmentRepository _attachmentRepository;
    private readonly ILogger<ConversationController> _logger;

    private static readonly HashSet<string> AllowedExtensions = new(StringComparer.OrdinalIgnoreCase)
    {
        ".pdf", ".doc", ".docx", ".xls", ".xlsx", ".ppt", ".pptx",
        ".txt", ".csv", ".rtf", ".odt",
        ".jpg", ".jpeg", ".png", ".gif", ".bmp", ".svg", ".webp",
        ".zip", ".rar", ".7z",
        ".msg", ".eml"
    };

    private const long MaxFileSize = 300L * 1024 * 1024; // 300 MB

    public ConversationController(
        IConversationService conversationService,
        IAttachmentRepository attachmentRepository,
        ILogger<ConversationController> logger)
    {
        _conversationService = conversationService;
        _attachmentRepository = attachmentRepository;
        _logger = logger;
    }

    [HttpGet("{id}")]
    public async Task<ActionResult<ApiResponse<ConversationDetailDTO>>> GetById(long id)
    {
        try
        {
            _logger.LogInformation("Loading conversation {ConversationId}", id);
            var result = await _conversationService.GetByIdAsync(id);
            if (result == null)
            {
                _logger.LogWarning("Conversation {ConversationId} not found", id);
                return NotFound(ApiResponse<ConversationDetailDTO>.Fail($"Conversation {id} not found"));
            }
            _logger.LogInformation("Conversation {ConversationId} loaded successfully", id);
            return Ok(ApiResponse<ConversationDetailDTO>.Ok(result));
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Error loading conversation {ConversationId}", id);
            return StatusCode(500, ApiResponse<ConversationDetailDTO>.Fail("An error occurred while loading the conversation"));
        }
    }

    [HttpGet("{id}/attachments")]
    public async Task<ActionResult<ApiResponse<IEnumerable<AttachmentDTO>>>> GetConversationAttachments(
        long id, [FromQuery] long workOrderId)
    {
        var result = await _attachmentRepository.GetByConversationIdAsync(workOrderId, id);
        return Ok(ApiResponse<IEnumerable<AttachmentDTO>>.Ok(result));
    }

    // Compose/reply is gated: a User (no conversations.send_email) cannot send emails
    // from the app; they reply from their own inbox and the poller maps it back.
    [HttpPost("reply")]
    [RequirePermission("conversations.send_email")]
    public async Task<ActionResult<ApiResponse<long>>> Reply(
        [FromForm] long workOrderId,
        [FromForm] string to,
        [FromForm] string? cc,
        [FromForm] string subject,
        [FromForm] string body,
        [FromForm] List<IFormFile>? attachments,
        [FromForm] long? taskId = null)
    {
        try
        {
            // Extract user ID from JWT
            var userIdClaim = User.FindFirst(ClaimTypes.NameIdentifier)?.Value;
            if (!long.TryParse(userIdClaim, out var userId))
            {
                return Unauthorized(ApiResponse<long>.Fail("User not authenticated"));
            }

            // Validate attachments
            if (attachments != null)
            {
                foreach (var file in attachments)
                {
                    if (file.Length > MaxFileSize)
                        return BadRequest(ApiResponse<long>.Fail($"File '{file.FileName}' exceeds the maximum size of 300 MB"));

                    var ext = Path.GetExtension(file.FileName);
                    if (!AllowedExtensions.Contains(ext))
                        return BadRequest(ApiResponse<long>.Fail($"File type '{ext}' is not allowed"));
                }
            }

            // Save uploaded files to disk
            var attachmentFilePaths = new List<string>();
            if (attachments != null && attachments.Count > 0)
            {
                var basePath = Environment.GetEnvironmentVariable("ATTACHMENT_BASE_PATH")
                    ?? Path.Combine(Directory.GetCurrentDirectory(), "Uploads", "req_attachments");
                Directory.CreateDirectory(basePath);

                foreach (var file in attachments)
                {
                    var originalFileName = Path.GetFileName(file.FileName);
                    var storedFileName = $"{workOrderId}_{originalFileName}";
                    var filePath = Path.Combine(basePath, storedFileName);

                    // Handle duplicate filenames
                    var counter = 1;
                    var nameWithoutExt = Path.GetFileNameWithoutExtension(originalFileName);
                    var ext = Path.GetExtension(originalFileName);
                    while (System.IO.File.Exists(filePath))
                    {
                        storedFileName = $"{workOrderId}_{nameWithoutExt}_{counter}{ext}";
                        filePath = Path.Combine(basePath, storedFileName);
                        counter++;
                    }

                    using (var stream = new FileStream(filePath, FileMode.Create))
                    {
                        await file.CopyToAsync(stream);
                    }

                    attachmentFilePaths.Add(filePath);
                }
            }

            var request = new CreateConversationReplyRequest
            {
                WorkOrderId = workOrderId,
                To = to,
                Cc = cc,
                Subject = subject,
                Body = body,
                TaskId = taskId
            };

            var conversationId = await _conversationService.CreateReplyAsync(request, userId, attachmentFilePaths);

            return Ok(ApiResponse<long>.Ok(conversationId, "Reply sent successfully"));
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Error sending reply for WorkOrder {WorkOrderId}", workOrderId);
            return StatusCode(500, ApiResponse<long>.Fail("An error occurred while sending the reply"));
        }
    }
}
