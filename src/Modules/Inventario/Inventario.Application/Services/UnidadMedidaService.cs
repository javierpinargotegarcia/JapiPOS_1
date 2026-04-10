using Shared.Domain.Common;
using Inventario.Application.Interfaces;
using Inventario.Domain.Inventario;

namespace Inventario.Application.Services;

/// <summary>Servicio de unidades de medida.</summary>
public class UnidadMedidaService : ServiceBase
{
    private readonly IUnidadMedidaRepository _repo;

    public UnidadMedidaService(IUnidadMedidaRepository repo) => _repo = repo;

    public async Task<ServiceResult<List<UnidadMedida>>> GetAllAsync()
        => await ExecuteAsync(() => _repo.GetAllAsync());

    public async Task<ServiceResult<int>> CrearAsync(UnidadMedida unidad)
    {
        return await ExecuteAsync(async () =>
        {
            if (string.IsNullOrWhiteSpace(unidad.Nombre))
                throw new InvalidOperationException("El nombre es requerido.");
            if (string.IsNullOrWhiteSpace(unidad.Abreviatura))
                throw new InvalidOperationException("La abreviatura es requerida.");
            return await _repo.InsertAsync(unidad);
        });
    }

    public async Task<ServiceResult> ActualizarAsync(UnidadMedida unidad)
    {
        return await ExecuteAsync(async () =>
        {
            if (string.IsNullOrWhiteSpace(unidad.Nombre))
                throw new InvalidOperationException("El nombre es requerido.");
            await _repo.UpdateAsync(unidad);
        });
    }

    public async Task<ServiceResult> EliminarAsync(int id)
        => await ExecuteAsync(() => _repo.DeleteAsync(id));
}
