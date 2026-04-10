using Shared.Domain.Common;
using Ventas.Application.Interfaces;
using Ventas.Domain.Ventas;

namespace Ventas.Application.Services;

public class DevolucionVentaService : ServiceBase
{
    private readonly IDevolucionVentaRepository _repo;
    public DevolucionVentaService(IDevolucionVentaRepository repo) => _repo = repo;

    public async Task<ServiceResult<List<DevolucionVenta>>> GetAllAsync(
        DateTime? desde, DateTime? hasta, int? clienteId = null, string? estado = null)
        => await ExecuteAsync(() => _repo.GetAllAsync(desde, hasta, clienteId, estado));

    public async Task<ServiceResult<DevolucionVenta?>> GetByIdAsync(int id)
        => await ExecuteAsync(() => _repo.GetByIdAsync(id));

    public async Task<ServiceResult<(int Id, string Numero)>> InsertAsync(DevolucionVenta d)
    {
        return await ExecuteAsync(async () =>
        {
            if (d.FacturaId <= 0)
                throw new InvalidOperationException("Debe seleccionar una factura.");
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
