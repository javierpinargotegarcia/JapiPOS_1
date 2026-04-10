using Shared.Domain.Common;
using Contabilidad.Application.Interfaces;
using Contabilidad.Domain.Contabilidad;

namespace Contabilidad.Application.Services;

public class InformeContableService : ServiceBase
{
    private readonly IInformeContableRepository _repo;
    public InformeContableService(IInformeContableRepository repo) => _repo = repo;

    public Task<ServiceResult<List<FilaSaldoCuenta>>> GetSaldosCuentaAsync(DateOnly? desde, DateOnly? hasta, int? cuentaId)
        => ExecuteAsync(() => _repo.GetSaldosCuentaAsync(desde, hasta, cuentaId));

    public Task<ServiceResult<List<FilaLibroMayor>>> GetLibroMayorAsync(int cuentaId, DateOnly? desde, DateOnly? hasta)
        => ExecuteAsync(() => _repo.GetLibroMayorAsync(cuentaId, desde, hasta));

    public Task<ServiceResult<List<FilaLibroDiario>>> GetLibroDiarioAsync(DateOnly? desde, DateOnly? hasta, int? cuentaId)
        => ExecuteAsync(() => _repo.GetLibroDiarioAsync(desde, hasta, cuentaId));

    public Task<ServiceResult<List<FilaBalance>>> GetBalanceGeneralAsync(DateOnly? hasta)
        => ExecuteAsync(() => _repo.GetBalanceGeneralAsync(hasta));

    public Task<ServiceResult<List<FilaBalance>>> GetEstadoResultadosAsync(DateOnly? desde, DateOnly? hasta)
        => ExecuteAsync(() => _repo.GetEstadoResultadosAsync(desde, hasta));

    public Task<ServiceResult<List<FilaBalanceComparativo>>> GetBalanceComparativoAsync(DateOnly? hastaActual, DateOnly? hastaAnterior)
        => ExecuteAsync(() => _repo.GetBalanceComparativoAsync(hastaActual, hastaAnterior));

    public Task<ServiceResult<List<FilaBalanceComparativo>>> GetEstadoResultadosComparativoAsync(
        DateOnly? desdeActual, DateOnly? hastaActual,
        DateOnly? desdeAnterior, DateOnly? hastaAnterior)
        => ExecuteAsync(() => _repo.GetEstadoResultadosComparativoAsync(desdeActual, hastaActual, desdeAnterior, hastaAnterior));
}
