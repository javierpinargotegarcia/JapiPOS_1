using Shared.Domain.Common;
using Seguridad.Application.Interfaces;
using Seguridad.Domain.Seguridad;

namespace Seguridad.Application.Services;

/// <summary>
/// Servicio del Menú dinámico y gestión de permisos en tiempo de ejecución.
///
/// DECISIÓN: Cacheamos el menú y los permisos en la sesión del usuario.
/// No se vuelve a consultar la BD en cada navegación, solo al iniciar sesión.
/// Si los permisos cambian, el usuario debe re-loguearse.
/// </summary>
public class MenuService : ServiceBase
{
    private readonly IMenuRepository _menuRepository;

    public MenuService(IMenuRepository menuRepository)
    {
        _menuRepository = menuRepository;
    }

    /// <summary>
    /// Carga el menú completo del rol del usuario logueado.
    /// Llamado UNA SOLA VEZ al iniciar sesión.
    /// </summary>
    public async Task<ServiceResult<List<MenuItem>>> GetMenuPorRolAsync(int rolId)
        => await ExecuteAsync(() => _menuRepository.GetMenuByRolAsync(rolId));

    /// <summary>
    /// Verifica si el rol tiene un permiso específico sobre una pantalla (menuId).
    /// Uso: if (!await _menuService.TienePermisoAsync(rolId, menuId, p => p.PuedeEliminar))
    /// </summary>
    public async Task<bool> TienePermisoAsync(
        int rolId,
        int menuId,
        Func<Permiso, bool> verificador)
    {
        try
        {
            var permiso = await _menuRepository.GetPermisoAsync(rolId, menuId);
            return permiso != null && verificador(permiso);
        }
        catch
        {
            return false; // Si falla la consulta, denegar acceso (fail-safe)
        }
    }
}
