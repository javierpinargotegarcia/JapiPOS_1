using System.Data;
using Microsoft.Data.SqlClient;
using Shared.Infrastructure.Data;

namespace Shared.Infrastructure.Common;

/// <summary>
/// Repositorio base: clase abstracta que encapsula toda la lógica de
/// ejecución de Stored Procedures contra SQL Server.
///
/// DECISIÓN ARQUITECTÓNICA:
/// Al centralizar aquí la ejecución de SP, los repositorios concretos
/// solo se encargan del mapeo (DataReader → entidad), no de la fontanería
/// ADO.NET. Esto cumple SRP (Single Responsibility Principle).
///
/// PATRÓN: Template Method — los repositorios hijos llaman a los métodos
/// protegidos de esta clase y solo implementan el mapeo.
/// </summary>
public abstract class RepositoryBase
{
    protected readonly IDbConnectionFactory _connectionFactory;

    protected RepositoryBase(IDbConnectionFactory connectionFactory)
    {
        _connectionFactory = connectionFactory;
    }

    // =========================================================
    // MÉTODOS PROTEGIDOS PARA EJECUTAR STORED PROCEDURES
    // =========================================================

    /// <summary>
    /// Ejecuta un SP que retorna múltiples filas y las mapea a entidades.
    /// Uso típico: listados, búsquedas.
    /// </summary>
    protected async Task<List<T>> ExecuteReaderAsync<T>(
        string storedProcedure,
        Func<SqlDataReader, T> mapFunction,
        SqlParameter[]? parameters = null)
    {
        var results = new List<T>();

        await using var connection = _connectionFactory.CreateConnection();
        await connection.OpenAsync();

        await using var command = BuildCommand(connection, storedProcedure, parameters);
        await using var reader = await command.ExecuteReaderAsync();

        while (await reader.ReadAsync())
        {
            results.Add(mapFunction(reader));
        }

        return results;
    }

    /// <summary>
    /// Ejecuta un SP que retorna una sola fila (o null si no existe).
    /// Uso típico: GetById, Login.
    /// </summary>
    protected async Task<T?> ExecuteReaderSingleAsync<T>(
        string storedProcedure,
        Func<SqlDataReader, T> mapFunction,
        SqlParameter[]? parameters = null)
    {
        await using var connection = _connectionFactory.CreateConnection();
        await connection.OpenAsync();

        await using var command = BuildCommand(connection, storedProcedure, parameters);
        await using var reader = await command.ExecuteReaderAsync();

        if (await reader.ReadAsync())
            return mapFunction(reader);

        return default;
    }

    /// <summary>
    /// Ejecuta un SP que no retorna datos (INSERT, UPDATE, DELETE).
    /// Retorna el número de filas afectadas.
    /// </summary>
    protected async Task<int> ExecuteNonQueryAsync(
        string storedProcedure,
        SqlParameter[]? parameters = null)
    {
        await using var connection = _connectionFactory.CreateConnection();
        await connection.OpenAsync();

        await using var command = BuildCommand(connection, storedProcedure, parameters);
        return await command.ExecuteNonQueryAsync();
    }

    /// <summary>
    /// Ejecuta un SP que retorna un solo valor escalar (ej: nuevo ID, COUNT).
    /// </summary>
    protected async Task<T?> ExecuteScalarAsync<T>(
        string storedProcedure,
        SqlParameter[]? parameters = null)
    {
        await using var connection = _connectionFactory.CreateConnection();
        await connection.OpenAsync();

        await using var command = BuildCommand(connection, storedProcedure, parameters);
        var result = await command.ExecuteScalarAsync();

        if (result == null || result == DBNull.Value)
            return default;

        return (T)Convert.ChangeType(result, Nullable.GetUnderlyingType(typeof(T)) ?? typeof(T));
    }

    /// <summary>
    /// Ejecuta múltiples SPs dentro de una transacción.
    /// DECISIÓN: Las transacciones se manejan a nivel de repositorio
    /// para mantener consistencia cuando una operación requiere
    /// múltiples escrituras (ej: factura + kardex + caja).
    /// </summary>
    protected async Task ExecuteInTransactionAsync(
        Func<SqlConnection, SqlTransaction, Task> work)
    {
        await using var connection = _connectionFactory.CreateConnection();
        await connection.OpenAsync();

        await using var transaction = connection.BeginTransaction();

        try
        {
            await work(connection, transaction);
            await transaction.CommitAsync();
        }
        catch
        {
            await transaction.RollbackAsync();
            throw;
        }
    }

    // =========================================================
    // HELPERS INTERNOS
    // =========================================================

    private static SqlCommand BuildCommand(
        SqlConnection connection,
        string storedProcedure,
        SqlParameter[]? parameters)
    {
        var command = new SqlCommand(storedProcedure, connection)
        {
            CommandType = CommandType.StoredProcedure,
            // Timeout de 30 segundos por defecto para consultas largas
            CommandTimeout = 30
        };

        if (parameters?.Length > 0)
            command.Parameters.AddRange(parameters);

        return command;
    }

    // =========================================================
    // HELPERS DE LECTURA SEGURA DESDE SqlDataReader
    // =========================================================

    /// <summary>Lee string con protección contra DBNull.</summary>
    protected static string GetString(SqlDataReader r, string column)
        => r[column] == DBNull.Value ? string.Empty : r[column].ToString()!;

    /// <summary>Lee int con protección contra DBNull.</summary>
    protected static int GetInt(SqlDataReader r, string column)
        => r[column] == DBNull.Value ? 0 : Convert.ToInt32(r[column]);

    /// <summary>Lee int nullable con protección contra DBNull.</summary>
    protected static int? GetIntNullable(SqlDataReader r, string column)
        => r[column] == DBNull.Value ? null : Convert.ToInt32(r[column]);

    /// <summary>Lee decimal con protección contra DBNull.</summary>
    protected static decimal GetDecimal(SqlDataReader r, string column)
        => r[column] == DBNull.Value ? 0m : Convert.ToDecimal(r[column]);

    /// <summary>Lee bool con protección contra DBNull.</summary>
    protected static bool GetBool(SqlDataReader r, string column)
        => r[column] != DBNull.Value && Convert.ToBoolean(r[column]);

    /// <summary>Lee DateTime con protección contra DBNull.</summary>
    protected static DateTime GetDateTime(SqlDataReader r, string column)
        => r[column] == DBNull.Value ? DateTime.MinValue : Convert.ToDateTime(r[column]);

    /// <summary>Lee DateTime nullable con protección contra DBNull.</summary>
    protected static DateTime? GetDateTimeNullable(SqlDataReader r, string column)
        => r[column] == DBNull.Value ? null : Convert.ToDateTime(r[column]);

    /// <summary>Lee string nullable con protección contra DBNull.</summary>
    protected static string? GetStringNullable(SqlDataReader r, string column)
        => r[column] == DBNull.Value ? null : r[column].ToString();
}
