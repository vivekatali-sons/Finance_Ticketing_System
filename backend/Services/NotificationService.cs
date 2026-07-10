using System.Net;
using Microsoft.Extensions.Configuration;
using TicketingSystem.API.Models.Entities;
using TicketingSystem.API.Repositories.Interfaces;
using TicketingSystem.API.Services.Interfaces;

namespace TicketingSystem.API.Services;

/// <summary>
/// Central task + ticket notification helper. Each method builds a token set
/// and renders the editable DB template for its category (IEmailTemplateService),
/// then enqueues via IEmailService (-> Finance_EmailOutbox -> Graph). All
/// methods are best-effort: a notification failure never breaks the action.
/// </summary>
public class NotificationService : INotificationService
{
    private readonly IEmailService _email;
    private readonly IUserRepository _users;
    private readonly IWorkOrderRepository _workOrders;
    private readonly IEmailTemplateService _templates;
    private readonly ILogger<NotificationService> _logger;
    private readonly string _frontendUrl;

    public NotificationService(
        IEmailService email,
        IUserRepository users,
        IWorkOrderRepository workOrders,
        IEmailTemplateService templates,
        IConfiguration config,
        ILogger<NotificationService> logger)
    {
        _email = email;
        _users = users;
        _workOrders = workOrders;
        _templates = templates;
        _logger = logger;
        // Config-driven (appsettings Frontend:BaseUrl) with env + default fallback.
        _frontendUrl = (config["Frontend:BaseUrl"]
            ?? Environment.GetEnvironmentVariable("FRONTEND_URL")
            ?? "http://localhost:4005").TrimEnd('/');
    }

    // ── Task / approval ─────────────────────────────────────────────────────
    public async Task NotifyTaskAssignedAsync(FinanceTask task)
    {
        if (string.IsNullOrWhiteSpace(task.AssignedToEmail)) { LogSkip("Task", task.TaskId, "assignee email"); return; }
        await SendAsync("TaskAssigned", task.AssignedToEmail!, task.ParentWorkOrderId, new()
        {
            ["Heading"] = "A task has been assigned to you",
            ["Intro"] = $"You have been assigned the task below on ticket #{task.ParentWorkOrderId}. Please action it before the due date.",
            ["Rows"] = TaskRows(task),
            ["Extra"] = task.RequiresApproval ? ExtraBlock("This task requires approval after you complete it.") : "",
            ["CtaLabel"] = "View task", ["CtaUrl"] = $"{_frontendUrl}/tasks/{task.TaskId}",
            ["TaskTitle"] = task.Title, ["TicketId"] = task.ParentWorkOrderId.ToString(),
        });
    }

    public async Task NotifyTaskOnHoldAsync(FinanceTask task, string? reason)
    {
        var wo = await SafeGetAsync(task.ParentWorkOrderId);
        // Notify the ticket requestor AND the parent ticket's assignee (technician).
        var recipients = new[] { await ResolveRequesterEmailAsync(wo ?? new WorkOrderDetail { WorkOrderId = task.ParentWorkOrderId }), wo?.TechnicianEmail }
            .Where(e => !string.IsNullOrWhiteSpace(e))
            .Select(e => e!.Trim())
            .Distinct(StringComparer.OrdinalIgnoreCase)
            .ToList();
        if (recipients.Count == 0) { LogSkip("Task", task.TaskId, "requester/technician email"); return; }
        foreach (var to in recipients)
            await SendAsync("TaskOnHold", to, task.ParentWorkOrderId, new()
            {
                ["Heading"] = "A task has been put on hold",
                ["Intro"] = $"The task \"{task.Title}\" on ticket #{task.ParentWorkOrderId} has been put on hold. We will resume it as soon as possible.",
                ["Rows"] = TaskRows(task),
                ["Extra"] = string.IsNullOrWhiteSpace(reason) ? "" : ExtraBlock($"Reason: {reason}"),
                ["CtaLabel"] = "View ticket", ["CtaUrl"] = $"{_frontendUrl}/tickets/{task.ParentWorkOrderId}",
                ["TaskTitle"] = task.Title, ["TicketId"] = task.ParentWorkOrderId.ToString(),
            });
    }

    public async Task NotifyApprovalRequiredAsync(FinanceTask task)
    {
        if (task.ApproverUserId is not int approverId || approverId <= 0) { LogSkip("Task", task.TaskId, "approver"); return; }
        string? to = null;
        try { to = (await _users.GetByIdAsync(approverId))?.Email; }
        catch (Exception ex) { _logger.LogWarning(ex, "Could not resolve approver {ApproverId} email for task {TaskId}", approverId, task.TaskId); }
        if (string.IsNullOrWhiteSpace(to)) { LogSkip("Task", task.TaskId, "approver email"); return; }
        await SendAsync("ApprovalRequired", to!, task.ParentWorkOrderId, new()
        {
            ["Heading"] = "A task is awaiting your approval",
            ["Intro"] = $"{task.AssignedToName ?? "An assignee"} completed \"{task.Title}\" on ticket #{task.ParentWorkOrderId} and it needs your approval.",
            ["Rows"] = TaskRows(task),
            ["Extra"] = string.IsNullOrWhiteSpace(task.CompletionRemarks) ? "" : ExtraBlock($"Completion remarks: {task.CompletionRemarks}"),
            ["CtaLabel"] = "Review & approve", ["CtaUrl"] = $"{_frontendUrl}/approvals",
            ["TaskTitle"] = task.Title, ["TicketId"] = task.ParentWorkOrderId.ToString(),
        });
    }

    public async Task NotifyApprovalDecisionAsync(FinanceTask task, bool approved, string? remarks)
    {
        if (string.IsNullOrWhiteSpace(task.AssignedToEmail)) { LogSkip("Task", task.TaskId, "assignee email"); return; }
        await SendAsync(approved ? "TaskApproved" : "TaskRejected", task.AssignedToEmail!, task.ParentWorkOrderId, new()
        {
            ["Heading"] = approved ? "Your task was approved" : "Your task was sent back for rework",
            ["Intro"] = approved
                ? $"Your task \"{task.Title}\" on ticket #{task.ParentWorkOrderId} has been approved and is now complete."
                : $"Your task \"{task.Title}\" on ticket #{task.ParentWorkOrderId} was sent back. Please address the feedback and resubmit it.",
            ["Rows"] = TaskRows(task),
            ["Extra"] = (!approved && !string.IsNullOrWhiteSpace(remarks)) ? ExtraBlock($"Reason: {remarks}") : "",
            ["CtaLabel"] = "View task", ["CtaUrl"] = $"{_frontendUrl}/tasks/{task.TaskId}",
            ["TaskTitle"] = task.Title, ["TicketId"] = task.ParentWorkOrderId.ToString(),
        });
    }

    // ── Ticket ────────────────────────────────────────────────────────────
    public async Task NotifyTicketAssignedAsync(long workOrderId)
    {
        var wo = await SafeGetAsync(workOrderId);
        if (wo == null) return;
        var to = wo.TechnicianEmail;
        // Fallback: the detail SP doesn't always hydrate TechnicianEmail (observed on
        // prod), so resolve it from Users by the assignee id rather than silently
        // dropping the "assigned to you" mail.
        if (string.IsNullOrWhiteSpace(to) && wo.TechnicianId is long tid)
        {
            try { to = await _workOrders.GetUserEmailAsync(tid); }
            catch (Exception ex) { _logger.LogWarning(ex, "Could not resolve assignee email for ticket #{WorkOrderId}", wo.WorkOrderId); }
        }
        if (string.IsNullOrWhiteSpace(to)) { LogSkip("Ticket", workOrderId, "technician email"); return; }
        await SendAsync("TicketAssigned", to!, wo.WorkOrderId, new()
        {
            ["Heading"] = "A ticket has been assigned to you",
            ["Intro"] = $"Ticket #{wo.WorkOrderId} has been assigned to you. Please review and action it.",
            ["Rows"] = TicketRows(wo), ["Extra"] = "",
            ["CtaLabel"] = "View ticket", ["CtaUrl"] = $"{_frontendUrl}/tickets/{wo.WorkOrderId}",
            ["TicketTitle"] = wo.Title ?? $"#{wo.WorkOrderId}", ["TicketId"] = wo.WorkOrderId.ToString(),
            ["Status"] = wo.StatusName ?? "",
        });
    }

    // Email the REQUESTER an acknowledgement when their ticket is created (with the
    // description + who it's assigned to). Sent alongside the assignee's "assigned to you".
    public async Task NotifyTicketCreatedAsync(long workOrderId)
    {
        var wo = await SafeGetAsync(workOrderId);
        if (wo == null) return;
        var to = await ResolveRequesterEmailAsync(wo);
        if (string.IsNullOrWhiteSpace(to)) { LogSkip("Ticket", workOrderId, "requester email"); return; }
        var assignedTo = string.IsNullOrWhiteSpace(wo.TechnicianName) ? "our finance team" : wo.TechnicianName!;
        await SendAsync("TicketCreated", to!, wo.WorkOrderId, new()
        {
            ["Heading"] = "Your ticket has been created",
            ["Intro"] = $"Your request (ticket #{wo.WorkOrderId}) has been created and is assigned to {assignedTo}. We will keep you updated.",
            ["Rows"] = TicketRows(wo), ["Extra"] = "",
            ["CtaLabel"] = "View ticket", ["CtaUrl"] = $"{_frontendUrl}/tickets/{wo.WorkOrderId}",
            ["TicketTitle"] = wo.Title ?? $"#{wo.WorkOrderId}", ["TicketId"] = wo.WorkOrderId.ToString(),
            ["Status"] = wo.StatusName ?? "",
        });
    }

    // Email the REQUESTER that their previously-unassigned ticket has now been
    // assigned to a technician (fired on triage-assign from the Unassigned queue).
    public async Task NotifyTicketAssignedToRequesterAsync(long workOrderId)
    {
        var wo = await SafeGetAsync(workOrderId);
        if (wo == null) return;
        var to = await ResolveRequesterEmailAsync(wo);
        if (string.IsNullOrWhiteSpace(to)) { LogSkip("Ticket", workOrderId, "requester email"); return; }
        var assignedTo = string.IsNullOrWhiteSpace(wo.TechnicianName) ? "our finance team" : wo.TechnicianName!;
        await SendAsync("TicketAssignedRequester", to!, wo.WorkOrderId, new()
        {
            ["Heading"] = "Your ticket has been assigned",
            ["Intro"] = $"Your request (ticket #{wo.WorkOrderId}) has been assigned to {assignedTo} and is now in progress. We will keep you updated.",
            ["Rows"] = TicketRows(wo), ["Extra"] = "",
            ["CtaLabel"] = "View ticket", ["CtaUrl"] = $"{_frontendUrl}/tickets/{wo.WorkOrderId}",
            ["TicketTitle"] = wo.Title ?? $"#{wo.WorkOrderId}", ["TicketId"] = wo.WorkOrderId.ToString(),
            ["Status"] = wo.StatusName ?? "",
        });
    }

    // Email the PREVIOUS assignee that the ticket moved off them. Called alongside
    // NotifyTicketAssignedAsync (which emails the NEW assignee), so a reassignment
    // notifies both parties. No-op if there was no previous assignee or it's unchanged.
    public async Task NotifyTicketReassignedAwayAsync(long workOrderId, long? previousTechnicianId, string? previousTechnicianEmail, string? reason)
    {
        if (previousTechnicianId is not long prevId) return;
        var wo = await SafeGetAsync(workOrderId);   // already reflects the NEW assignee
        if (wo == null) return;
        if (wo.TechnicianId == prevId) return;       // unchanged — nothing to notify
        var to = previousTechnicianEmail;
        if (string.IsNullOrWhiteSpace(to))
        {
            try { to = await _workOrders.GetUserEmailAsync(prevId); }
            catch (Exception ex) { _logger.LogWarning(ex, "Could not resolve previous-assignee email for ticket #{WorkOrderId}", workOrderId); }
        }
        if (string.IsNullOrWhiteSpace(to)) { LogSkip("Ticket", workOrderId, "previous-assignee email"); return; }
        var newAssignee = string.IsNullOrWhiteSpace(wo.TechnicianName) ? "another team member" : wo.TechnicianName!;
        await SendAsync("TicketReassigned", to!, wo.WorkOrderId, new()
        {
            ["Heading"] = "A ticket has been reassigned away from you",
            ["Intro"] = $"Ticket #{wo.WorkOrderId} is now assigned to {newAssignee} and is no longer assigned to you.",
            ["Rows"] = TicketRows(wo),
            ["Extra"] = string.IsNullOrWhiteSpace(reason) ? "" : ExtraBlock($"Reason: {reason}"),
            ["CtaLabel"] = "View ticket", ["CtaUrl"] = $"{_frontendUrl}/tickets/{wo.WorkOrderId}",
            ["TicketTitle"] = wo.Title ?? $"#{wo.WorkOrderId}", ["TicketId"] = wo.WorkOrderId.ToString(),
            ["Status"] = wo.StatusName ?? "",
        });
    }

    public async Task NotifyTicketResolvedAsync(long workOrderId)
    {
        var wo = await SafeGetAsync(workOrderId);
        if (wo == null) return;
        var to = await ResolveRequesterEmailAsync(wo);
        if (string.IsNullOrWhiteSpace(to)) { LogSkip("Ticket", workOrderId, "requester email"); return; }
        await SendAsync("TicketResolved", to!, wo.WorkOrderId, new()
        {
            ["Heading"] = "Your ticket has been resolved",
            ["Intro"] = $"Your request (ticket #{wo.WorkOrderId}) has been resolved. If anything still needs attention, just reply to this email.",
            ["Rows"] = TicketRows(wo),
            ["Extra"] = string.IsNullOrWhiteSpace(wo.Resolution) ? "" : ExtraBlock($"Resolution: {wo.Resolution}"),
            ["CtaLabel"] = "View ticket", ["CtaUrl"] = $"{_frontendUrl}/tickets/{wo.WorkOrderId}",
            ["TicketTitle"] = wo.Title ?? $"#{wo.WorkOrderId}", ["TicketId"] = wo.WorkOrderId.ToString(),
            ["Status"] = wo.StatusName ?? "Resolved",
        });
    }

    public async Task NotifyTicketStatusChangedAsync(long workOrderId, string previousStatus, string newStatus)
    {
        var wo = await SafeGetAsync(workOrderId);
        if (wo == null) return;
        var to = await ResolveRequesterEmailAsync(wo);
        if (string.IsNullOrWhiteSpace(to)) { LogSkip("Ticket", workOrderId, "requester email"); return; }
        await SendAsync("TicketStatusChanged", to!, wo.WorkOrderId, new()
        {
            ["Heading"] = "Your ticket status was updated",
            ["Intro"] = $"Ticket #{wo.WorkOrderId} changed from {previousStatus} to {newStatus}.",
            ["Rows"] = TicketRows(wo), ["Extra"] = "",
            ["CtaLabel"] = "View ticket", ["CtaUrl"] = $"{_frontendUrl}/tickets/{wo.WorkOrderId}",
            ["TicketTitle"] = wo.Title ?? $"#{wo.WorkOrderId}", ["TicketId"] = wo.WorkOrderId.ToString(),
            ["Status"] = newStatus,
        });
    }

    // Acknowledge to the REQUESTER that their ticket was cancelled (includes the
    // cancellation reason). Sent on status -> Cancelled and on unassigned-cancel.
    public async Task NotifyTicketCancelledAsync(long workOrderId, string? reason)
    {
        var wo = await SafeGetAsync(workOrderId);
        if (wo == null) return;
        var to = await ResolveRequesterEmailAsync(wo);
        if (string.IsNullOrWhiteSpace(to)) { LogSkip("Ticket", workOrderId, "requester email"); return; }
        await SendAsync("TicketCancelled", to!, wo.WorkOrderId, new()
        {
            ["Heading"] = "Your ticket has been cancelled",
            ["Intro"] = $"Your request (ticket #{wo.WorkOrderId}) has been cancelled and no further action will be taken. If this was not expected, please reply to this email.",
            ["Rows"] = TicketRows(wo),
            ["Extra"] = string.IsNullOrWhiteSpace(reason) ? "" : ExtraBlock($"Reason: {reason}"),
            ["CtaLabel"] = "View ticket", ["CtaUrl"] = $"{_frontendUrl}/tickets/{wo.WorkOrderId}",
            ["TicketTitle"] = wo.Title ?? $"#{wo.WorkOrderId}", ["TicketId"] = wo.WorkOrderId.ToString(),
            ["Status"] = wo.StatusName ?? "Cancelled",
        });
    }

    // ── helpers ─────────────────────────────────────────────────────────────
    private async Task SendAsync(string key, string to, long workOrderId, Dictionary<string, string?> tokens)
    {
        try
        {
            var (subject, body) = await _templates.RenderAsync(key, tokens);
            await _email.SendEmailAsync(to, subject, body, workOrderId, key);
        }
        catch (Exception ex) { _logger.LogWarning(ex, "Notification '{Key}' to {To} failed (continuing).", key, to); }
    }

    private async Task<string?> ResolveRequesterEmailAsync(WorkOrderDetail wo)
    {
        if (!string.IsNullOrWhiteSpace(wo.RequesterEmail)) return wo.RequesterEmail;
        try { return await _workOrders.GetRequesterEmailAsync(wo.WorkOrderId); }
        catch (Exception ex) { _logger.LogWarning(ex, "Could not resolve requester email for ticket #{WorkOrderId}", wo.WorkOrderId); return null; }
    }

    private async Task<WorkOrderDetail?> SafeGetAsync(long workOrderId)
    {
        try { return await _workOrders.GetByIdAsync(workOrderId); }
        catch (Exception ex) { _logger.LogWarning(ex, "Notification: could not load ticket #{WorkOrderId}", workOrderId); return null; }
    }

    private void LogSkip(string kind, long id, string missing)
        => _logger.LogInformation("{Kind} #{Id}: no {Missing} — skipping notification.", kind, id, missing);

    private static string Row(string label, string? value)
        => string.IsNullOrWhiteSpace(value) ? "" : $"<p class=\"meta\">{Enc(label)}: {Enc(value)}</p>";

    private static string TaskRows(FinanceTask t) =>
        Row("Ticket", $"#{t.ParentWorkOrderId}" + (string.IsNullOrWhiteSpace(t.ParentTicketTitle) ? "" : $" · {t.ParentTicketTitle}")) +
        Row("Category", (t.CategoryName ?? "-") + (string.IsNullOrWhiteSpace(t.ItemName) ? "" : $" · {t.ItemName}")) +
        Row("Expected resolution by",t.DueDate?.ToString("dd MMM yyyy, HH:mm"));

    private static string TicketRows(WorkOrderDetail w) =>
        Row("Ticket", $"#{w.WorkOrderId}") +
        Row("Subject", w.Title) +
        Row("Requester", w.RequesterName) +
        Row("Category", (w.CategoryName ?? "-") + (string.IsNullOrWhiteSpace(w.ItemName) ? "" : $" · {w.ItemName}")) +
        Row("Status", w.StatusName) +
        Row("Expected resolution by",w.DueDate?.ToString("dd MMM yyyy, HH:mm"));

    private static string ExtraBlock(string text)
        => $"<p style=\"margin:10px 0;padding:10px 14px;background:#FFF8E6;border-left:3px solid #B8962E;border-radius:4px;\">{Enc(text)}</p>";

    private static string Enc(string? s) => WebUtility.HtmlEncode(s ?? string.Empty);
}
