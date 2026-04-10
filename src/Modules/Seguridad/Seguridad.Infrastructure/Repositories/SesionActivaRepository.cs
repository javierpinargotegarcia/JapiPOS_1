using Microsoft.Data.SqlClient;
using Seguridad.Application.Interfaces;
using Seguridad.Domain.Seguridad;
using Shared.Infrastructure.Common;
using Shared.Infrastructure.Data;
using System.Data;

namespace Seguridad.Infrastructure.Repositories;

public class SesionActivaRepository : RepositoryBase, ISesionActivaRepository
{
    public SesionActivaRepository(IDbConnectionFactory connectionFactory) : base(connectionFactory) { }

    public async Task<ResultadoCrearSesion> CrearAsync(
        Guid sessionId, int usuarioId, string nombreUsuario, int rolId, string? ip, string? userAgent)
    {
        var pPermitido = new SqlParameter("@OutPermitido", SqlDbType.Bit) { Direction = ParameterDirection.Output };
        var pMensaje   = new SqlParameter("@OutMensaje",   SqlDbType.NVarChar, 200) { Direction = ParameterDirection.Output };

        var p = new[]
        {
            new SqlParameter("@SessionId",     sessionId),
            new SqlParameter("@UsuarioId",     usuarioId),
            new SqlParameter("@NombreUsuario", nombreUsuario),
            new SqlParameter("@RolId",         rolId),
            new SqlParameter("@IP",            (object?)ip        ?? DBNull.Value),
            new SqlParameter("@UserAgent",     (object?)userAgent ?? DBNull.Value),
            pPermitido,
            pMensaje,
        };

        await ExecuteNonQueryAsync("Seguridad.sp_Sesion_Crear", p);

        return new ResultadoCrearSesion
        {
            Permitido = pPermitido.Value != DBNull.Value && (bool)pPermitido.Value,
            Mensaje   = pMensaje.Value?.ToString() ?? string.Empty,
        };
    }

    public async Task ActualizarActividad(Guid sessionId)
    {
        var p = new[] { new SqlParameter("@SessionId", sessionId) };
        await ExecuteNonQueryAsync("Seguridad.sp_Sesion_Actualizar", p);
    }

    public async Task CerrarAsync(Guid sessionId, string motivoFin = "LOGOUT")
    {
        var p = new[]
        {
            new SqlParameter("@SessionId", sessionId),
            new SqlParameter("@MotivoFin", motivoFin),
        };
        await ExecuteNonQueryAsync("Seguridad.sp_Sesion_Cerrar", p);
    }

    public async Task<List<SesionActiva>> GetActivasAsync()
        => await ExecuteReaderAsync("Seguridad.sp_Sesion_GetActivas", MapSesion);

    public async Task InvalidarAsync(Guid sessionId)
    {
        var p = new[] { new SqlParameter("@SessionId", sessionId) };
        await ExecuteNonQueryAsync("Seguridad.sp_Sesion_Invalidar", p);
    }

    private static SesionActiva MapSesion(SqlDataReader r) => new()
    {
        Id              = r.GetGuid(r.GetOrdinal("Id")),
        UsuarioId       = GetInt(r, "UsuarioId"),
        NombreUsuario   = GetString(r, "NombreUsuario"),
        RolNombre       = GetString(r, "RolNombre"),
        FechaInicio     = GetDateTime(r, "FechaInicio"),
        UltimaActividad = GetDateTime(r, "UltimaActividad"),
        FechaExpira     = GetDateTime(r, "FechaExpira"),
        IP              = r.IsDBNull(r.GetOrdinal("IP")) ? null : r.GetString(r.GetOrdinal("IP")),
        MinutosInactivo = GetInt(r, "MinutosInactivo"),
    };
}
