using Shared.Domain.Common;
using Inventario.Application.Interfaces;
using Inventario.Domain.Inventario;

namespace Inventario.Application.Services;

/// <summary>
/// Servicio de Kardex — registros de movimientos de inventario.
/// REGLA: El Kardex es de solo inserción. Nunca se editan ni eliminan movimientos.
/// </summary>
public class KardexService : ServiceBase
{
    private readonly IKardexRepository _repo;

    public KardexService(IKardexRepository repo) => _repo = repo;

    public async Task<ServiceResult<List<MovimientoKardex>>> GetByProductoAsync(int productoId)
        => await ExecuteAsync(() => _repo.GetByProductoAsync(productoId));

    public async Task<ServiceResult<List<MovimientoKardex>>> GetByFechasAsync(DateTime desde, DateTime hasta)
        => await ExecuteAsync(() => _repo.GetByFechasAsync(desde, hasta));

    public async Task<ServiceResult<List<MovimientoKardex>>> GetUltimosAsync(int cantidad = 100)
        => await ExecuteAsync(() => _repo.GetUltimosAsync(cantidad));

    public async Task<ServiceResult> RegistrarAjusteAsync(
        int productoId, int bodegaId, string tipo, decimal cantidad,
        decimal costoUnitario, string observacion, int usuarioId)
    {
        return await ExecuteAsync(async () =>
        {
            if (cantidad <= 0)
                throw new InvalidOperationException("La cantidad debe ser mayor a cero.");
            if (tipo is not ("ENT" or "SAL" or "TRF"))
                throw new InvalidOperationException("Tipo de movimiento inválido.");

            var concepto = tipo == "ENT" ? "AJUSTE_ENT" : "AJUSTE_SAL";

            var movimiento = new MovimientoKardex
            {
                ProductoId          = productoId,
                BodegaId            = bodegaId,
                TipoMovimiento      = tipo,
                Concepto            = concepto,
                Cantidad            = cantidad,
                CostoUnitario       = costoUnitario,
                Observacion         = observacion,
                UsuarioId           = usuarioId,
                DocumentoReferencia = null   // El SP genera ING-/EGR- automáticamente
            };

            await _repo.RegistrarMovimientoAsync(movimiento);
        });
    }
}
