using Microsoft.Data.SqlClient;

namespace Shared.Infrastructure.Data;

/// <summary>
/// Fábrica de conexiones a SQL Server.
///
/// DECISIÓN ARQUITECTÓNICA:
/// Usamos el patrón Factory para centralizar la creación de conexiones.
/// Beneficios:
///   1. Un solo lugar para cambiar el connection string.
///   2. Podemos inyectar mocks en pruebas unitarias.
///   3. Permite cambiar el motor de BD (PostgreSQL, MySQL) cambiando solo esta clase.
///
/// IMPORTANTE: No usamos Entity Framework por decisión explícita del sistema.
/// Todo acceso a datos se hace mediante Stored Procedures.
/// </summary>
public class DbConnectionFactory : IDbConnectionFactory
{
    private readonly string _connectionString;

    public DbConnectionFactory(string connectionString)
    {
        if (string.IsNullOrWhiteSpace(connectionString))
            throw new ArgumentNullException(nameof(connectionString),
                "El connection string no puede estar vacío.");

        _connectionString = connectionString;
    }

    /// <summary>
    /// Crea y retorna una nueva conexión a SQL Server.
    /// NOTA: El caller es responsable de abrir y cerrar (o usar using).
    /// </summary>
    public SqlConnection CreateConnection()
    {
        return new SqlConnection(_connectionString);
    }
}
