using Seguridad.Domain.Seguridad;

namespace Seguridad.Application.Interfaces;

public interface IPermisoRepository
{
    Task<List<Permiso>> GetByRolAsync(int rolId);
    Task                UpsertAsync(Permiso permiso);

    /// <summary>
    /// Sincroniza Seguridad.RolMenu desde los permisos guardados del rol.
    /// Llamar después de terminar de guardar todos los permisos.
    /// </summary>
    Task SyncRolMenuAsync(int rolId);
}
