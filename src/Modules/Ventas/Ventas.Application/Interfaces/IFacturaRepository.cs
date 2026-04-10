using Ventas.Domain.Ventas;

namespace Ventas.Application.Interfaces;

public interface IFacturaRepository
{
    Task<List<Factura>>           GetAllAsync(DateTime? desde, DateTime? hasta, string? origen, int? clienteId, int? productoId = null, string? estado = null);
    Task<Factura?>                GetByIdAsync(int id);
    Task<List<DetalleFactura>>    GetDetalleAsync(int facturaId);
    Task<(int Id, string Numero)> InsertAsync(Factura f);
    Task                          AnularAsync(int id, int usuarioId, string motivo);
    Task                          CambiarEstadoAsync(int id, string nuevoEstado, int usuarioId);
    Task                          EmitirAsync(int id, string formaPago, string tipoPago, int diasCredito, decimal montoPagado, int? sesionCajaId, int usuarioId);
    Task                          UpdatePedidoAsync(int id, int bodegaId, string? observacion, DateTime? fechaEntrega, int usuarioId, List<DetalleFactura> detalle);
    Task<List<TopProductoVenta>>  GetTopProductosAsync(DateTime desde, DateTime hasta, int top = 10);
}
