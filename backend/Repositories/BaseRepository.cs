using System.Data;
using Dapper;
using TicketingSystem.API.Configuration;
using Microsoft.Data.SqlClient;

namespace TicketingSystem.API.Repositories;

public abstract class BaseRepository
{
    protected readonly string _connectionString;

    protected BaseRepository(DatabaseSettings dbSettings)
    {
        _connectionString = dbSettings.ConnectionString;
    }

    protected IDbConnection CreateConnection()
    {
        return new SqlConnection(_connectionString);
    }

    protected async Task<IEnumerable<T>> QueryAsync<T>(string storedProcedure, object? parameters = null, int? commandTimeout = null)
    {
        using var connection = CreateConnection();
        return await connection.QueryAsync<T>(
            storedProcedure,
            parameters,
            commandType: CommandType.StoredProcedure,
            commandTimeout: commandTimeout
        );
    }

    protected async Task<T?> QueryFirstOrDefaultAsync<T>(string storedProcedure, object? parameters = null, int? commandTimeout = null)
    {
        using var connection = CreateConnection();
        return await connection.QueryFirstOrDefaultAsync<T>(
            storedProcedure,
            parameters,
            commandType: CommandType.StoredProcedure,
            commandTimeout: commandTimeout
        );
    }

    protected async Task<T> QuerySingleAsync<T>(string storedProcedure, object? parameters = null)
    {
        using var connection = CreateConnection();
        return await connection.QuerySingleAsync<T>(
            storedProcedure,
            parameters,
            commandType: CommandType.StoredProcedure
        );
    }

    protected async Task<int> ExecuteAsync(string storedProcedure, object? parameters = null, int? commandTimeout = null)
    {
        using var connection = CreateConnection();
        return await connection.ExecuteAsync(
            storedProcedure,
            parameters,
            commandType: CommandType.StoredProcedure,
            commandTimeout: commandTimeout
        );
    }

    protected async Task<T> ExecuteScalarAsync<T>(string storedProcedure, object? parameters = null)
    {
        using var connection = CreateConnection();
        return await connection.ExecuteScalarAsync<T>(
            storedProcedure,
            parameters,
            commandType: CommandType.StoredProcedure
        );
    }
}
