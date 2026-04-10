using Microsoft.Data.SqlClient;
using Seguridad.Application.Interfaces;
using Seguridad.Domain.Seguridad;
using Shared.Infrastructure.Common;
using Shared.Infrastructure.Data;

namespace Seguridad.Infrastructure.Repositories;

/// <summary>
/// Repositorio de auditoría: persiste y consulta Sistema.AuditoriaAccion.
/// </summary>
public class AuditoriaRepository : RepositoryBase, IAuditoriaRepository
{
    public AuditoriaRepository(IDbConnectionFactory connectionFactory)
        : base(connectionFactory) { }

    // ─────────────────────────────────────────────────────────────────────────
    // Registrar acción
    // ─────────────────────────────────────────────────────────────────────────
    public async Task RegistrarAsync(
        int     usuarioId,
        string  nombreUsuario,
        string  modulo,
        string  tipoAccion,
        string  descripcion,
        int?    documentoId      = null,
        string? entidadNombre    = null,
        string? datosAdicionales = null,
        string? ip               = null)
    {
        var parameters = new[]
        {
            new SqlParameter("@UsuarioId",         usuarioId),
            new SqlParameter("@NombreUsuario",      nombreUsuario),
            new SqlParameter("@Modulo",             modulo),
            new SqlParameter("@TipoAccion",         tipoAccion),
            new SqlParameter("@Descripcion",        descripcion),
            new SqlParameter("@DocumentoId",        (object?)documentoId      ?? DBNull.Value),
            new SqlParameter("@EntidadNombre",      (object?)entidadNombre    ?? DBNull.Value),
            new SqlParameter("@DatosAdicionales",   (object?)datosAdicionales ?? DBNull.Value),
            new SqlParameter("@IP",                 (object?)ip               ?? DBNull.Value),
        };

        await ExecuteNonQueryAsync("Sistema.sp_Auditoria_Registrar", parameters);
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Consulta informe  (2 result sets: 1→total, 2→página)
    // ─────────────────────────────────────────────────────────────────────────
    public async Task<(int Total, List<AuditoriaAccion> Items)> GetInformeAsync(
        DateTime desde,
        DateTime hasta,
        int?    usuarioId  = null,
        string? modulo     = null,
        string? tipoAccion = null,
        int     pageSize   = 200,
        int     pageNumber = 1)
    {
        var parameters = new[]
        {
            new SqlParameter("@Desde",       desde.Date),
            new SqlParameter("@Hasta",       hasta.Date),
            new SqlParameter("@UsuarioId",   (object?)usuarioId  ?? DBNull.Value),
            new SqlParameter("@Modulo",      (object?)modulo     ?? DBNull.Value),
            new SqlParameter("@TipoAccion",  (object?)tipoAccion ?? DBNull.Value),
            new SqlParameter("@PageSize",    pageSize),
            new SqlParameter("@PageNumber",  pageNumber),
        };

        int                   total = 0;
        List<AuditoriaAccion> items = new();

        await using var conn = _connectionFactory.CreateConnection();
        await conn.OpenAsync();

        await using var cmd = new SqlCommand("Sistema.sp_Auditoria_GetInforme", conn)
        {
            CommandType = System.Data.CommandType.StoredProcedure
        };
        foreach (var p in parameters) cmd.Parameters.Add(p);

        await using var reader = await cmd.ExecuteReaderAsync();

        // Result set 1: COUNT(*)
        if (await reader.ReadAsync())
            total = reader.GetInt32(0);

        // Result set 2: filas
        if (await reader.NextResultAsync())
        {
            while (await reader.ReadAsync())
                items.Add(MapToAuditoria(reader));
        }

        return (total, items);
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Resumen por usuario
    // ─────────────────────────────────────────────────────────────────────────
    public async Task<List<ResumenActividadUsuario>> GetResumenUsuarioAsync(
        DateTime desde, DateTime hasta)
    {
        var parameters = new[]
        {
            new SqlParameter("@Desde", desde.Date),
            new SqlParameter("@Hasta", hasta.Date),
        };

        return await ExecuteReaderAsync(
            "Sistema.sp_Auditoria_GetResumenUsuario",
            MapToResumen,
            parameters);
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Mappers
    // ─────────────────────────────────────────────────────────────────────────
    private static AuditoriaAccion MapToAuditoria(SqlDataReader r) => new()
    {
        Id               = r.GetInt64(r.GetOrdinal("Id")),
        UsuarioId        = r.GetInt32(r.GetOrdinal("UsuarioId")),
        NombreUsuario    = r.GetString(r.GetOrdinal("NombreUsuario")),
        Modulo           = r.GetString(r.GetOrdinal("Modulo")),
        TipoAccion       = r.GetString(r.GetOrdinal("TipoAccion")),
        Descripcion      = r.GetString(r.GetOrdinal("Descripcion")),
        DocumentoId      = r.IsDBNull(r.GetOrdinal("DocumentoId"))   ? null : r.GetInt32(r.GetOrdinal("DocumentoId")),
        EntidadNombre    = r.IsDBNull(r.GetOrdinal("EntidadNombre")) ? null : r.GetString(r.GetOrdinal("EntidadNombre")),
        DatosAdicionales = r.IsDBNull(r.GetOrdinal("DatosAdicionales")) ? null : r.GetString(r.GetOrdinal("DatosAdicionales")),
        IP               = r.IsDBNull(r.GetOrdinal("IP"))            ? null : r.GetString(r.GetOrdinal("IP")),
        FechaHora        = r.GetDateTime(r.GetOrdinal("FechaHora")),
    };

    private static ResumenActividadUsuario MapToResumen(SqlDataReader r) => new()
    {
        UsuarioId          = r.GetInt32(r.GetOrdinal("UsuarioId")),
        NombreUsuario      = r.GetString(r.GetOrdinal("NombreUsuario")),
        TotalAcciones      = r.GetInt32(r.GetOrdinal("TotalAcciones")),
        Logins             = r.GetInt32(r.GetOrdinal("Logins")),
        AccionesVentas     = r.GetInt32(r.GetOrdinal("AccionesVentas")),
        AccionesCompras    = r.GetInt32(r.GetOrdinal("AccionesCompras")),
        AccionesInventario = r.GetInt32(r.GetOrdinal("AccionesInventario")),
        Anulaciones        = r.GetInt32(r.GetOrdinal("Anulaciones")),
        UltimaActividad    = r.GetDateTime(r.GetOrdinal("UltimaActividad")),
    };
}
