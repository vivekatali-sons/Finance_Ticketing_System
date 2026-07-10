using Microsoft.Data.SqlClient;
using Microsoft.Extensions.Configuration;

namespace Finance.GraphPoller.Infrastructure;

/// <summary>
/// Single place that knows how to build an open-able SqlConnection. Keeps the
/// connection string lookup out of every repository.
///
/// The connection string is read from ConnectionStrings:FinanceDb in
/// appsettings.json (or overridden via env var ConnectionStrings__FinanceDb
/// at runtime — useful in prod).
/// </summary>
public sealed class SqlConnectionFactory
{
    private readonly string _connectionString;

    public SqlConnectionFactory(IConfiguration cfg)
    {
        _connectionString = cfg.GetConnectionString("FinanceDb")
            ?? throw new InvalidOperationException(
                "ConnectionStrings:FinanceDb is missing from appsettings.json");
    }

    public SqlConnection Create() => new(_connectionString);
}
