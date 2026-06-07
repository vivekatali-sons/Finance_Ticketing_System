using TicketingSystem.API.Configuration;
using Microsoft.Data.SqlClient;
using Dapper;

namespace TicketingSystem.API.Services;

public static class DatabaseHealthCheck
{
    public static async Task EnsureDatabaseReady(DatabaseSettings dbSettings, ILogger logger)
    {
        // Step 1: Ensure the database itself exists (connect to master first)
        await EnsureDatabaseExists(dbSettings, logger);

        var connectionString = $"Server={dbSettings.Server};Database={dbSettings.Database};User Id={dbSettings.UserId};Password={dbSettings.Password};TrustServerCertificate=True;";

        try
        {
            using var connection = new SqlConnection(connectionString);
            await connection.OpenAsync();

            logger.LogInformation("Database connection successful: {Server}/{Database}", dbSettings.Server, dbSettings.Database);

            // Step 2: Check if critical tables exist. If not, run schema.sql
            var criticalTables = new[]
            {
                "Users", "RoleDefinition", "Permission", "RolePermission",
                "WorkOrder", "StatusDefinition", "PriorityDefinition", "CategoryDefinition",
                "Technicians", "SLADefinition", "WO_update_history", "WO_approvals",
                "WO_Conversation", "SDeskAttachment", "Holidays", "WorkingHours",
                "EMPLOYEE_LIST", "SubCategoryDefinition", "StatusReasonDefinition"
            };

            var missingTables = new List<string>();
            foreach (var table in criticalTables)
            {
                var exists = await connection.QueryFirstOrDefaultAsync<int?>(
                    "SELECT 1 FROM INFORMATION_SCHEMA.TABLES WHERE TABLE_NAME = @Table",
                    new { Table = table });
                if (exists == null) missingTables.Add(table);
            }

            if (missingTables.Count > 0)
            {
                logger.LogWarning("Missing {Count} critical tables. Auto-running schema.sql...", missingTables.Count);
                await connection.CloseAsync();
                await RunSqlFile(connectionString, "sql/01_schema.sql", logger);
                await RunSqlFile(connectionString, "sql/02_seed.sql", logger);
                await connection.OpenAsync();
                logger.LogInformation("Schema and seed applied.");
            }
            else
            {
                logger.LogInformation("All {Count} critical tables verified.", criticalTables.Length);
            }

            // Step 3: Check critical SPs
            var criticalSPs = new[]
            {
                "usp_WorkOrder_List", "usp_WorkOrder_GetById", "usp_WorkOrder_Create",
                "usp_WorkOrder_Update", "usp_WorkOrder_UpdateStatus", "usp_WorkOrder_AssignConsultant",
                "usp_Dashboard_Summary", "usp_User_GetByUsername", "usp_User_GetById",
                "usp_User_List", "usp_User_Create", "usp_User_GetPermissions",
                "usp_SLA_List", "usp_SLA_Create", "usp_SLA_GetByCategory",
                "usp_Role_List", "usp_Role_Create", "usp_RolePermission_Save",
                "usp_Holiday_List", "usp_Holiday_Create", "usp_WorkingHours_Get",
                "usp_Category_List", "usp_Priority_List", "usp_Status_List",
                "usp_Technician_List", "usp_Requester_List",
                "usp_Approval_Create", "usp_Approval_GetByWorkOrderId",
                "usp_Conversation_ListByWorkOrderId", "usp_Conversation_Create"
            };

            var missingSPs = new List<string>();
            foreach (var sp in criticalSPs)
            {
                var exists = await connection.QueryFirstOrDefaultAsync<int?>(
                    "SELECT 1 FROM sys.procedures WHERE name = @Name",
                    new { Name = sp });
                if (exists == null) missingSPs.Add(sp);
            }

            if (missingSPs.Count > 0)
            {
                logger.LogWarning("Missing {Count} critical stored procedures. Auto-running schema.sql to create them...", missingSPs.Count);
                await connection.CloseAsync();
                await RunSqlFile(connectionString, "sql/01_schema.sql", logger);
                await connection.OpenAsync();

                // Re-verify and report any still missing
                var stillMissing = new List<string>();
                foreach (var sp in missingSPs)
                {
                    var exists = await connection.QueryFirstOrDefaultAsync<int?>(
                        "SELECT 1 FROM sys.procedures WHERE name = @Name",
                        new { Name = sp });
                    if (exists == null) stillMissing.Add(sp);
                }
                if (stillMissing.Count > 0)
                    logger.LogError("After re-running schema.sql, {Count} SPs still missing: {SPs}", stillMissing.Count, string.Join(", ", stillMissing));
                else
                    logger.LogInformation("All previously-missing SPs created successfully.");
            }
            else
            {
                logger.LogInformation("All {Count} critical stored procedures verified.", criticalSPs.Length);
            }

            // Step 4: Ensure Requester view
            var requesterView = await connection.QueryFirstOrDefaultAsync<int?>(
                "SELECT 1 FROM sys.views WHERE name = 'Requester'");
            if (requesterView == null)
            {
                await connection.ExecuteAsync(
                    "CREATE VIEW dbo.Requester AS SELECT UserID AS RequesterId, FullName AS Full_Name, Email AS Email_Address FROM dbo.Users");
                logger.LogInformation("Requester view created.");
            }

            // Step 5: Populate EMPLOYEE_LIST if empty
            var empCount = await connection.QueryFirstOrDefaultAsync<int>("SELECT COUNT(*) FROM dbo.EMPLOYEE_LIST");
            if (empCount == 0)
            {
                await connection.ExecuteAsync(@"
                    INSERT INTO dbo.EMPLOYEE_LIST (emp_id, Emp_name, email, department, company_name)
                    SELECT CAST(u.UserID AS NVARCHAR(50)), u.FullName, u.Email, u.Role, 'Ali & Sons'
                    FROM dbo.Users u WHERE u.UserID > 0
                    AND NOT EXISTS (SELECT 1 FROM dbo.EMPLOYEE_LIST e WHERE e.emp_id = CAST(u.UserID AS NVARCHAR(50)))");
                logger.LogInformation("EMPLOYEE_LIST populated from Users.");
            }

            // Step 6: Auto-create admin users with default password
            var adminPassword = BCrypt.Net.BCrypt.HashPassword("Admin@123");
            var admins = new[]
            {
                new { Username = "vivek.k@ali-sons.com", FullName = "Vivek K", Email = "vivek.k@ali-sons.com" },
                new { Username = "sohail.iqbal@ali-sons.com", FullName = "Sohail Iqbal", Email = "sohail.iqbal@ali-sons.com" },
            };

            foreach (var admin in admins)
            {
                var exists = await connection.QueryFirstOrDefaultAsync<int?>(
                    "SELECT 1 FROM dbo.Users WHERE Username = @Username", new { admin.Username });
                if (exists == null)
                {
                    await connection.ExecuteAsync(@"
                        INSERT INTO dbo.Users (Username, PasswordHash, Email, FullName, Role, IsActive, CreatedDate, RoleId)
                        VALUES (@Username, @PasswordHash, @Email, @FullName, 'Admin', 1, GETDATE(), 1)",
                        new { admin.Username, PasswordHash = adminPassword, admin.Email, admin.FullName });
                    logger.LogInformation("Admin user '{Username}' created with default password 'Admin@123'.", admin.Username);
                }
                else
                {
                    logger.LogInformation("Admin user '{Username}' exists.", admin.Username);
                }
            }

            // Step 7: Ensure WorkingHours default
            var whCount = await connection.QueryFirstOrDefaultAsync<int>("SELECT COUNT(*) FROM dbo.WorkingHours");
            if (whCount == 0)
            {
                await connection.ExecuteAsync(@"
                    INSERT INTO dbo.WorkingHours (StartTime, EndTime, MondayWorking, TuesdayWorking, WednesdayWorking, ThursdayWorking, FridayWorking, SaturdayWorking, SundayWorking)
                    VALUES ('09:00:00', '18:00:00', 1, 1, 1, 1, 0, 0, 1)");
                logger.LogInformation("Default working hours (Sun-Thu 09:00-18:00) created.");
            }

            logger.LogInformation("Database health check completed.");
        }
        catch (SqlException ex)
        {
            logger.LogError(ex, "Database health check failed: {Server}/{Database}", dbSettings.Server, dbSettings.Database);
            throw;
        }
    }

    private static async Task EnsureDatabaseExists(DatabaseSettings dbSettings, ILogger logger)
    {
        var masterConn = $"Server={dbSettings.Server};Database=master;User Id={dbSettings.UserId};Password={dbSettings.Password};TrustServerCertificate=True;";
        try
        {
            using var conn = new SqlConnection(masterConn);
            await conn.OpenAsync();
            var dbExists = await conn.QueryFirstOrDefaultAsync<int?>(
                "SELECT 1 FROM sys.databases WHERE name = @Name", new { Name = dbSettings.Database });
            if (dbExists == null)
            {
                logger.LogWarning("Database '{Db}' does not exist. Creating...", dbSettings.Database);
                await conn.ExecuteAsync($"CREATE DATABASE [{dbSettings.Database}]");
                logger.LogInformation("Database '{Db}' created.", dbSettings.Database);
            }
        }
        catch (Exception ex)
        {
            logger.LogError(ex, "Failed to ensure database exists.");
            throw;
        }
    }

    private static async Task RunSqlFile(string connectionString, string relativePath, ILogger logger)
    {
        // Try multiple paths: relative to exe, relative to cwd, up one level
        var basePaths = new[]
        {
            AppContext.BaseDirectory,
            Directory.GetCurrentDirectory(),
            Path.Combine(AppContext.BaseDirectory, ".."),
        };

        string? fullPath = null;
        foreach (var basePath in basePaths)
        {
            var candidate = Path.Combine(basePath, relativePath);
            if (File.Exists(candidate)) { fullPath = candidate; break; }
        }

        if (fullPath == null)
        {
            logger.LogWarning("SQL file not found: {Path}. Skipping auto-setup.", relativePath);
            return;
        }

        logger.LogInformation("Running {File}...", fullPath);
        var sql = await File.ReadAllTextAsync(fullPath);

        // Split by GO batches (SQL Server convention)
        var batches = System.Text.RegularExpressions.Regex.Split(sql,
            @"^\s*GO\s*$",
            System.Text.RegularExpressions.RegexOptions.Multiline | System.Text.RegularExpressions.RegexOptions.IgnoreCase);

        using var conn = new SqlConnection(connectionString);
        await conn.OpenAsync();

        int ok = 0, skipped = 0;
        foreach (var batch in batches)
        {
            var trimmed = batch.Trim();
            if (string.IsNullOrWhiteSpace(trimmed)) continue;
            try
            {
                await conn.ExecuteAsync(trimmed, commandTimeout: 120);
                ok++;
            }
            catch (Exception)
            {
                skipped++;
                // Continue - many SPs may already exist or have legacy cross-DB refs that are non-critical
            }
        }
        logger.LogInformation("{File}: {Ok} batches executed, {Skipped} skipped.", Path.GetFileName(fullPath), ok, skipped);
    }
}
