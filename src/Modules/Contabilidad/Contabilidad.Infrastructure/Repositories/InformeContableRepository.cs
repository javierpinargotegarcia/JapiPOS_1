using Microsoft.Data.SqlClient;
using Contabilidad.Application.Interfaces;
using Contabilidad.Domain.Contabilidad;
using Shared.Infrastructure.Common;
using Shared.Infrastructure.Data;

namespace Contabilidad.Infrastructure.Repositories;

public class InformeContableRepository : RepositoryBase, IInformeContableRepository
{
    public InformeContableRepository(IDbConnectionFactory connectionFactory) : base(connectionFactory) { }

    // ── helpers privados ──────────────────────────────────────

    private static SqlParameter DateParam(string name, DateOnly? value)
        => value.HasValue
            ? new SqlParameter(name, value.Value.ToDateTime(TimeOnly.MinValue))
            : new SqlParameter(name, System.DBNull.Value);

    // ── 1. Saldos de Cuenta ───────────────────────────────────

    public Task<List<FilaSaldoCuenta>> GetSaldosCuentaAsync(DateOnly? desde, DateOnly? hasta, int? cuentaId)
    {
        var p = new[]
        {
            DateParam("@Desde",    desde),
            DateParam("@Hasta",    hasta),
            new SqlParameter("@CuentaId", cuentaId.HasValue ? (object)cuentaId.Value : System.DBNull.Value),
        };
        return ExecuteReaderAsync("Contabilidad.sp_Informe_SaldosCuenta", MapSaldo, p);
    }

    private static FilaSaldoCuenta MapSaldo(SqlDataReader r) => new()
    {
        CuentaId     = GetInt(r, "CuentaId"),
        CuentaCodigo = GetString(r, "CuentaCodigo"),
        CuentaNombre = GetString(r, "CuentaNombre"),
        Tipo         = GetString(r, "Tipo"),
        Naturaleza   = GetString(r, "Naturaleza"),
        Nivel        = GetInt(r, "Nivel"),
        TotalDebe    = GetDecimal(r, "TotalDebe"),
        TotalHaber   = GetDecimal(r, "TotalHaber"),
        Saldo        = GetDecimal(r, "Saldo"),
    };

    // ── 2. Libro Mayor ────────────────────────────────────────

    public Task<List<FilaLibroMayor>> GetLibroMayorAsync(int cuentaId, DateOnly? desde, DateOnly? hasta)
    {
        var p = new[]
        {
            new SqlParameter("@CuentaId", cuentaId),
            DateParam("@Desde", desde),
            DateParam("@Hasta", hasta),
        };
        return ExecuteReaderAsync("Contabilidad.sp_Informe_LibroMayor", MapMayor, p);
    }

    private static FilaLibroMayor MapMayor(SqlDataReader r) => new()
    {
        AsientoId       = GetInt(r, "AsientoId"),
        Fecha           = GetDateTime(r, "Fecha"),
        NumeroDocumento = GetString(r, "NumeroDocumento"),
        TipoEvento      = GetString(r, "TipoEvento"),
        Descripcion     = GetString(r, "RubroNombre"),
        Lado            = GetString(r, "Lado"),
        Monto           = GetDecimal(r, "Monto"),
        SaldoAcumulado  = GetDecimal(r, "SaldoAcumulado"),
    };

    // ── 3. Libro Diario ───────────────────────────────────────

    public Task<List<FilaLibroDiario>> GetLibroDiarioAsync(DateOnly? desde, DateOnly? hasta, int? cuentaId)
    {
        var p = new[]
        {
            DateParam("@Desde", desde),
            DateParam("@Hasta", hasta),
            new SqlParameter("@CuentaId", cuentaId.HasValue ? (object)cuentaId.Value : System.DBNull.Value),
        };
        return ExecuteReaderAsync("Contabilidad.sp_Informe_LibroDiario", MapDiario, p);
    }

    private static FilaLibroDiario MapDiario(SqlDataReader r) => new()
    {
        AsientoId       = GetInt(r, "AsientoId"),
        Fecha           = GetDateTime(r, "Fecha"),
        TipoEvento      = GetString(r, "TipoEvento"),
        NumeroDocumento = GetString(r, "NumeroDocumento"),
        Descripcion     = GetString(r, "Descripcion"),
        LineaId         = GetInt(r, "LineaId"),
        CuentaCodigo    = GetString(r, "CuentaCodigo"),
        CuentaNombre    = GetString(r, "CuentaNombre"),
        Lado            = GetString(r, "Lado"),
        Monto           = GetDecimal(r, "Monto"),
    };

    // ── 4. Balance General ────────────────────────────────────

    public Task<List<FilaBalance>> GetBalanceGeneralAsync(DateOnly? hasta)
    {
        var p = new[] { DateParam("@Hasta", hasta) };
        return ExecuteReaderAsync("Contabilidad.sp_Informe_BalanceGeneral", MapBalance, p);
    }

    // ── 5. Estado de Resultados ───────────────────────────────

    public Task<List<FilaBalance>> GetEstadoResultadosAsync(DateOnly? desde, DateOnly? hasta)
    {
        var p = new[] { DateParam("@Desde", desde), DateParam("@Hasta", hasta) };
        return ExecuteReaderAsync("Contabilidad.sp_Informe_EstadoResultados", MapBalance, p);
    }

    private static FilaBalance MapBalance(SqlDataReader r) => new()
    {
        Tipo         = GetString(r, "Tipo"),
        CuentaId     = GetInt(r, "CuentaId"),
        CuentaCodigo = GetString(r, "CuentaCodigo"),
        CuentaNombre = GetString(r, "CuentaNombre"),
        Nivel        = GetInt(r, "Nivel"),
        Naturaleza   = GetString(r, "Naturaleza"),
        TotalDebe    = GetDecimal(r, "TotalDebe"),
        TotalHaber   = GetDecimal(r, "TotalHaber"),
        Saldo        = GetDecimal(r, "Saldo"),
    };

    // ── 6. Balance Comparativo ────────────────────────────────

    public Task<List<FilaBalanceComparativo>> GetBalanceComparativoAsync(DateOnly? hastaActual, DateOnly? hastaAnterior)
    {
        var p = new[]
        {
            DateParam("@HastaActual",   hastaActual),
            DateParam("@HastaAnterior", hastaAnterior),
        };
        return ExecuteReaderAsync("Contabilidad.sp_Informe_BalanceComparativo", MapComparativo, p);
    }

    // ── 7. Estado de Resultados Comparativo ───────────────────

    public Task<List<FilaBalanceComparativo>> GetEstadoResultadosComparativoAsync(
        DateOnly? desdeActual, DateOnly? hastaActual,
        DateOnly? desdeAnterior, DateOnly? hastaAnterior)
    {
        var p = new[]
        {
            DateParam("@DesdeActual",   desdeActual),
            DateParam("@HastaActual",   hastaActual),
            DateParam("@DesdeAnterior", desdeAnterior),
            DateParam("@HastaAnterior", hastaAnterior),
        };
        return ExecuteReaderAsync("Contabilidad.sp_Informe_EstadoResultadosComparativo", MapComparativo, p);
    }

    private static FilaBalanceComparativo MapComparativo(SqlDataReader r) => new()
    {
        Tipo                 = GetString(r, "Tipo"),
        CuentaId             = GetInt(r, "CuentaId"),
        CuentaCodigo         = GetString(r, "CuentaCodigo"),
        CuentaNombre         = GetString(r, "CuentaNombre"),
        Nivel                = GetInt(r, "Nivel"),
        SaldoActual          = GetDecimal(r, "SaldoActual"),
        SaldoAnterior        = GetDecimal(r, "SaldoAnterior"),
        Variacion            = GetDecimal(r, "Variacion"),
        PorcentajeVariacion  = r["PorcentajeVariacion"] == System.DBNull.Value
                               ? null
                               : (decimal?)Convert.ToDecimal(r["PorcentajeVariacion"]),
    };
}
