using Shared.Domain.Common;
using Inventario.Application.Interfaces;
using Inventario.Domain.Inventario;

namespace Inventario.Application.Services;

/// <summary>Servicio de bodegas / almacenes.</summary>
public class BodegaService : ServiceBase
{
    private readonly IBodegaRepository _repo;

    public BodegaService(IBodegaRepository repo) => _repo = repo;

    public async Task<ServiceResult<List<Bodega>>> GetAllAsync()
        => await ExecuteAsync(() => _repo.GetAllAsync());

    public async Task<ServiceResult<List<Bodega>>> GetBySucursalAsync(int sucursalId)
        => await ExecuteAsync(() => _repo.GetBySucursalAsync(sucursalId));

    public async Task<ServiceResult<int>> CrearAsync(Bodega bodega)
    {
        return await ExecuteAsync(async () =>
        {
            if (string.IsNullOrWhiteSpace(bodega.Nombre))
                throw new InvalidOperationException("El nombre de la bodega es requerido.");
            return await _repo.InsertAsync(bodega);
        });
    }

    public async Task<ServiceResult> ActualizarAsync(Bodega bodega)
    {
        return await ExecuteAsync(async () =>
        {
            if (string.IsNullOrWhiteSpace(bodega.Nombre))
                throw new InvalidOperationException("El nombre de la bodega es requerido.");
            await _repo.UpdateAsync(bodega);
        });
    }

    public async Task<ServiceResult> EliminarAsync(int id)
        => await ExecuteAsync(() => _repo.DeleteAsync(id));
}
