using Microsoft.Data.SqlClient;
using Seguridad.Application.Interfaces;
using Seguridad.Domain.Seguridad;
using Shared.Infrastructure.Common;
using Shared.Infrastructure.Data;

namespace Seguridad.Infrastructure.Repositories;

public class RolRepository : RepositoryBase, IRolRepository
{
    public RolRepository(IDbConnectionFactory connectionFactory) : base(connectionFactory) { }

    public async Task<List<Rol>> GetAllAsync()
        => await ExecuteReaderAsync("Seguridad.sp_Rol_GetAll", MapRol);

    public async Task<int> InsertAsync(Rol rol)
    {
        var p = new[]
        {
            new SqlParameter("@Nombre",      rol.Nombre),
            new SqlParameter("@Descripcion", (object?)rol.Descripcion ?? DBNull.Value)
        };
        return await ExecuteScalarAsync<int?>("Seguridad.sp_Rol_Insert", p) ?? 0;
    }

    public async Task UpdateAsync(Rol rol)
    {
        var p = new[]
        {
            new SqlParameter("@Id",          rol.Id),
            new SqlParameter("@Nombre",      rol.Nombre),
            new SqlParameter("@Descripcion", (object?)rol.Descripcion ?? DBNull.Value),
            new SqlParameter("@Activo",      rol.Activo)
        };
        await ExecuteNonQueryAsync("Seguridad.sp_Rol_Update", p);
    }

    public async Task DeleteAsync(int id)
    {
        var p = new[] { new SqlParameter("@Id", id) };
        await ExecuteNonQueryAsync("Seguridad.sp_Rol_Delete", p);
    }

    private static Rol MapRol(SqlDataReader r) => new()
    {
        Id            = GetInt(r, "Id"),
        Nombre        = GetString(r, "Nombre"),
        Descripcion   = GetStringNullable(r, "Descripcion") ?? string.Empty,
        EsRolSistema  = GetBool(r, "EsRolSistema"),
        Activo        = GetBool(r, "Activo"),
        FechaCreacion = GetDateTime(r, "FechaCreacion"),
        TotalUsuarios = GetInt(r, "TotalUsuarios")
    };
}
