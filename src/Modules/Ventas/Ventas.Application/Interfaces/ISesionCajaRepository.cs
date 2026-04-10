using Ventas.Domain.Ventas;

namespace Ventas.Application.Interfaces;

public interface ISesionCajaRepository
{
    Task<SesionCaja?>          GetSesionActivaAsync(int usuarioId);
    Task<int>                  AbrirAsync(int usuarioId, int bodegaId, decimal montoApertura,
                                          int? terminalPOSId = null, int? sucursalId = null);
    Task                       CerrarAsync(int id, decimal montoDeclarado, string? observacion);
    Task<List<MovimientoCaja>> GetMovimientosAsync(int sesionCajaId);
    Task                       InsertMovimientoAsync(MovimientoCaja m);
    Task<List<SesionCaja>>     GetHistorialAsync(DateTime desde, DateTime hasta, int? usuarioId = null);
    Task<List<SesionCaja>>     GetSesionesAbiertasAsync();
}
