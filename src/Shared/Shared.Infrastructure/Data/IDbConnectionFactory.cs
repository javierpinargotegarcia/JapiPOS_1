using Microsoft.Data.SqlClient;

namespace Shared.Infrastructure.Data;

/// <summary>
/// Contrato de la fábrica de conexiones.
/// DECISIÓN: Programamos contra la interfaz, no contra la implementación (DIP - SOLID).
/// Esto permite sustituir la implementación en tests sin modificar los repositorios.
/// </summary>
public interface IDbConnectionFactory
{
    SqlConnection CreateConnection();
}
