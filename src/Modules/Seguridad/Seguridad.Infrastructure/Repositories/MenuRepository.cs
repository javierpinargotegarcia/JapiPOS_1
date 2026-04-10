using Microsoft.Data.SqlClient;
using Seguridad.Application.Interfaces;
using Seguridad.Domain.Seguridad;
using Shared.Infrastructure.Common;
using Shared.Infrastructure.Data;

namespace Seguridad.Infrastructure.Repositories;

/// <summary>
/// Repositorio del Menú dinámico.
/// DECISIÓN: El menú vive en la base de datos, no en XAML.
/// Al agregar un nuevo módulo solo se inserta un registro en BD
/// sin necesidad de modificar código de la UI.
/// </summary>
public class MenuRepository : RepositoryBase, IMenuRepository
{
    public MenuRepository(IDbConnectionFactory connectionFactory)
        : base(connectionFactory) { }

    /// <summary>
    /// Obtiene todos los ítems de menú que el rol tiene permitido ver.
    /// El SP hace el JOIN entre Menu y RolMenu para filtrar por rol.
    /// SP: sp_Menu_GetByRol
    /// </summary>
    public async Task<List<MenuItem>> GetMenuByRolAsync(int rolId)
    {
        var parameters = new[] { new SqlParameter("@RolId", rolId) };

        // Obtenemos la lista plana desde BD
        var itemsPlanos = await ExecuteReaderAsync(
            "Seguridad.sp_Menu_GetByRol",
            MapToMenuItem,
            parameters);

        // Construimos el árbol jerárquico en memoria
        return ConstruirArbolMenu(itemsPlanos);
    }

    /// <summary>
    /// Obtiene los permisos del rol sobre una pantalla específica (MenuId).
    /// SP: sp_Permiso_GetByRolYMenu
    /// </summary>
    public async Task<Permiso?> GetPermisoAsync(int rolId, int menuId)
    {
        var parameters = new[]
        {
            new SqlParameter("@RolId",  rolId),
            new SqlParameter("@MenuId", menuId)
        };

        return await ExecuteReaderSingleAsync(
            "Seguridad.sp_Permiso_GetByRolYMenu",
            MapToPermiso,
            parameters);
    }

    // =========================================================
    // ÁRBOL DE MENÚ: lista plana → estructura jerárquica
    // =========================================================

    /// <summary>
    /// Convierte la lista plana (con ParentId) en un árbol de menú.
    /// ALGORITMO: Dos pasadas — primero un diccionario, luego linkeo padre-hijo.
    /// O(n) — eficiente incluso para menús grandes.
    /// </summary>
    private static List<MenuItem> ConstruirArbolMenu(List<MenuItem> itemsPlanos)
    {
        var dict = itemsPlanos.ToDictionary(m => m.Id);
        var raices = new List<MenuItem>();

        foreach (var item in itemsPlanos)
        {
            if (item.ParentId.HasValue && dict.TryGetValue(item.ParentId.Value, out var padre))
                padre.Hijos.Add(item);
            else
                raices.Add(item);
        }

        // Ordenar por campo Orden en cada nivel
        raices = raices.OrderBy(m => m.Orden).ToList();
        foreach (var item in itemsPlanos)
            item.Hijos = item.Hijos.OrderBy(h => h.Orden).ToList();

        return raices;
    }

    // =========================================================
    // MAPEOS
    // =========================================================

    private static MenuItem MapToMenuItem(SqlDataReader r) => new()
    {
        Id              = GetInt(r, "Id"),
        ParentId        = r["ParentId"] == DBNull.Value ? null : GetInt(r, "ParentId"),
        Titulo          = GetString(r, "Titulo"),
        Icono           = GetString(r, "Icono"),
        ViewModelTarget = GetString(r, "ViewModelTarget"),
        ModuloCodigo    = GetString(r, "ModuloCodigo"),
        Orden           = GetInt(r, "Orden")
    };

    private static Permiso MapToPermiso(SqlDataReader r) => new()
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
        PuedeExportar  = GetBool(r, "PuedeExportar")
    };
}
