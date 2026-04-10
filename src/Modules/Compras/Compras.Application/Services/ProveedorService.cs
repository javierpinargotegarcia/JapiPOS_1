using Shared.Domain.Common;
using Compras.Application.Interfaces;
using Compras.Domain.Compras;

namespace Compras.Application.Services;

public class ProveedorService : ServiceBase
{
    private readonly IProveedorRepository _repo;

    public ProveedorService(IProveedorRepository repo) => _repo = repo;

    public async Task<ServiceResult<List<Proveedor>>> GetAllAsync()
        => await ExecuteAsync(() => _repo.GetAllAsync());

    public async Task<ServiceResult<Proveedor?>> GetByIdAsync(int id)
        => await ExecuteAsync(() => _repo.GetByIdAsync(id));

    public async Task<ServiceResult<int>> CrearAsync(Proveedor proveedor)
    {
        return await ExecuteAsync(async () =>
        {
            if (string.IsNullOrWhiteSpace(proveedor.Nombre))
                throw new InvalidOperationException("El nombre del proveedor es obligatorio.");
            if (string.IsNullOrWhiteSpace(proveedor.RUC))
                throw new InvalidOperationException("El RUC es obligatorio.");
            return await _repo.InsertAsync(proveedor);
        });
    }

    public async Task<ServiceResult> ActualizarAsync(Proveedor proveedor)
    {
        return await ExecuteAsync(async () =>
        {
            if (string.IsNullOrWhiteSpace(proveedor.Nombre))
                throw new InvalidOperationException("El nombre del proveedor es obligatorio.");
            if (string.IsNullOrWhiteSpace(proveedor.RUC))
                throw new InvalidOperationException("El RUC es obligatorio.");
            await _repo.UpdateAsync(proveedor);
        });
    }

    public async Task<ServiceResult> EliminarAsync(int id)
        => await ExecuteAsync(() => _repo.DeleteAsync(id));
}
