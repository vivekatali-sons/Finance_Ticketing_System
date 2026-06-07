using System.Security.Claims;
using TicketingSystem.API.Models.DTOs;
using TicketingSystem.API.Repositories.Interfaces;
using TicketingSystem.API.Services.Interfaces;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.Configuration;

namespace TicketingSystem.API.Controllers;

[ApiController]
[Route("api/[controller]")]
public class AuthController : ControllerBase
{
    private readonly IAuthService _authService;
    private readonly IUserRepository _userRepository;
    private readonly IConfiguration _config;
    private readonly ILogger<AuthController> _logger;

    public AuthController(IAuthService authService, IUserRepository userRepository, IConfiguration config, ILogger<AuthController> logger)
    {
        _authService = authService;
        _userRepository = userRepository;
        _config = config;
        _logger = logger;
    }

    [HttpPost("token-login")]
    public async Task<ActionResult<ApiResponse<LoginResponse>>> TokenLogin([FromBody] TokenLoginRequest request)
    {
        if (string.IsNullOrWhiteSpace(request.Token))
        {
            return BadRequest(ApiResponse<LoginResponse>.Fail("Token is required"));
        }

        var result = await _authService.LoginWithTokenAsync(request.Token);
        if (result == null)
        {
            return Unauthorized(ApiResponse<LoginResponse>.Fail("Invalid or expired token. Please login again from the Intranet portal."));
        }

        return Ok(ApiResponse<LoginResponse>.Ok(result, "Login successful"));
    }

    [Authorize]
    [HttpGet("me")]
    public async Task<ActionResult<ApiResponse<UserInfo>>> GetCurrentUser()
    {
        var userIdClaim = User.FindFirst(ClaimTypes.NameIdentifier)?.Value;
        if (string.IsNullOrEmpty(userIdClaim) || !int.TryParse(userIdClaim, out var userId))
        {
            return Unauthorized(ApiResponse<UserInfo>.Fail("Invalid token"));
        }

        var user = await _authService.GetCurrentUserAsync(userId);
        if (user == null)
        {
            return NotFound(ApiResponse<UserInfo>.Fail("User not found"));
        }

        return Ok(ApiResponse<UserInfo>.Ok(user));
    }

    /// <summary>
    /// Dev-only login endpoint — allows login by username without intranet portal.
    /// Only available in Development environment.
    /// </summary>
    [HttpPost("dev-login")]
    public async Task<ActionResult<ApiResponse<LoginResponse>>> DevLogin(
        [FromBody] LoginRequest request,
        [FromServices] IWebHostEnvironment env)
    {
        if (!env.IsDevelopment())
        {
            return NotFound();
        }

        if (string.IsNullOrWhiteSpace(request.Username))
        {
            return BadRequest(ApiResponse<LoginResponse>.Fail("Username is required"));
        }

        var result = await _authService.DevLoginAsync(request.Username);
        if (result == null)
        {
            return Unauthorized(ApiResponse<LoginResponse>.Fail("User not found or inactive."));
        }

        return Ok(ApiResponse<LoginResponse>.Ok(result, "Login successful"));
    }

    [HttpPost("password-login")]
    public async Task<ActionResult<ApiResponse<LoginResponse>>> PasswordLogin([FromBody] LoginRequest request)
    {
        if (string.IsNullOrWhiteSpace(request.Username) || string.IsNullOrWhiteSpace(request.Password))
        {
            return BadRequest(ApiResponse<LoginResponse>.Fail("Username and password are required"));
        }

        var result = await _authService.PasswordLoginAsync(request.Username, request.Password);
        if (result == null)
        {
            return Unauthorized(ApiResponse<LoginResponse>.Fail("Invalid username or password."));
        }

        return Ok(ApiResponse<LoginResponse>.Ok(result, "Login successful"));
    }

    [Authorize]
    [HttpPost("logout")]
    public ActionResult<ApiResponse<object>> Logout()
    {
        return Ok(ApiResponse<object>.Ok(null, "Logout successful"));
    }

    // Bulk-add users into the local Users table so they can sign in via SSO.
    // Header X-Bootstrap-Secret must match the configured Bootstrap:Secret value.
    [HttpPost("bulk-add-users")]
    public async Task<ActionResult<ApiResponse<BulkAddUsersResponse>>> BulkAddUsers([FromBody] BulkAddUsersRequest request)
    {
        var configured = _config["Bootstrap:Secret"];
        if (string.IsNullOrWhiteSpace(configured))
            return StatusCode(503, ApiResponse<BulkAddUsersResponse>.Fail("Bootstrap:Secret is not configured on the server."));

        var provided = Request.Headers["X-Bootstrap-Secret"].FirstOrDefault();
        if (!string.Equals(provided, configured, StringComparison.Ordinal))
            return StatusCode(403, ApiResponse<BulkAddUsersResponse>.Fail("Invalid or missing X-Bootstrap-Secret header."));

        if (request?.Users == null || request.Users.Count == 0)
            return BadRequest(ApiResponse<BulkAddUsersResponse>.Fail("Provide at least one user."));

        var response = new BulkAddUsersResponse();
        // RoleId 2 = "User" (per seed). Caller can override per row.
        const int defaultRoleId = 2;
        var ssoOnlyHash = BCrypt.Net.BCrypt.HashPassword(Guid.NewGuid().ToString("N"));

        foreach (var row in request.Users)
        {
            var email = row.Email?.Trim().ToLowerInvariant();
            if (string.IsNullOrWhiteSpace(email) || !email.Contains('@'))
            {
                response.Failed++;
                response.Results.Add(new BulkAddUserResult { Email = row.Email ?? "", Status = "failed", Reason = "Invalid email" });
                continue;
            }

            try
            {
                var existing = await _userRepository.GetByUsernameAsync(email);
                if (existing != null)
                {
                    response.Skipped++;
                    response.Results.Add(new BulkAddUserResult { Email = email, Status = "skipped", UserId = existing.UserId, Reason = "User already exists" });
                    continue;
                }

                var fullName = string.IsNullOrWhiteSpace(row.FullName)
                    ? email.Split('@')[0].Replace('.', ' ')
                    : row.FullName!.Trim();
                var roleId = row.RoleId ?? defaultRoleId;

                var newId = await _userRepository.CreateAsync(email, ssoOnlyHash, email, fullName, roleId);
                response.Created++;
                response.Results.Add(new BulkAddUserResult { Email = email, Status = "created", UserId = newId });
            }
            catch (Exception ex)
            {
                _logger.LogWarning(ex, "Bulk-add failed for {Email}", email);
                response.Failed++;
                response.Results.Add(new BulkAddUserResult { Email = email, Status = "failed", Reason = ex.Message });
            }
        }

        return Ok(ApiResponse<BulkAddUsersResponse>.Ok(response, $"Created {response.Created}, skipped {response.Skipped}, failed {response.Failed}"));
    }
}
