using Microsoft.Data.SqlClient;
using Ventas.Application.Interfaces;
using Ventas.Domain.Ventas;
using Shared.Infrastructure.Common;
using Shared.Infrastructure.Data;

namespace Ventas.Infrastructure.Repositories;

public class TerminalPOSRepository : RepositoryBase, ITerminalPOSRepository
{
    public TerminalPOSRepository(IDbConnectionFactory connectionFactory) : base(connectionFactory) { }

    public async Task<List<TerminalPOS>> GetAllAsync()
        => await ExecuteReaderAsync("Ventas.sp_TerminalPOS_GetAll", MapTerminal);

    public async Task<TerminalPOS?> GetByIdAsync(int id)
    {
        var p = new[] { new SqlParameter("@Id", id) };
        return await ExecuteReaderSingleAsync("Ventas.sp_TerminalPOS_GetById", MapTerminal, p);
    }

    public async Task<int> InsertAsync(TerminalPOS terminal)
    {
        var p = new[]
        {
            new SqlParameter("@Nombre",      terminal.Nombre),
            new SqlParameter("@SucursalId",  terminal.SucursalId),
            new SqlParameter("@BodegaId",    terminal.BodegaId),
            new SqlParameter("@Descripcion", (object?)terminal.Descripcion ?? DBNull.Value)
        };
        return await ExecuteScalarAsync<int>("Ventas.sp_TerminalPOS_Insert", p);
    }

    public async Task UpdateAsync(TerminalPOS terminal)
    {
        var p = new[]
        {
            new SqlParameter("@Id",          terminal.Id),
            new SqlParameter("@Nombre",      terminal.Nombre),
            new SqlParameter("@SucursalId",  terminal.SucursalId),
            new SqlParameter("@BodegaId",    terminal.BodegaId),
            new SqlParameter("@Descripcion", (object?)terminal.Descripcion ?? DBNull.Value),
            new SqlParameter("@Activa",      terminal.Activa)
        };
        await ExecuteNonQueryAsync("Ventas.sp_TerminalPOS_Update", p);
    }

    public async Task DeleteAsync(int id)
    {
        var p = new[] { new SqlParameter("@Id", id) };
        await ExecuteNonQueryAsync("Ventas.sp_TerminalPOS_Delete", p);
    }

    private static TerminalPOS MapTerminal(SqlDataReader r) => new()
    {
        Id             = GetInt(r, "Id"),
        Nombre         = GetString(r, "Nombre"),
        SucursalId     = GetInt(r, "SucursalId"),
        SucursalNombre = GetStringNullable(r, "SucursalNombre"),
        BodegaId       = GetInt(r, "BodegaId"),
        BodegaNombre   = GetStringNullable(r, "BodegaNombre"),
        Descripcion    = GetStringNullable(r, "Descripcion"),
        Activa         = GetBool(r, "Activa"),
        Activo         = GetBool(r, "Activo"),
        FechaCreacion  = GetDateTime(r, "FechaCreacion")
    };
}
