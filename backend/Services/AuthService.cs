using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using System.Text;
using TicketingSystem.API.Configuration;
using TicketingSystem.API.Models.DTOs;
using TicketingSystem.API.Repositories.Interfaces;
using TicketingSystem.API.Services.Interfaces;
using Microsoft.IdentityModel.Tokens;

namespace TicketingSystem.API.Services;

public class AuthService : IAuthService
{
    private readonly IUserRepository _userRepository;
    private readonly IPermissionRepository _permissionRepository;
    private readonly IAuthRepository _authRepository;
    private readonly IWhitelistedDomainRepository _whitelistedDomainRepository;
    private readonly JwtSettings _jwtSettings;
    private readonly ILogger<AuthService> _logger;

    // Role id auto-provisioned EDP users get: 'User' (own-ticket scope, create only).
    private const int AUTO_PROVISION_ROLE_ID = 2;

    public AuthService(
        IUserRepository userRepository,
        IPermissionRepository permissionRepository,
        IAuthRepository authRepository,
        IWhitelistedDomainRepository whitelistedDomainRepository,
        JwtSettings jwtSettings,
        ILogger<AuthService> logger)
    {
        _userRepository = userRepository;
        _permissionRepository = permissionRepository;
        _authRepository = authRepository;
        _whitelistedDomainRepository = whitelistedDomainRepository;
        _jwtSettings = jwtSettings;
        _logger = logger;
    }

    public async Task<LoginResponse?> LoginWithTokenAsync(string token)
    {
        var tokenResult = await _authRepository.ValidateTokenAsync(token);
        if (tokenResult == null)
        {
            _logger.LogWarning("Token redirect validation failed: token not found");
            return null;
        }

        if (tokenResult.IsExpired)
        {
            _logger.LogWarning("Token redirect validation failed: token already expired for user {UserId}", tokenResult.UserId);
            return null;
        }

        // UserId from token redirect table contains the login ID (email/UPN)
        // Username contains the display name - we need UserId to match against Users.Username
        _logger.LogInformation("Token validated for UserId: {UserId}, Username: {Username}, EmpId: {EmpId}",
            tokenResult.UserId, tokenResult.Username, tokenResult.UserEmpId);

        var user = await _userRepository.GetByUsernameAsync(tokenResult.UserId);

        // Auto-provision: not a local user yet, but their email domain is whitelisted →
        // create them as a 'User' (own-ticket scope) so they can log in via the portal.
        if (user == null)
        {
            var loginId = tokenResult.UserId?.Trim() ?? "";
            var at = loginId.LastIndexOf('@');
            var domain = at >= 0 ? loginId[(at + 1)..] : "";
            if (!string.IsNullOrEmpty(domain) && await _whitelistedDomainRepository.IsAllowedAsync(domain))
            {
                var lockedHash = BCrypt.Net.BCrypt.HashPassword(Guid.NewGuid().ToString());
                var fullName = string.IsNullOrWhiteSpace(tokenResult.Username) ? loginId : tokenResult.Username;
                var newId = await _userRepository.CreateAsync(loginId, lockedHash, loginId, fullName, AUTO_PROVISION_ROLE_ID);
                user = await _userRepository.GetByIdAsync(newId);
                _logger.LogInformation("Auto-provisioned portal user '{LoginId}' (domain {Domain}) as User #{NewId}", loginId, domain, newId);
            }
            else
            {
                _logger.LogWarning("Token redirect login rejected: '{LoginId}' not a local user and domain '{Domain}' is not whitelisted", loginId, domain);
            }
        }

        if (user == null || !user.IsActive)
        {
            _logger.LogWarning("User not found or inactive for token redirect UserId: {UserId}", tokenResult.UserId);
            return null;
        }

        return await BuildLoginResponse(user.UserId, user.Username, user.FullName, user.Email, user.Role);
    }

    public async Task<LoginResponse?> DevLoginAsync(string username)
    {
        var user = await _userRepository.GetByUsernameAsync(username);
        if (user == null || !user.IsActive)
        {
            _logger.LogWarning("Dev login failed: user not found or inactive for username: {Username}", username);
            return null;
        }

        return await BuildLoginResponse(user.UserId, user.Username, user.FullName, user.Email, user.Role);
    }

    public async Task<LoginResponse?> PasswordLoginAsync(string username, string password)
    {
        var user = await _userRepository.GetByUsernameAsync(username);
        if (user == null || !user.IsActive)
        {
            _logger.LogWarning("Password login failed: user not found or inactive for username: {Username}", username);
            return null;
        }

        if (!BCrypt.Net.BCrypt.Verify(password, user.PasswordHash))
        {
            _logger.LogWarning("Password login failed: invalid password for username: {Username}", username);
            return null;
        }

        return await BuildLoginResponse(user.UserId, user.Username, user.FullName, user.Email, user.Role);
    }

    public async Task<UserInfo?> GetCurrentUserAsync(int userId)
    {
        var user = await _userRepository.GetByIdAsync(userId);
        if (user == null)
            return null;

        var (permissions, ticketScope) = await GetUserPermissions(user.UserId, user.Role);

        return new UserInfo
        {
            UserId = user.UserId,
            Username = user.Username,
            FullName = user.FullName ?? user.Username,
            Email = user.Email ?? "",
            Role = user.Role,
            Permissions = permissions,
            TicketScope = ticketScope
        };
    }

    public string GenerateToken(int userId, string username, string role, List<string> permissions, string ticketScope)
    {
        var key = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(_jwtSettings.Secret));
        var credentials = new SigningCredentials(key, SecurityAlgorithms.HmacSha256);

        var claims = new List<Claim>
        {
            new(ClaimTypes.NameIdentifier, userId.ToString()),
            new(ClaimTypes.Name, username),
            new(ClaimTypes.Role, role),
            new(JwtRegisteredClaimNames.Jti, Guid.NewGuid().ToString()),
            new("ticketScope", ticketScope)
        };

        // Add permission claims
        foreach (var perm in permissions)
        {
            claims.Add(new Claim("permission", perm));
        }

        var token = new JwtSecurityToken(
            issuer: _jwtSettings.Issuer,
            audience: _jwtSettings.Audience,
            claims: claims,
            expires: DateTime.UtcNow.AddMinutes(_jwtSettings.ExpiryMinutes),
            signingCredentials: credentials
        );

        return new JwtSecurityTokenHandler().WriteToken(token);
    }

    private async Task<(List<string> permissions, string ticketScope)> GetUserPermissions(int userId, string role)
    {
        List<string> permissions;
        string ticketScope;

        if (role == "Admin")
        {
            var allPerms = await _permissionRepository.GetAllAsync();
            permissions = allPerms.Select(p => p.PermissionKey).ToList();
            ticketScope = "all";
        }
        else
        {
            permissions = (await _permissionRepository.GetPermissionKeysByUserIdAsync(userId)).ToList();
            ticketScope = await _permissionRepository.GetTicketScopeByUserIdAsync(userId);
        }

        return (permissions, ticketScope);
    }

    private async Task<LoginResponse> BuildLoginResponse(int userId, string username, string? fullName, string? email, string role)
    {
        var (permissions, ticketScope) = await GetUserPermissions(userId, role);

        var token = GenerateToken(userId, username, role, permissions, ticketScope);
        var expiresAt = DateTime.UtcNow.AddMinutes(_jwtSettings.ExpiryMinutes);

        return new LoginResponse
        {
            Token = token,
            Username = username,
            FullName = fullName ?? username,
            Email = email ?? "",
            Role = role,
            ExpiresAt = expiresAt,
            Permissions = permissions,
            TicketScope = ticketScope
        };
    }
}
