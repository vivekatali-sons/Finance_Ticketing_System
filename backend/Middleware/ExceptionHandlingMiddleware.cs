using System.Net;
using System.Text.Json;
using Microsoft.Data.SqlClient;

namespace TicketingSystem.API.Middleware;

public class ExceptionHandlingMiddleware
{
    private readonly RequestDelegate _next;
    private readonly ILogger<ExceptionHandlingMiddleware> _logger;

    public ExceptionHandlingMiddleware(RequestDelegate next, ILogger<ExceptionHandlingMiddleware> logger)
    {
        _next = next;
        _logger = logger;
    }

    public async Task InvokeAsync(HttpContext context)
    {
        try
        {
            await _next(context);
        }
        catch (ValidationException ex)
        {
            _logger.LogWarning(ex, "Validation error occurred");
            await HandleExceptionAsync(context, ex.Message, HttpStatusCode.BadRequest);
        }
        catch (NotFoundException ex)
        {
            _logger.LogWarning(ex, "Resource not found");
            await HandleExceptionAsync(context, ex.Message, HttpStatusCode.NotFound);
        }
        catch (UnauthorizedAccessException ex)
        {
            _logger.LogWarning(ex, "Unauthorized access attempt");
            await HandleExceptionAsync(context, ex.Message, HttpStatusCode.Unauthorized);
        }
        // App-defined T-SQL THROW codes (50000–50099) carry a human-readable
        // message we want surfaced to the API client. Map *_not-found codes
        // to 404, *_duplicate/conflict codes to 409, everything else to 400.
        // Controllers can still pre-catch for finer status mapping.
        catch (SqlException ex) when (ex.Number >= 50000 && ex.Number < 50100)
        {
            _logger.LogWarning(ex, "SQL business rule violation: {Number}", ex.Number);
            var status = ex.Number switch
            {
                50002 or 50010 or 50012 or 50013
                    or 50020 or 50021 or 50022
                    or 50030 or 50031 or 50033        => HttpStatusCode.NotFound,
                50001 or 50003 or 50011               => HttpStatusCode.Conflict,
                _                                      => HttpStatusCode.BadRequest,
            };
            await HandleExceptionAsync(context, ex.Message, status);
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "An unhandled exception occurred");
            await HandleExceptionAsync(context, "An internal server error occurred", HttpStatusCode.InternalServerError);
        }
    }

    private static async Task HandleExceptionAsync(HttpContext context, string message, HttpStatusCode statusCode)
    {
        context.Response.ContentType = "application/json";
        context.Response.StatusCode = (int)statusCode;

        var response = new
        {
            error = message,
            statusCode = (int)statusCode
        };

        await context.Response.WriteAsync(JsonSerializer.Serialize(response));
    }
}

public class ValidationException : Exception
{
    public ValidationException(string message) : base(message) { }
}

public class NotFoundException : Exception
{
    public NotFoundException(string message) : base(message) { }
}
