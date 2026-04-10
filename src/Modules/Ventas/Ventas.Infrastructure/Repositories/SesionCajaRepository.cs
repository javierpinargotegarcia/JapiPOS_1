using Microsoft.Data.SqlClient;
using Ventas.Application.Interfaces;
using Ventas.Domain.Ventas;
using Shared.Infrastructure.Common;
using Shared.Infrastructure.Data;

namespace Ventas.Infrastructure.Repositories;

public class SesionCajaRepository : RepositoryBase, ISesionCajaRepository
{
    public SesionCajaRepository(IDbConnectionFactory connectionFactory) : base(connectionFactory) { }

    public async Task<SesionCaja?> GetSesionActivaAsync(int usuarioId)
    {
        var p = new[] { new SqlParameter("@UsuarioId", usuarioId) };
        return await ExecuteReaderSingleAsync("Caja.sp_Caja_GetSesionActiva", MapSesion, p);
    }

    public async Task<int> AbrirAsync(int usuarioId, int bodegaId, decimal montoApertura,
                                       int? terminalPOSId = null, int? sucursalId = null)
    {
        var p = new[]
        {
            new SqlParameter("@UsuarioId",     usuarioId),
            new SqlParameter("@BodegaId",      bodegaId),
            new SqlParameter("@MontoApertura", montoApertura),
            new SqlParameter("@TerminalPOSId", (object?)terminalPOSId ?? DBNull.Value),
            new SqlParameter("@SucursalId",    (object?)sucursalId    ?? DBNull.Value)
        };
        var id = await ExecuteScalarAsync<int>("Caja.sp_Caja_Abrir", p);
        return id;
    }

    public async Task CerrarAsync(int id, decimal montoDeclarado, string? observacion)
    {
        var p = new[]
        {
            new SqlParameter("@Id",                id),
            new SqlParameter("@MontoDeclarado",    montoDeclarado),
            new SqlParameter("@ObservacionCierre", (object?)observacion ?? DBNull.Value)
        };
        await ExecuteNonQueryAsync("Caja.sp_Caja_Cerrar", p);
    }

    public async Task<List<MovimientoCaja>> GetMovimientosAsync(int sesionCajaId)
    {
        var p = new[] { new SqlParameter("@SesionCajaId", sesionCajaId) };
        return await ExecuteReaderAsync("Caja.sp_Caja_GetMovimientos", MapMovimiento, p);
    }

    public async Task InsertMovimientoAsync(MovimientoCaja m)
    {
        var p = new[]
        {
            new SqlParameter("@SesionCajaId", m.SesionCajaId),
            new SqlParameter("@Tipo",         m.Tipo),
            new SqlParameter("@FormaPago",    m.FormaPago),
            new SqlParameter("@Monto",        m.Monto),
            new SqlParameter("@Concepto",     m.Concepto),
            new SqlParameter("@UsuarioId",    m.UsuarioId)
        };
        await ExecuteNonQueryAsync("Caja.sp_Caja_InsertMovimiento", p);
    }

    public async Task<List<SesionCaja>> GetHistorialAsync(DateTime desde, DateTime hasta, int? usuarioId = null)
    {
        var p = new[]
        {
            new SqlParameter("@Desde",     desde),
            new SqlParameter("@Hasta",     hasta),
            new SqlParameter("@UsuarioId", (object?)usuarioId ?? DBNull.Value)
        };
        return await ExecuteReaderAsync("Caja.sp_Caja_GetHistorial", MapSesion, p);
    }

    public async Task<List<SesionCaja>> GetSesionesAbiertasAsync()
        => await ExecuteReaderAsync("Caja.sp_Caja_GetSesionesAbiertas", MapSesion);

    private static SesionCaja MapSesion(SqlDataReader r) => new()
    {
        Id                  = GetInt(r, "Id"),
        UsuarioId           = GetInt(r, "UsuarioId"),
        UsuarioNombre       = GetString(r, "UsuarioNombre"),
        BodegaId            = GetInt(r, "BodegaId"),
        BodegaNombre        = GetStringNullable(r, "BodegaNombre"),
        TerminalPOSId       = r["TerminalPOSId"] == DBNull.Value ? null : GetInt(r, "TerminalPOSId"),
        TerminalNombre      = GetStringNullable(r, "TerminalNombre"),
        SucursalId          = r["SucursalId"] == DBNull.Value ? null : GetInt(r, "SucursalId"),
        SucursalNombre      = GetStringNullable(r, "SucursalNombre"),
        Estado              = GetString(r, "Estado"),
        FechaApertura       = GetDateTime(r, "FechaApertura"),
        FechaCierre         = GetDateTimeNullable(r, "FechaCierre"),
        MontoApertura       = GetDecimal(r, "MontoApertura"),
        TotalEfectivo       = GetDecimal(r, "TotalEfectivo"),
        TotalTarjeta        = GetDecimal(r, "TotalTarjeta"),
        TotalTransferencia  = GetDecimal(r, "TotalTransferencia"),
        MontoDeclarado      = GetDecimal(r, "MontoDeclarado"),
        Diferencia          = GetDecimal(r, "Diferencia"),
        ObservacionCierre   = GetStringNullable(r, "ObservacionCierre"),
        Activo              = GetBool(r, "Activo"),
        FechaCreacion       = GetDateTime(r, "FechaCreacion")
    };

    private static MovimientoCaja MapMovimiento(SqlDataReader r) => new()
    {
        Id            = GetInt(r, "Id"),
        SesionCajaId  = GetInt(r, "SesionCajaId"),
        Tipo          = GetString(r, "Tipo"),
        FormaPago     = GetString(r, "FormaPago"),
        Monto         = GetDecimal(r, "Monto"),
        Concepto      = GetString(r, "Concepto"),
        FacturaId     = r["FacturaId"] == DBNull.Value ? null : GetInt(r, "FacturaId"),
        FacturaNumero = GetStringNullable(r, "FacturaNumero"),
        UsuarioId     = GetInt(r, "UsuarioId"),
        FechaCreacion = GetDateTime(r, "FechaCreacion")
    };
}
