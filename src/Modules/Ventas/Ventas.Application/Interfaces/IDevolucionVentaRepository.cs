using Ventas.Domain.Ventas;

namespace Ventas.Application.Interfaces;

public interface IDevolucionVentaRepository
{
    Task<List<DevolucionVenta>>         GetAllAsync(DateTime? desde, DateTime? hasta, int? clienteId = null, string? estado = null);
    Task<DevolucionVenta?>              GetByIdAsync(int id);
    Task<List<DetalleDevolucionVenta>>  GetDetalleAsync(int devolucionId);
    Task<(int Id, string Numero)>       InsertAsync(DevolucionVenta d);
    Task                                AnularAsync(int id, int usuarioId);
}
