using Shared.Domain.Common;
using Ventas.Application.Interfaces;
using Ventas.Domain.Ventas;

namespace Ventas.Application.Services;

public class PedidoService : ServiceBase
{
    private readonly IPedidoRepository _repo;

    public PedidoService(IPedidoRepository repo) => _repo = repo;

    public async Task<ServiceResult<List<Pedido>>> GetAllAsync(string? estado = null)
        => await ExecuteAsync(() => _repo.GetAllAsync(estado));

    public async Task<ServiceResult<List<DetallePedido>>> GetDetalleAsync(int pedidoId)
        => await ExecuteAsync(() => _repo.GetDetalleAsync(pedidoId));

    public async Task<ServiceResult<(int Id, string Numero)>> InsertAsync(Pedido p)
    {
        return await ExecuteAsync(async () =>
        {
            if (p.ClienteId <= 0)
                throw new InvalidOperationException("Debe seleccionar un cliente.");
            if (p.BodegaId <= 0)
                throw new InvalidOperationException("Debe seleccionar una bodega.");
            if (p.Detalle == null || p.Detalle.Count == 0)
                throw new InvalidOperationException("Debe agregar al menos un producto al detalle.");
            if (p.Detalle.Any(d => d.Cantidad <= 0))
                throw new InvalidOperationException("Todas las cantidades deben ser mayores a cero.");
            if (p.Detalle.Any(d => d.PrecioUnitario <= 0))
                throw new InvalidOperationException("Todos los precios deben ser mayores a cero.");

            return await _repo.InsertAsync(p);
        });
    }

    public async Task<ServiceResult> UpdateEstadoAsync(int id, string nuevoEstado, int usuarioId)
    {
        return await ExecuteAsync(async () =>
        {
            var estadosValidos = new[] { "PENDIENTE", "APROBADO", "ANULADO" };
            if (!estadosValidos.Contains(nuevoEstado))
                throw new InvalidOperationException($"Estado '{nuevoEstado}' no es válido.");

            await _repo.UpdateEstadoAsync(id, nuevoEstado, usuarioId);
        });
    }

    public async Task<ServiceResult> UpdateDetalleAsync(int pedidoId, int usuarioId, List<DetallePedido> detalle)
    {
        return await ExecuteAsync(async () =>
        {
            if (detalle == null || detalle.Count == 0)
                throw new InvalidOperationException("Debe agregar al menos un producto.");
            if (detalle.Any(d => d.Cantidad <= 0))
                throw new InvalidOperationException("Todas las cantidades deben ser mayores a cero.");

            await _repo.UpdateDetalleAsync(pedidoId, usuarioId, detalle);
        });
    }

    public async Task<ServiceResult<(int Id, string Numero)>> ConvertirAsync(
        int pedidoId,
        int usuarioId,
        int bodegaId,
        int? sesionCajaId,
        string formaPago,
        decimal montoPagado,
        string tipoPago,
        int diasCredito)
    {
        return await ExecuteAsync(async () =>
        {
            if (bodegaId <= 0)
                throw new InvalidOperationException("Debe seleccionar una bodega.");
            if (montoPagado < 0)
                throw new InvalidOperationException("El monto pagado no puede ser negativo.");

            return await _repo.ConvertirAsync(
                pedidoId, usuarioId, bodegaId, sesionCajaId,
                formaPago, montoPagado, tipoPago, diasCredito);
        });
    }
}
