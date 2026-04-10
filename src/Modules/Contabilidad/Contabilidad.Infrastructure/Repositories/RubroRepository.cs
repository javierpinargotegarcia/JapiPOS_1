using Microsoft.Data.SqlClient;
using Contabilidad.Application.Interfaces;
using Contabilidad.Domain.Contabilidad;
using Shared.Infrastructure.Common;
using Shared.Infrastructure.Data;

namespace Contabilidad.Infrastructure.Repositories;

public class RubroRepository : RepositoryBase, IRubroRepository
{
    public RubroRepository(IDbConnectionFactory connectionFactory) : base(connectionFactory) { }

    public async Task<List<Rubro>> GetAllAsync(bool? activo = null)
    {
        var p = new[]
        {
            new SqlParameter("@Activo", activo.HasValue ? (object)activo.Value : DBNull.Value),
        };
        return await ExecuteReaderAsync("Contabilidad.sp_Rubro_GetAll", MapRubro, p);
    }

    public async Task<Rubro?> GetByIdAsync(int id)
    {
        var p = new[] { new SqlParameter("@Id", id) };
        return await ExecuteReaderSingleAsync("Contabilidad.sp_Rubro_GetById", MapRubro, p);
    }

    public async Task<int> InsertAsync(Rubro r)
    {
        var p = new[]
        {
            new SqlParameter("@Codigo", r.Codigo),
            new SqlParameter("@Nombre", r.Nombre),
        };
        return await ExecuteScalarAsync<int>("Contabilidad.sp_Rubro_Insert", p);
    }

    public async Task UpdateAsync(Rubro r)
    {
        var p = new[]
        {
            new SqlParameter("@Id",     r.Id),
            new SqlParameter("@Codigo", r.Codigo),
            new SqlParameter("@Nombre", r.Nombre),
            new SqlParameter("@Activo", r.Activo),
        };
        await ExecuteNonQueryAsync("Contabilidad.sp_Rubro_Update", p);
    }

    public async Task DeleteAsync(int id)
    {
        var p = new[] { new SqlParameter("@Id", id) };
        await ExecuteNonQueryAsync("Contabilidad.sp_Rubro_Delete", p);
    }

    public async Task<List<RubroDetalle>> GetDetalleAsync(int rubroId)
    {
        var p = new[] { new SqlParameter("@RubroId", rubroId) };
        return await ExecuteReaderAsync("Contabilidad.sp_RubroDetalle_GetByRubro", MapDetalle, p);
    }

    public async Task DeleteDetalleByRubroAsync(int rubroId)
    {
        var p = new[] { new SqlParameter("@RubroId", rubroId) };
        await ExecuteNonQueryAsync("Contabilidad.sp_RubroDetalle_DeleteByRubro", p);
    }

    public async Task<int> InsertDetalleAsync(RubroDetalle d)
    {
        var p = new[]
        {
            new SqlParameter("@RubroId",     d.RubroId),
            new SqlParameter("@CuentaId",    d.CuentaId),
            new SqlParameter("@Lado",        d.Lado),
            new SqlParameter("@OrigenValor", d.OrigenValor),
            new SqlParameter("@Orden",       d.Orden),
        };
        return await ExecuteScalarAsync<int>("Contabilidad.sp_RubroDetalle_Insert", p);
    }

    private static Rubro MapRubro(SqlDataReader r) => new()
    {
        Id            = GetInt(r, "Id"),
        Codigo        = GetString(r, "Codigo"),
        Nombre        = GetString(r, "Nombre"),
        Activo        = GetBool(r, "Activo"),
        FechaCreacion = GetDateTime(r, "FechaCreacion"),
    };

    private static RubroDetalle MapDetalle(SqlDataReader r) => new()
    {
        Id           = GetInt(r, "Id"),
        RubroId      = GetInt(r, "RubroId"),
        CuentaId     = GetInt(r, "CuentaId"),
        CuentaCodigo = GetString(r, "CuentaCodigo"),
        CuentaNombre = GetString(r, "CuentaNombre"),
        Lado         = GetString(r, "Lado"),
        OrigenValor  = GetString(r, "OrigenValor"),
        Orden        = GetInt(r, "Orden"),
    };
}
