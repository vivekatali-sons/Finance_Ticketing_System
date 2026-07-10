using System.Data;
using Dapper;
using TicketingSystem.API.Configuration;
using TicketingSystem.API.Models.DTOs;
using TicketingSystem.API.Repositories.Interfaces;

namespace TicketingSystem.API.Repositories;

public class WhitelistedDomainRepository : BaseRepository, IWhitelistedDomainRepository
{
    public WhitelistedDomainRepository(DatabaseSettings dbSettings) : base(dbSettings) { }

    public async Task<IEnumerable<WhitelistedDomainDTO>> ListAsync()
        => await QueryAsync<WhitelistedDomainDTO>("usp_WhitelistedDomain_List");

    public async Task<int> CreateAsync(string domain)
    {
        using var connection = CreateConnection();
        var p = new DynamicParameters();
        p.Add("@Domain", domain);
        p.Add("@NewId", dbType: DbType.Int32, direction: ParameterDirection.Output);
        await connection.ExecuteAsync("usp_WhitelistedDomain_Create", p, commandType: CommandType.StoredProcedure);
        return p.Get<int>("@NewId");
    }

    public async Task DeleteAsync(int domainId)
        => await ExecuteAsync("usp_WhitelistedDomain_Delete", new { DomainId = domainId });

    public async Task<bool> IsAllowedAsync(string domain)
        => await QueryFirstOrDefaultAsync<bool>("usp_WhitelistedDomain_IsAllowed", new { Domain = domain });
}
