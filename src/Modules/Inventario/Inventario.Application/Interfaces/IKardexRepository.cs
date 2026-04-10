using Inventario.Domain.Inventario;

namespace Inventario.Application.Interfaces;

public interface IKardexRepository
{
    Task<List<MovimientoKardex>> GetByProductoAsync(int productoId);
    Task<List<MovimientoKardex>> GetByFechasAsync(DateTime desde, DateTime hasta);
    Task<List<MovimientoKardex>> GetUltimosAsync(int cantidad);
    Task RegistrarMovimientoAsync(MovimientoKardex movimiento);
}
