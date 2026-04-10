using Contabilidad.Domain.Contabilidad;

namespace Contabilidad.Application.Interfaces;

public interface IInformeContableRepository
{
    Task<List<FilaSaldoCuenta>>       GetSaldosCuentaAsync(DateOnly? desde, DateOnly? hasta, int? cuentaId);
    Task<List<FilaLibroMayor>>        GetLibroMayorAsync(int cuentaId, DateOnly? desde, DateOnly? hasta);
    Task<List<FilaLibroDiario>>       GetLibroDiarioAsync(DateOnly? desde, DateOnly? hasta, int? cuentaId);
    Task<List<FilaBalance>>           GetBalanceGeneralAsync(DateOnly? hasta);
    Task<List<FilaBalance>>           GetEstadoResultadosAsync(DateOnly? desde, DateOnly? hasta);
    Task<List<FilaBalanceComparativo>> GetBalanceComparativoAsync(DateOnly? hastaActual, DateOnly? hastaAnterior);
    Task<List<FilaBalanceComparativo>> GetEstadoResultadosComparativoAsync(
        DateOnly? desdeActual, DateOnly? hastaActual,
        DateOnly? desdeAnterior, DateOnly? hastaAnterior);
}
