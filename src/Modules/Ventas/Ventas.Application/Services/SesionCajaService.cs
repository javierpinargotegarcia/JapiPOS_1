using Shared.Domain.Common;
using Ventas.Application.Interfaces;
using Ventas.Domain.Ventas;

namespace Ventas.Application.Services;

public class SesionCajaService : ServiceBase
{
    private readonly ISesionCajaRepository _repo;

    public SesionCajaService(ISesionCajaRepository repo) => _repo = repo;

    public async Task<ServiceResult<SesionCaja?>> GetSesionActivaAsync(int usuarioId)
        => await ExecuteAsync(() => _repo.GetSesionActivaAsync(usuarioId));

    public async Task<ServiceResult<int>> AbrirAsync(int usuarioId, int bodegaId, decimal montoApertura,
                                                      int? terminalPOSId = null, int? sucursalId = null)
    {
        return await ExecuteAsync(async () =>
        {
            if (usuarioId <= 0)
                throw new InvalidOperationException("Usuario no válido.");
            if (bodegaId <= 0)
                throw new InvalidOperationException("Debe seleccionar una bodega.");
            if (montoApertura < 0)
                throw new InvalidOperationException("El monto de apertura no puede ser negativo.");

            return await _repo.AbrirAsync(usuarioId, bodegaId, montoApertura, terminalPOSId, sucursalId);
        });
    }

    public async Task<ServiceResult> CerrarAsync(int id, decimal montoDeclarado, string? observacion)
    {
        return await ExecuteAsync(async () =>
        {
            if (montoDeclarado < 0)
                throw new InvalidOperationException("El monto declarado no puede ser negativo.");
            await _repo.CerrarAsync(id, montoDeclarado, observacion);
        });
    }

    public async Task<ServiceResult<List<MovimientoCaja>>> GetMovimientosAsync(int sesionCajaId)
        => await ExecuteAsync(() => _repo.GetMovimientosAsync(sesionCajaId));

    public async Task<ServiceResult> InsertMovimientoAsync(MovimientoCaja m)
    {
        return await ExecuteAsync(async () =>
        {
            if (m.Monto <= 0)
                throw new InvalidOperationException("El monto debe ser mayor a cero.");
            if (string.IsNullOrWhiteSpace(m.Concepto))
                throw new InvalidOperationException("Debe indicar el concepto del movimiento.");
            await _repo.InsertMovimientoAsync(m);
        });
    }

    public async Task<ServiceResult<List<SesionCaja>>> GetHistorialAsync(DateTime desde, DateTime hasta, int? usuarioId = null)
        // Normalizar a medianoche: el SP usa < DATEADD(DAY,1,@Hasta) → incluye todo el último día
        => await ExecuteAsync(() => _repo.GetHistorialAsync(desde.Date, hasta.Date, usuarioId));

    public async Task<ServiceResult<List<SesionCaja>>> GetSesionesAbiertasAsync()
        => await ExecuteAsync(() => _repo.GetSesionesAbiertasAsync());
}
