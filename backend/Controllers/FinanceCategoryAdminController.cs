using System.Security.Claims;
using TicketingSystem.API.Models.DTOs;
using TicketingSystem.API.Services.Interfaces;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;

namespace TicketingSystem.API.Controllers;

// Admin-only management of Finance category metadata (currently just the
// AttachmentsRequired flag). Sits alongside the Business Units admin
// controller under /api/admin/* so the URL tree mirrors the sidebar layout.
[ApiController]
[Route("api/admin/categories")]
[Authorize(Roles = "Admin")]
public class FinanceCategoryAdminController : ControllerBase
{
    private readonly ISLAService _slaService;

    public FinanceCategoryAdminController(ISLAService slaService)
    {
        _slaService = slaService;
    }

    private int CurrentUserId() => int.TryParse(User.FindFirst(ClaimTypes.NameIdentifier)?.Value, out var id) ? id : 0;

    [HttpGet]
    public async Task<ActionResult<ApiResponse<IEnumerable<CategoryConfigDTO>>>> List()
    {
        var result = await _slaService.ListCategoryConfigAsync();
        return Ok(ApiResponse<IEnumerable<CategoryConfigDTO>>.Ok(result));
    }

    [HttpPost("{id}/attachments-required")]
    public async Task<ActionResult<ApiResponse<bool>>> SetAttachmentsRequired(long id, [FromBody] SetAttachmentsRequiredRequest request)
    {
        try
        {
            await _slaService.SetAttachmentsRequiredAsync(id, request.AttachmentsRequired, CurrentUserId());
            return Ok(ApiResponse<bool>.Ok(true, request.AttachmentsRequired
                ? "Attachments now required for this category"
                : "Attachments now optional for this category"));
        }
        catch (SqlException ex) when (ex.Number == 50013)
        {
            return NotFound(ApiResponse<bool>.Fail(ex.Message));
        }
    }
}
