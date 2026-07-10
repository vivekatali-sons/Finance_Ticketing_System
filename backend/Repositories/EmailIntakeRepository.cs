using System.Data;
using Dapper;
using TicketingSystem.API.Configuration;
using TicketingSystem.API.Models.DTOs;
using TicketingSystem.API.Repositories.Interfaces;

namespace TicketingSystem.API.Repositories;

public class EmailIntakeRepository : BaseRepository, IEmailIntakeRepository
{
    public EmailIntakeRepository(DatabaseSettings dbSettings) : base(dbSettings) { }

    public async Task<EmailIntakeDTO> GetAsync()
    {
        using var conn = CreateConnection();
        using var multi = await conn.QueryMultipleAsync("usp_EmailIntake_Get", commandType: CommandType.StoredProcedure);
        var settings = await multi.ReadFirstOrDefaultAsync<EmailIntakeSettingsRow>() ?? new EmailIntakeSettingsRow();
        var rules = (await multi.ReadAsync<EmailSenderRuleDTO>()).ToList();
        return new EmailIntakeDTO
        {
            Policy = string.IsNullOrWhiteSpace(settings.Policy) ? "all" : settings.Policy,
            InternalDomains = settings.InternalDomains ?? "",
            Rules = rules,
        };
    }

    public async Task SaveSettingsAsync(string policy, string internalDomains)
        => await ExecuteAsync("usp_EmailIntake_SetSettings", new { Policy = policy, InternalDomains = internalDomains });

    public async Task<int> AddRuleAsync(string ruleType, string pattern)
    {
        using var conn = CreateConnection();
        var p = new DynamicParameters();
        p.Add("@RuleType", ruleType);
        p.Add("@Pattern", pattern);
        p.Add("@NewId", dbType: DbType.Int32, direction: ParameterDirection.Output);
        await conn.ExecuteAsync("usp_EmailIntake_AddRule", p, commandType: CommandType.StoredProcedure);
        return p.Get<int>("@NewId");
    }

    public async Task DeleteRuleAsync(int id)
        => await ExecuteAsync("usp_EmailIntake_DeleteRule", new { Id = id });
}
