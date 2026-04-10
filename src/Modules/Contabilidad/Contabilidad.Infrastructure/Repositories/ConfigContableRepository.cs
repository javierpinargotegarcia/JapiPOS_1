using Microsoft.Data.SqlClient;
using Contabilidad.Application.Interfaces;
using Contabilidad.Domain.Contabilidad;
using Shared.Infrastructure.Common;
using Shared.Infrastructure.Data;

namespace Contabilidad.Infrastructure.Repositories;

public class ConfigContableRepository : RepositoryBase, IConfigContableRepository
{
    public ConfigContableRepository(IDbConnectionFactory connectionFactory) : base(connectionFactory) { }

    // ── Config Global ────────────────────────────────────────
    public async Task<ConfigGlobal> GetConfigAsync()
    {
        var result = await ExecuteReaderSingleAsync("Contabilidad.sp_ConfigGlobal_Get", MapConfig);
        return result ?? new ConfigGlobal();
    }

    public async Task UpsertConfigAsync(ConfigGlobal cfg, string usuario)
    {
        var p = new[]
        {
            new SqlParameter("@RUC",                  cfg.RUC),
            new SqlParameter("@RazonSocial",          cfg.RazonSocial),
            new SqlParameter("@NombreComercial",      (object?)cfg.NombreComercial ?? DBNull.Value),
            new SqlParameter("@Regimen",              cfg.Regimen),
            new SqlParameter("@TipoContribuyente",    cfg.TipoContribuyente),
            new SqlParameter("@ObligadoContabilidad", cfg.ObligadoContabilidad),
            new SqlParameter("@AgenteRetencion",      cfg.AgenteRetencion),
            new SqlParameter("@NumeroResolAgente",    (object?)cfg.NumeroResolAgente ?? DBNull.Value),
            new SqlParameter("@EjercicioActivo",      cfg.EjercicioActivo),
            new SqlParameter("@MonedaCodigo",         cfg.MonedaCodigo),
            new SqlParameter("@DecimalesPrecio",      cfg.DecimalesPrecio),
            new SqlParameter("@DecimalesTotal",       cfg.DecimalesTotal),
            new SqlParameter("@Usuario",              usuario),
        };
        await ExecuteNonQueryAsync("Contabilidad.sp_ConfigGlobal_Upsert", p);
    }

    // ── Tasas de IVA ─────────────────────────────────────────
    public async Task<List<TasaIva>> GetTasasIvaAsync(bool? soloActivas = null)
    {
        var p = new[] { new SqlParameter("@SoloActivas", soloActivas.HasValue ? (object)soloActivas.Value : DBNull.Value) };
        return await ExecuteReaderAsync("Contabilidad.sp_TasaIva_GetAll", MapTasaIva, p);
    }

    public async Task UpdateTasaIvaAsync(TasaIva tasa)
    {
        var p = new[]
        {
            new SqlParameter("@Id",             tasa.Id),
            new SqlParameter("@Descripcion",    tasa.Descripcion),
            new SqlParameter("@Porcentaje",     tasa.Porcentaje),
            new SqlParameter("@CodigoSRI",      tasa.CodigoSRI),
            new SqlParameter("@Predeterminado", tasa.Predeterminado),
            new SqlParameter("@Activo",         tasa.Activo),
            new SqlParameter("@FechaVigencia",  tasa.FechaVigencia),
        };
        await ExecuteNonQueryAsync("Contabilidad.sp_TasaIva_Update", p);
    }

    // ── Ejercicios Fiscales ───────────────────────────────────
    public async Task<List<EjercicioFiscal>> GetEjerciciosAsync()
        => await ExecuteReaderAsync("Contabilidad.sp_EjercicioFiscal_GetAll", MapEjercicio);

    public async Task<int> InsertEjercicioAsync(int anio, string usuario)
    {
        var p = new[]
        {
            new SqlParameter("@Anio",    anio),
            new SqlParameter("@Usuario", usuario),
        };
        return await ExecuteScalarAsync<int>("Contabilidad.sp_EjercicioFiscal_Insert", p);
    }

    public async Task CerrarEjercicioAsync(int anio, string usuario)
    {
        var p = new[]
        {
            new SqlParameter("@Anio",    anio),
            new SqlParameter("@Usuario", usuario),
        };
        await ExecuteNonQueryAsync("Contabilidad.sp_EjercicioFiscal_Cerrar", p);
    }

    // ── Períodos Contables ────────────────────────────────────
    public async Task<List<PeriodoContable>> GetPeriodosByAnioAsync(int anio)
    {
        var p = new[] { new SqlParameter("@Anio", anio) };
        return await ExecuteReaderAsync("Contabilidad.sp_PeriodoContable_GetByAnio", MapPeriodo, p);
    }

    public async Task<string> GetEstadoPeriodoAsync(int anio, int mes)
    {
        var p = new[]
        {
            new SqlParameter("@Anio", anio),
            new SqlParameter("@Mes",  mes),
        };
        var estado = await ExecuteScalarAsync<string>("Contabilidad.sp_PeriodoContable_GetEstado", p);
        return estado ?? "ABIERTO";
    }

    public async Task CerrarPeriodoAsync(int anio, int mes, string usuario)
    {
        var p = new[]
        {
            new SqlParameter("@Anio",    anio),
            new SqlParameter("@Mes",     mes),
            new SqlParameter("@Usuario", usuario),
        };
        await ExecuteNonQueryAsync("Contabilidad.sp_PeriodoContable_Cerrar", p);
    }

    public async Task ReabrirPeriodoAsync(int anio, int mes, string usuario)
    {
        var p = new[]
        {
            new SqlParameter("@Anio",    anio),
            new SqlParameter("@Mes",     mes),
            new SqlParameter("@Usuario", usuario),
        };
        await ExecuteNonQueryAsync("Contabilidad.sp_PeriodoContable_Reabrir", p);
    }

    // ── Cuentas Predeterminadas ───────────────────────────────
    public async Task<List<CuentaPredeterminada>> GetCuentasPredeterminadasAsync()
        => await ExecuteReaderAsync("Contabilidad.sp_CuentaPredeterminada_GetAll", MapCuentaPred);

    public async Task UpdateCuentaPredeterminadaAsync(int id, int? cuentaId)
    {
        var p = new[]
        {
            new SqlParameter("@Id",       id),
            new SqlParameter("@CuentaId", cuentaId.HasValue ? (object)cuentaId.Value : DBNull.Value),
        };
        await ExecuteNonQueryAsync("Contabilidad.sp_CuentaPredeterminada_Update", p);
    }

    // ── Mappers ───────────────────────────────────────────────
    private static ConfigGlobal MapConfig(SqlDataReader r) => new()
    {
        Id                   = GetInt(r, "Id"),
        RUC                  = GetString(r, "RUC"),
        RazonSocial          = GetString(r, "RazonSocial"),
        NombreComercial      = GetStringNullable(r, "NombreComercial"),
        Regimen              = GetString(r, "Regimen"),
        TipoContribuyente    = GetString(r, "TipoContribuyente"),
        ObligadoContabilidad = GetBool(r, "ObligadoContabilidad"),
        AgenteRetencion      = GetBool(r, "AgenteRetencion"),
        NumeroResolAgente    = GetStringNullable(r, "NumeroResolAgente"),
        EjercicioActivo      = GetInt(r, "EjercicioActivo"),
        MonedaCodigo         = GetString(r, "MonedaCodigo"),
        DecimalesPrecio      = GetInt(r, "DecimalesPrecio"),
        DecimalesTotal       = GetInt(r, "DecimalesTotal"),
        FechaModificacion    = GetDateTimeNullable(r, "FechaModificacion"),
        UsuarioModificacion  = GetStringNullable(r, "UsuarioModificacion"),
    };

    private static TasaIva MapTasaIva(SqlDataReader r) => new()
    {
        Id             = GetInt(r, "Id"),
        Codigo         = GetString(r, "Codigo"),
        Descripcion    = GetString(r, "Descripcion"),
        Porcentaje     = GetDecimal(r, "Porcentaje"),
        CodigoSRI      = GetString(r, "CodigoSRI"),
        Predeterminado = GetBool(r, "Predeterminado"),
        Activo         = GetBool(r, "Activo"),
        FechaVigencia  = GetDateTime(r, "FechaVigencia"),
    };

    private static EjercicioFiscal MapEjercicio(SqlDataReader r) => new()
    {
        Id            = GetInt(r, "Id"),
        Anio          = GetInt(r, "Anio"),
        Descripcion   = GetString(r, "Descripcion"),
        Estado        = GetString(r, "Estado"),
        FechaInicio   = GetDateTime(r, "FechaInicio"),
        FechaFin      = GetDateTime(r, "FechaFin"),
        FechaCierre   = GetDateTimeNullable(r, "FechaCierre"),
        UsuarioCierre = GetStringNullable(r, "UsuarioCierre"),
    };

    private static PeriodoContable MapPeriodo(SqlDataReader r) => new()
    {
        Id            = GetInt(r, "Id"),
        EjercicioId   = GetInt(r, "EjercicioId"),
        Anio          = GetInt(r, "Anio"),
        Mes           = GetInt(r, "Mes"),
        Descripcion   = GetString(r, "Descripcion"),
        Estado        = GetString(r, "Estado"),
        FechaCierre   = GetDateTimeNullable(r, "FechaCierre"),
        UsuarioCierre = GetStringNullable(r, "UsuarioCierre"),
    };

    private static CuentaPredeterminada MapCuentaPred(SqlDataReader r) => new()
    {
        Id           = GetInt(r, "Id"),
        Clave        = GetString(r, "Clave"),
        Descripcion  = GetString(r, "Descripcion"),
        CuentaId     = r["CuentaId"] == DBNull.Value ? null : GetInt(r, "CuentaId"),
        CuentaCodigo = GetStringNullable(r, "CuentaCodigo"),
        CuentaNombre = GetStringNullable(r, "CuentaNombre"),
        Activo       = GetBool(r, "Activo"),
    };
}
