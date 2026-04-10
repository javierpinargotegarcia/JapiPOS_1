using Microsoft.Data.SqlClient;
using Inventario.Application.Interfaces;
using Inventario.Domain.Inventario;
using Shared.Infrastructure.Common;
using Shared.Infrastructure.Data;

namespace Inventario.Infrastructure.Repositories;

public class CategoriaRepository : RepositoryBase, ICategoriaRepository
{
    public CategoriaRepository(IDbConnectionFactory connectionFactory) : base(connectionFactory) { }

    public async Task<List<Categoria>> GetAllAsync()
        => await ExecuteReaderAsync("Inventario.sp_Categoria_GetAll", Map);

    public async Task<Categoria?> GetByIdAsync(int id)
    {
        var p = new[] { new SqlParameter("@Id", id) };
        return await ExecuteReaderSingleAsync("Inventario.sp_Categoria_GetById", Map, p);
    }

    public async Task<int> InsertAsync(Categoria categoria)
    {
        var p = new[]
        {
            new SqlParameter("@Nombre",      categoria.Nombre),
            new SqlParameter("@Descripcion", categoria.Descripcion)
        };
        return await ExecuteScalarAsync<int?>("Inventario.sp_Categoria_Insert", p) ?? 0;
    }

    public async Task UpdateAsync(Categoria categoria)
    {
        var p = new[]
        {
            new SqlParameter("@Id",          categoria.Id),
            new SqlParameter("@Nombre",      categoria.Nombre),
            new SqlParameter("@Descripcion", categoria.Descripcion),
            new SqlParameter("@Activo",      categoria.Activo)
        };
        await ExecuteNonQueryAsync("Inventario.sp_Categoria_Update", p);
    }

    public async Task DeleteAsync(int id)
    {
        var p = new[] { new SqlParameter("@Id", id) };
        await ExecuteNonQueryAsync("Inventario.sp_Categoria_Delete", p);
    }

    private static Categoria Map(SqlDataReader r) => new()
    {
        Id            = GetInt(r, "Id"),
        Nombre        = GetString(r, "Nombre"),
        Descripcion   = GetString(r, "Descripcion"),
        Activo        = GetBool(r, "Activo"),
        FechaCreacion = GetDateTime(r, "FechaCreacion")
    };
}
