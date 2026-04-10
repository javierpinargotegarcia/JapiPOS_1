using Compras.Domain.Compras;

namespace Compras.Application.Interfaces;

public interface IOrdenCompraRepository
{
    Task<List<OrdenCompra>>        GetAllAsync();
    Task<OrdenCompra?>             GetByIdAsync(int id);
    Task<List<DetalleOrdenCompra>> GetDetalleAsync(int ordenCompraId);
    Task<(int Id, string Numero)>  InsertAsync(OrdenCompra orden);
    Task                           UpdateAsync(OrdenCompra orden);
    Task                           InsertDetalleAsync(DetalleOrdenCompra detalle);
    Task                           DeleteDetalleAsync(int detalleId);
    Task                           AnularAsync(int id);
    Task                           RecibirAsync(int id, int usuarioId);
}
