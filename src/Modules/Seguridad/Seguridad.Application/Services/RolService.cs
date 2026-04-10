using Shared.Domain.Common;
using Seguridad.Application.Interfaces;
using Seguridad.Domain.Seguridad;

namespace Seguridad.Application.Services;

public class RolService : ServiceBase
{
    private readonly IRolRepository _repo;

    public RolService(IRolRepository repo) => _repo = repo;

    public async Task<ServiceResult<List<Rol>>> GetAllAsync()
        => await ExecuteAsync(() => _repo.GetAllAsync());

    public async Task<ServiceResult<int>> CrearAsync(string nombre, string? descripcion)
    {
        return await ExecuteAsync(async () =>
        {
            if (string.IsNullOrWhiteSpace(nombre))
                throw new InvalidOperationException("El nombre del rol es requerido.");

            var rol = new Rol { Nombre = nombre.Trim(), Descripcion = descripcion?.Trim() ?? string.Empty, Activo = true };
            return await _repo.InsertAsync(rol);
        });
    }

    public async Task<ServiceResult> ActualizarAsync(int id, string nombre, string? descripcion, bool activo)
    {
        return await ExecuteAsync(async () =>
        {
            if (string.IsNullOrWhiteSpace(nombre))
                throw new InvalidOperationException("El nombre del rol es requerido.");

            var rol = new Rol { Id = id, Nombre = nombre.Trim(), Descripcion = descripcion?.Trim() ?? string.Empty, Activo = activo };
            await _repo.UpdateAsync(rol);
        });
    }

    public async Task<ServiceResult> EliminarAsync(int id)
        => await ExecuteAsync(() => _repo.DeleteAsync(id));
}
