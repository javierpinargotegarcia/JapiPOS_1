using Compras.Domain.Compras;

namespace Compras.Application.Interfaces;

public interface IDevolucionCompraRepository
{
    Task<List<DevolucionCompra>>        GetAllAsync(DateTime? desde, DateTime? hasta, int? proveedorId = null, string? estado = null);
    Task<DevolucionCompra?>             GetByIdAsync(int id);
    Task<List<DetalleDevolucionCompra>> GetDetalleAsync(int devolucionId);
    Task<(int Id, string Numero)>       InsertAsync(DevolucionCompra d);
    Task                                AnularAsync(int id, int usuarioId);
}
