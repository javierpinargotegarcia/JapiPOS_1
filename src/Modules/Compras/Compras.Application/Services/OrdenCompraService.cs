using Shared.Domain.Common;
using Compras.Application.Interfaces;
using Compras.Domain.Compras;

namespace Compras.Application.Services;

public class OrdenCompraService : ServiceBase
{
    private readonly IOrdenCompraRepository _repo;

    public OrdenCompraService(IOrdenCompraRepository repo) => _repo = repo;

    public async Task<ServiceResult<List<OrdenCompra>>> GetAllAsync()
        => await ExecuteAsync(() => _repo.GetAllAsync());

    public async Task<ServiceResult<OrdenCompra?>> GetByIdAsync(int id)
        => await ExecuteAsync(() => _repo.GetByIdAsync(id));

    public async Task<ServiceResult<List<DetalleOrdenCompra>>> GetDetalleAsync(int ordenCompraId)
        => await ExecuteAsync(() => _repo.GetDetalleAsync(ordenCompraId));

    public async Task<ServiceResult<(int Id, string Numero)>> CrearAsync(OrdenCompra orden)
    {
        return await ExecuteAsync(async () =>
        {
            if (orden.ProveedorId <= 0)
                throw new InvalidOperationException("Debe seleccionar un proveedor.");
            if (orden.BodegaId <= 0)
                throw new InvalidOperationException("Debe seleccionar una bodega.");
            return await _repo.InsertAsync(orden);
        });
    }

    public async Task<ServiceResult> ActualizarAsync(OrdenCompra orden)
    {
        return await ExecuteAsync(async () =>
        {
            if (orden.ProveedorId <= 0)
                throw new InvalidOperationException("Debe seleccionar un proveedor.");
            if (orden.BodegaId <= 0)
                throw new InvalidOperationException("Debe seleccionar una bodega.");
            await _repo.UpdateAsync(orden);
        });
    }

    public async Task<ServiceResult> AgregarDetalleAsync(DetalleOrdenCompra detalle)
    {
        return await ExecuteAsync(async () =>
        {
            if (detalle.Cantidad <= 0)
                throw new InvalidOperationException("La cantidad debe ser mayor a cero.");
            if (detalle.CostoUnitario < 0)
                throw new InvalidOperationException("El costo unitario no puede ser negativo.");
            await _repo.InsertDetalleAsync(detalle);
        });
    }

    public async Task<ServiceResult> EliminarDetalleAsync(int detalleId)
        => await ExecuteAsync(() => _repo.DeleteDetalleAsync(detalleId));

    public async Task<ServiceResult> AnularAsync(int id)
        => await ExecuteAsync(() => _repo.AnularAsync(id));

    public async Task<ServiceResult> RecibirAsync(int id, int usuarioId)
        => await ExecuteAsync(() => _repo.RecibirAsync(id, usuarioId));
}
