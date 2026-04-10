using Shared.Domain.Common;
using Compras.Application.Interfaces;
using Compras.Domain.Compras;

namespace Compras.Application.Services;

public class DevolucionCompraService : ServiceBase
{
    private readonly IDevolucionCompraRepository _repo;
    public DevolucionCompraService(IDevolucionCompraRepository repo) => _repo = repo;

    public async Task<ServiceResult<List<DevolucionCompra>>> GetAllAsync(
        DateTime? desde, DateTime? hasta, int? proveedorId = null, string? estado = null)
        => await ExecuteAsync(() => _repo.GetAllAsync(desde, hasta, proveedorId, estado));

    public async Task<ServiceResult<DevolucionCompra?>> GetByIdAsync(int id)
        => await ExecuteAsync(() => _repo.GetByIdAsync(id));

    public async Task<ServiceResult<(int Id, string Numero)>> InsertAsync(DevolucionCompra d)
    {
        return await ExecuteAsync(async () =>
        {
            if (d.OrdenCompraId <= 0)
                throw new InvalidOperationException("Debe seleccionar una orden de compra.");
            if (d.BodegaId <= 0)
                throw new InvalidOperationException("Debe seleccionar una bodega.");
            if (!d.Detalle.Any())
                throw new InvalidOperationException("Debe agregar al menos un producto.");
            if (d.Detalle.Any(x => x.Cantidad <= 0))
                throw new InvalidOperationException("Las cantidades deben ser mayores a cero.");
            if (string.IsNullOrWhiteSpace(d.Motivo))
                throw new InvalidOperationException("Debe indicar el motivo de la devolución.");
            return await _repo.InsertAsync(d);
        });
    }

    public async Task<ServiceResult> AnularAsync(int id, int usuarioId)
    {
        return await ExecuteAsync(async () =>
        {
            if (id <= 0) throw new InvalidOperationException("ID no válido.");
            await _repo.AnularAsync(id, usuarioId);
        });
    }
}
