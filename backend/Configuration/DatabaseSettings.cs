namespace TicketingSystem.API.Configuration;

public class DatabaseSettings
{
    public string Server { get; set; } = string.Empty;
    public string Database { get; set; } = string.Empty;
    public string UserId { get; set; } = string.Empty;
    public string Password { get; set; } = string.Empty;

    public string ConnectionString =>
        $"Server={Server};Database={Database};User Id={UserId};Password={Password};TrustServerCertificate=True;";
}
