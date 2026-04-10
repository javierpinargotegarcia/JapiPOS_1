using Microsoft.Data.SqlClient;
using Seguridad.Application.Interfaces;
using Seguridad.Domain.Seguridad;
using Shared.Infrastructure.Common;
using Shared.Infrastructure.Data;

namespace Seguridad.Infrastructure.Repositories;

public class UsuarioLocalRepository : RepositoryBase, IUsuarioLocalRepository
{
    public UsuarioLocalRepository(IDbConnectionFactory connectionFactory) : base(connectionFactory) { }

    public async Task<List<UsuarioLocal>> GetAllAsync()
        => await ExecuteReaderAsync("Seguridad.sp_UsuarioLocal_GetAll", Map);

    public async Task<UsuarioLocal?> GetByUsuarioAsync(int usuarioId)
    {
        var p = new[] { new SqlParameter("@UsuarioId", usuarioId) };
        return await ExecuteReaderSingleAsync("Seguridad.sp_UsuarioLocal_GetByUsuario", Map, p);
    }

    public async Task UpsertAsync(int usuarioId, int? sucursalId, int? bodegaId, int? terminalId)
    {
        var p = new[]
        {
            new SqlParameter("@UsuarioId",  usuarioId),
            new SqlParameter("@SucursalId", (object?)sucursalId ?? DBNull.Value),
            new SqlParameter("@BodegaId",   (object?)bodegaId   ?? DBNull.Value),
            new SqlParameter("@TerminalId", (object?)terminalId ?? DBNull.Value),
        };
        await ExecuteNonQueryAsync("Seguridad.sp_UsuarioLocal_Upsert", p);
    }

    public async Task DeleteAsync(int usuarioId)
    {
        var p = new[] { new SqlParameter("@UsuarioId", usuarioId) };
        await ExecuteNonQueryAsync("Seguridad.sp_UsuarioLocal_Delete", p);
    }

    private static UsuarioLocal Map(SqlDataReader r) => new()
    {
        UsuarioId      = GetInt(r, "UsuarioId"),
        UsuarioNombre  = GetString(r, "NombreUsuario"),
        NombreCompleto = GetString(r, "NombreCompleto"),
        RolNombre      = GetString(r, "RolNombre"),
        SucursalId     = r["SucursalId"] == DBNull.Value ? null : Convert.ToInt32(r["SucursalId"]),
        SucursalNombre = GetString(r, "SucursalNombre"),
        BodegaId       = r["BodegaId"]   == DBNull.Value ? null : Convert.ToInt32(r["BodegaId"]),
        BodegaNombre   = GetString(r, "BodegaNombre"),
        TerminalId     = r["TerminalId"]  == DBNull.Value ? null : Convert.ToInt32(r["TerminalId"]),
        TerminalNombre = GetString(r, "TerminalNombre"),
    };
}
