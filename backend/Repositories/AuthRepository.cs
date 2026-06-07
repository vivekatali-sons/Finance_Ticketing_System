using System.Data;
using Dapper;
using TicketingSystem.API.Models.DTOs;
using TicketingSystem.API.Repositories.Interfaces;
using Microsoft.Data.SqlClient;

namespace TicketingSystem.API.Repositories;

public class AuthRepository : IAuthRepository
{
    private readonly string _edpConnectionString;

    public AuthRepository(string edpConnectionString)
    {
        _edpConnectionString = edpConnectionString;
    }

    public async Task<TokenRedirectResult?> ValidateTokenAsync(string tokenId)
    {
        using var connection = new SqlConnection(_edpConnectionString);
        return await connection.QueryFirstOrDefaultAsync<TokenRedirectResult>(
            "sp_token_redirect",
            new { action = "read", tokenid = tokenId },
            commandType: CommandType.StoredProcedure
        );
    }
}
