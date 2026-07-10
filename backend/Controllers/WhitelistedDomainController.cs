using TicketingSystem.API.Middleware;
using TicketingSystem.API.Models.DTOs;
using TicketingSystem.API.Repositories.Interfaces;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace TicketingSystem.API.Controllers;

[ApiController]
[Route("api/whitelisted-domains")]
[Authorize]
public class WhitelistedDomainController : ControllerBase
{
    private readonly IWhitelistedDomainRepository _repo;
    public WhitelistedDomainController(IWhitelistedDomainRepository repo) { _repo = repo; }

    [HttpGet]
    [RequirePermission("users.view")]
    public async Task<ActionResult<ApiResponse<IEnumerable<WhitelistedDomainDTO>>>> GetAll()
        => Ok(ApiResponse<IEnumerable<WhitelistedDomainDTO>>.Ok(await _repo.ListAsync()));

    [HttpPost]
    [RequirePermission("users.manage")]
    public async Task<ActionResult<ApiResponse<int>>> Create([FromBody] CreateWhitelistedDomainRequest request)
    {
        if (string.IsNullOrWhiteSpace(request.Domain))
            return BadRequest(ApiResponse<int>.Fail("Domain is required"));
        var id = await _repo.CreateAsync(request.Domain);
        return Ok(ApiResponse<int>.Ok(id, "Domain whitelisted"));
    }

    // POST (not DELETE): IIS blocks DELETE in this deployment.
    [HttpPost("{id}/delete")]
    [RequirePermission("users.manage")]
    public async Task<ActionResult<ApiResponse<bool>>> Delete(int id)
    {
        await _repo.DeleteAsync(id);
        return Ok(ApiResponse<bool>.Ok(true, "Domain removed"));
    }
}
