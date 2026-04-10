using Contabilidad.Domain.Contabilidad;

namespace Contabilidad.Application.Interfaces;

public interface IConfigContableRepository
{
    // Config global SRI
    Task<ConfigGlobal>           GetConfigAsync();
    Task                         UpsertConfigAsync(ConfigGlobal cfg, string usuario);

    // Tasas de IVA
    Task<List<TasaIva>>          GetTasasIvaAsync(bool? soloActivas = null);
    Task                         UpdateTasaIvaAsync(TasaIva tasa);

    // Ejercicios fiscales
    Task<List<EjercicioFiscal>>  GetEjerciciosAsync();
    Task<int>                    InsertEjercicioAsync(int anio, string usuario);
    Task                         CerrarEjercicioAsync(int anio, string usuario);

    // Períodos contables
    Task<List<PeriodoContable>>  GetPeriodosByAnioAsync(int anio);
    Task<string>                 GetEstadoPeriodoAsync(int anio, int mes);
    Task                         CerrarPeriodoAsync(int anio, int mes, string usuario);
    Task                         ReabrirPeriodoAsync(int anio, int mes, string usuario);

    // Cuentas predeterminadas
    Task<List<CuentaPredeterminada>> GetCuentasPredeterminadasAsync();
    Task                             UpdateCuentaPredeterminadaAsync(int id, int? cuentaId);
}
