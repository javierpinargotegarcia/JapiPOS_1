using Ventas.Domain.Ventas;

namespace Ventas.Application.Interfaces;

public interface IPedidoRepository
{
    Task<List<Pedido>>        GetAllAsync(string? estado);
    Task<List<DetallePedido>> GetDetalleAsync(int pedidoId);
    Task<(int Id, string Numero)> InsertAsync(Pedido p);
    Task                      UpdateEstadoAsync(int id, string estado, int usuarioId);
    Task                      UpdateDetalleAsync(int pedidoId, int usuarioId, List<DetallePedido> detalle);
    Task<(int Id, string Numero)> ConvertirAsync(
        int   pedidoId,
        int   usuarioId,
        int   bodegaId,
        int?  sesionCajaId,
        string formaPago,
        decimal montoPagado,
        string tipoPago,
        int   diasCredito);
}
