using Shared.Domain.Common;
using Seguridad.Application.Interfaces;
using Seguridad.Domain.Seguridad;

namespace Seguridad.Application.Services;

public class PermisoService : ServiceBase
{
    private readonly IPermisoRepository _repo;

    public PermisoService(IPermisoRepository repo) => _repo = repo;

    public async Task<ServiceResult<List<Permiso>>> GetByRolAsync(int rolId)
        => await ExecuteAsync(() => _repo.GetByRolAsync(rolId));

    public async Task<ServiceResult> GuardarAsync(List<Permiso> permisos)
    {
        return await ExecuteAsync(async () =>
        {
            if (permisos.Count == 0) return;

            foreach (var p in permisos)
                await _repo.UpsertAsync(p);

            // Sincronizar el menú del rol: pantallas y grupos padres se
            // activan/desactivan automáticamente según los permisos guardados.
            await _repo.SyncRolMenuAsync(permisos[0].RolId);
        });
    }
}
