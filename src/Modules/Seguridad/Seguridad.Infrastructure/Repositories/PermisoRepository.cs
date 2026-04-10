using Microsoft.Data.SqlClient;
using Seguridad.Application.Interfaces;
using Seguridad.Domain.Seguridad;
using Shared.Infrastructure.Common;
using Shared.Infrastructure.Data;

namespace Seguridad.Infrastructure.Repositories;

public class PermisoRepository : RepositoryBase, IPermisoRepository
{
    public PermisoRepository(IDbConnectionFactory connectionFactory) : base(connectionFactory) { }

    public async Task<List<Permiso>> GetByRolAsync(int rolId)
    {
        var p = new[] { new SqlParameter("@RolId", rolId) };
        return await ExecuteReaderAsync("Seguridad.sp_Permiso_GetByRol", MapPermiso, p);
    }

    public async Task SyncRolMenuAsync(int rolId)
    {
        var p = new[] { new SqlParameter("@RolId", rolId) };
        await ExecuteNonQueryAsync("Seguridad.sp_RolMenu_SyncDesdePermisos", p);
    }

    public async Task UpsertAsync(Permiso permiso)
    {
        var p = new[]
        {
            new SqlParameter("@RolId",         permiso.RolId),
            new SqlParameter("@MenuId",        permiso.MenuId),
            new SqlParameter("@PuedeLeer",     permiso.PuedeLeer),
            new SqlParameter("@PuedeCrear",    permiso.PuedeCrear),
            new SqlParameter("@PuedeEditar",   permiso.PuedeEditar),
            new SqlParameter("@PuedeEliminar", permiso.PuedeEliminar),
            new SqlParameter("@PuedeExportar", permiso.PuedeExportar)
        };
        await ExecuteNonQueryAsync("Seguridad.sp_Permiso_Upsert", p);
    }

    private static Permiso MapPermiso(SqlDataReader r) => new()
    {
        Id             = GetInt(r, "Id"),
        RolId          = GetInt(r, "RolId"),
        MenuId         = GetInt(r, "MenuId"),
        PantallaTitulo = GetString(r, "PantallaTitulo"),
        ModuloCodigo   = GetString(r, "ModuloCodigo"),
        PuedeLeer      = GetBool(r, "PuedeLeer"),
        PuedeCrear     = GetBool(r, "PuedeCrear"),
        PuedeEditar    = GetBool(r, "PuedeEditar"),
        PuedeEliminar  = GetBool(r, "PuedeEliminar"),
        PuedeExportar  = GetBool(r, "PuedeExportar"),
        Activo         = true
    };
}
