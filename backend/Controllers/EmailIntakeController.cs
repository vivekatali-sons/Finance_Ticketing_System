using TicketingSystem.API.Middleware;
using TicketingSystem.API.Models.DTOs;
using TicketingSystem.API.Repositories.Interfaces;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace TicketingSystem.API.Controllers;

// Manages the email-ticket-creation policy (who may open a ticket by email).
// Backed by Finance_PollerSetting (policy + internal domains) + Finance_EmailSenderRule
// (explicit block/allow). Honored by usp_FinanceEmail_CreateUnassignedTicket.
[ApiController]
[Route("api/email-intake")]
[Authorize]
public class EmailIntakeController : ControllerBase
{
    private readonly IEmailIntakeRepository _repo;
    public EmailIntakeController(IEmailIntakeRepository repo) { _repo = repo; }

    [HttpGet]
    [RequirePermission("users.view")]
    public async Task<ActionResult<ApiResponse<EmailIntakeDTO>>> Get()
        => Ok(ApiResponse<EmailIntakeDTO>.Ok(await _repo.GetAsync()));

    [HttpPost("settings")]
    [RequirePermission("users.manage")]
    public async Task<ActionResult<ApiResponse<bool>>> SaveSettings([FromBody] SaveEmailIntakeSettingsRequest req)
    {
        var policy = (req.Policy ?? "all").Trim().ToLowerInvariant();
        if (policy != "all" && policy != "external" && policy != "internal") policy = "all";
        await _repo.SaveSettingsAsync(policy, req.InternalDomains ?? "");
        return Ok(ApiResponse<bool>.Ok(true, "Settings saved"));
    }

    // POST (not DELETE): IIS blocks DELETE in this deployment.
    [HttpPost("rule")]
    [RequirePermission("users.manage")]
    public async Task<ActionResult<ApiResponse<int>>> AddRule([FromBody] AddEmailSenderRuleRequest req)
    {
        var type = (req.RuleType ?? "").Trim().ToLowerInvariant();
        if (string.IsNullOrWhiteSpace(req.Pattern) || (type != "block" && type != "allow"))
            return BadRequest(ApiResponse<int>.Fail("ruleType (block|allow) and pattern are required"));
        var id = await _repo.AddRuleAsync(type, req.Pattern);
        return Ok(ApiResponse<int>.Ok(id, type == "block" ? "Added to block list" : "Added to allow list"));
    }

    [HttpPost("rule/{id}/delete")]
    [RequirePermission("users.manage")]
    public async Task<ActionResult<ApiResponse<bool>>> DeleteRule(int id)
    {
        await _repo.DeleteRuleAsync(id);
        return Ok(ApiResponse<bool>.Ok(true, "Rule removed"));
    }
}
