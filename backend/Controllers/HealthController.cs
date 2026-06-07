using Microsoft.AspNetCore.Mvc;

namespace TicketingSystem.API.Controllers;

[ApiController]
public class HealthController : ControllerBase
{
    /// <summary>
    /// Liveness probe - minimal welcome + status. Public, no auth, no sensitive info.
    /// </summary>
    [HttpGet("/api/health")]
    public IActionResult Health()
    {
        return Ok(new { message = "Welcome to Ticketing System API", status = "healthy" });
    }
}
