using TicketingSystem.API.Models.DTOs;
using TicketingSystem.API.Repositories.Interfaces;
using TicketingSystem.API.Services.Interfaces;
using Microsoft.Extensions.Logging;

namespace TicketingSystem.API.Services;

public class ConversationService : IConversationService
{
    private readonly IConversationRepository _conversationRepository;
    private readonly IAttachmentRepository _attachmentRepository;
    private readonly IEmailService _emailService;
    private readonly ILogger<ConversationService> _logger;

    public ConversationService(
        IConversationRepository conversationRepository,
        IAttachmentRepository attachmentRepository,
        IEmailService emailService,
        ILogger<ConversationService> logger)
    {
        _conversationRepository = conversationRepository;
        _attachmentRepository = attachmentRepository;
        _emailService = emailService;
        _logger = logger;
    }

    public async Task<IEnumerable<ConversationListItemDTO>> GetByWorkOrderIdAsync(long workOrderId)
    {
        var conversations = await _conversationRepository.GetByWorkOrderIdAsync(workOrderId);

        return conversations.Select(c => new ConversationListItemDTO
        {
            ConversationId = c.ConversationId,
            ConvTitle = c.ConvTitle,
            CreatedOn = c.CreatedOn,
            ReceivedEmailId = c.ReceivedEmailId,
            SenderName = c.SenderName,
            IsIncoming = c.IsIncoming
        });
    }

    public async Task<ConversationDetailDTO?> GetByIdAsync(long conversationId)
    {
        try
        {
            _logger.LogInformation("Fetching conversation {Id} from repository", conversationId);
            var conversation = await _conversationRepository.GetByIdAsync(conversationId);

            if (conversation == null)
            {
                _logger.LogWarning("Conversation {Id} returned null from repository", conversationId);
                return null;
            }

            _logger.LogInformation("Conversation {Id} found, mapping to DTO", conversationId);
            return new ConversationDetailDTO
            {
                ConversationId = conversation.ConversationId,
                WorkOrderId = conversation.WorkOrderId,
                ConvTitle = conversation.ConvTitle,
                ConvBody = conversation.ConvBody,
                ReceivedEmailId = conversation.ReceivedEmailId,
                SenderName = conversation.SenderName,
                SenderEmail = conversation.SenderEmail,
                CreatedOn = conversation.CreatedOn,
                AttachmentPath = conversation.AttachmentPath,
                IsIncoming = conversation.IsIncoming
            };
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Error fetching conversation {Id}: {Message}", conversationId, ex.Message);
            throw;
        }
    }

    public async Task<long> CreateReplyAsync(CreateConversationReplyRequest request, long userId, List<string>? attachmentFilePaths)
    {
        try
        {
            // 1. Create conversation record
            var conversationId = await _conversationRepository.CreateAsync(
                request.WorkOrderId,
                request.To,
                request.Cc,
                request.Subject,
                request.Body,
                userId
            );

            _logger.LogInformation("Conversation reply created with ID {ConversationId} for WorkOrder {WorkOrderId}",
                conversationId, request.WorkOrderId);

            // 2. Save attachment records
            if (attachmentFilePaths != null)
            {
                foreach (var filePath in attachmentFilePaths)
                {
                    var fileName = Path.GetFileName(filePath);
                    await _attachmentRepository.SaveConversationAttachmentAsync(
                        conversationId, request.WorkOrderId, fileName, filePath);
                }
            }

            // 3. Send email with attachments
            await _emailService.SendEmailWithAttachmentsAsync(
                request.To,
                request.Cc,
                request.Subject,
                request.Body,
                attachmentFilePaths,
                request.WorkOrderId,
                "ConversationReply"
            );

            return conversationId;
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Error creating conversation reply for WorkOrder {WorkOrderId}", request.WorkOrderId);
            throw;
        }
    }
}
