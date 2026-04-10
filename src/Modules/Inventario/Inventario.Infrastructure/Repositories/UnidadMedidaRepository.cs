using Microsoft.Data.SqlClient;
using Inventario.Application.Interfaces;
using Inventario.Domain.Inventario;
using Shared.Infrastructure.Common;
using Shared.Infrastructure.Data;

namespace Inventario.Infrastructure.Repositories;

public class UnidadMedidaRepository : RepositoryBase, IUnidadMedidaRepository
{
    public UnidadMedidaRepository(IDbConnectionFactory connectionFactory) : base(connectionFactory) { }

    public async Task<List<UnidadMedida>> GetAllAsync()
        => await ExecuteReaderAsync("Inventario.sp_UnidadMedida_GetAll", Map);

    public async Task<UnidadMedida?> GetByIdAsync(int id)
    {
        var p = new[] { new SqlParameter("@Id", id) };
        return await ExecuteReaderSingleAsync("Inventario.sp_UnidadMedida_GetById", Map, p);
    }

    public async Task<int> InsertAsync(UnidadMedida unidad)
    {
        var p = new[]
        {
            new SqlParameter("@Nombre",       unidad.Nombre),
            new SqlParameter("@Abreviatura",  unidad.Abreviatura),
            new SqlParameter("@Equivalencia", unidad.Equivalencia)
        };
        return await ExecuteScalarAsync<int?>("Inventario.sp_UnidadMedida_Insert", p) ?? 0;
    }

    public async Task UpdateAsync(UnidadMedida unidad)
    {
        var p = new[]
        {
            new SqlParameter("@Id",           unidad.Id),
            new SqlParameter("@Nombre",       unidad.Nombre),
            new SqlParameter("@Abreviatura",  unidad.Abreviatura),
            new SqlParameter("@Equivalencia", unidad.Equivalencia),
            new SqlParameter("@Activo",       unidad.Activo)
        };
        await ExecuteNonQueryAsync("Inventario.sp_UnidadMedida_Update", p);
    }

    public async Task DeleteAsync(int id)
    {
        var p = new[] { new SqlParameter("@Id", id) };
        await ExecuteNonQueryAsync("Inventario.sp_UnidadMedida_Delete", p);
    }

    private static UnidadMedida Map(SqlDataReader r) => new()
    {
        Id           = GetInt(r, "Id"),
        Nombre       = GetString(r, "Nombre"),
        Abreviatura  = GetString(r, "Abreviatura"),
        Equivalencia = GetDecimal(r, "Equivalencia"),
        Activo       = GetBool(r, "Activo")
    };
}
