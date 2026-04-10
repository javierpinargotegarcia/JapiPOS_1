using Microsoft.Data.SqlClient;
using Inventario.Application.Interfaces;
using Inventario.Domain.Inventario;
using Shared.Infrastructure.Common;
using Shared.Infrastructure.Data;

namespace Inventario.Infrastructure.Repositories;

public class BodegaRepository : RepositoryBase, IBodegaRepository
{
    public BodegaRepository(IDbConnectionFactory connectionFactory) : base(connectionFactory) { }

    public async Task<List<Bodega>> GetAllAsync()
        => await ExecuteReaderAsync("Inventario.sp_Bodega_GetAll", Map);

    public async Task<List<Bodega>> GetBySucursalAsync(int sucursalId)
    {
        var p = new[] { new SqlParameter("@SucursalId", sucursalId) };
        return await ExecuteReaderAsync("Inventario.sp_Bodega_GetBySucursal", Map, p);
    }

    public async Task<Bodega?> GetByIdAsync(int id)
    {
        var p = new[] { new SqlParameter("@Id", id) };
        return await ExecuteReaderSingleAsync("Inventario.sp_Bodega_GetById", Map, p);
    }

    public async Task<int> InsertAsync(Bodega bodega)
    {
        var p = new[]
        {
            new SqlParameter("@Nombre",            bodega.Nombre),
            new SqlParameter("@Ubicacion",         bodega.Ubicacion),
            new SqlParameter("@EsBodegaPrincipal", bodega.EsBodegaPrincipal),
            new SqlParameter("@SucursalId",        (object?)bodega.SucursalId ?? DBNull.Value)
        };
        return await ExecuteScalarAsync<int?>("Inventario.sp_Bodega_Insert", p) ?? 0;
    }

    public async Task UpdateAsync(Bodega bodega)
    {
        var p = new[]
        {
            new SqlParameter("@Id",                bodega.Id),
            new SqlParameter("@Nombre",            bodega.Nombre),
            new SqlParameter("@Ubicacion",         bodega.Ubicacion),
            new SqlParameter("@EsBodegaPrincipal", bodega.EsBodegaPrincipal),
            new SqlParameter("@SucursalId",        (object?)bodega.SucursalId ?? DBNull.Value),
            new SqlParameter("@Activo",            bodega.Activo)
        };
        await ExecuteNonQueryAsync("Inventario.sp_Bodega_Update", p);
    }

    public async Task DeleteAsync(int id)
    {
        var p = new[] { new SqlParameter("@Id", id) };
        await ExecuteNonQueryAsync("Inventario.sp_Bodega_Delete", p);
    }

    private static Bodega Map(SqlDataReader r) => new()
    {
        Id                = GetInt(r, "Id"),
        Nombre            = GetString(r, "Nombre"),
        Ubicacion         = GetString(r, "Ubicacion"),
        EsBodegaPrincipal = GetBool(r, "EsBodegaPrincipal"),
        SucursalId        = r["SucursalId"] == DBNull.Value ? null : GetInt(r, "SucursalId"),
        SucursalNombre    = GetString(r, "SucursalNombre"),
        Activo            = GetBool(r, "Activo"),
        FechaCreacion     = GetDateTime(r, "FechaCreacion"),
        FechaModificacion = GetDateTimeNullable(r, "FechaModificacion")
    };
}
