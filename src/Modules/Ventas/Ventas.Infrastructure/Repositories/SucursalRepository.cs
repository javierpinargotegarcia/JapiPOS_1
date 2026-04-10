using Microsoft.Data.SqlClient;
using Ventas.Application.Interfaces;
using Ventas.Domain.Ventas;
using Shared.Infrastructure.Common;
using Shared.Infrastructure.Data;

namespace Ventas.Infrastructure.Repositories;

public class SucursalRepository : RepositoryBase, ISucursalRepository
{
    public SucursalRepository(IDbConnectionFactory connectionFactory) : base(connectionFactory) { }

    public async Task<List<Sucursal>> GetAllAsync()
        => await ExecuteReaderAsync("Ventas.sp_Sucursal_GetAll", MapSucursalRow);

    public async Task<Sucursal?> GetByIdAsync(int id)
    {
        var p = new[] { new SqlParameter("@Id", id) };
        return await ExecuteReaderSingleAsync("Ventas.sp_Sucursal_GetById", MapSucursalFull, p);
    }

    public async Task<int> InsertAsync(Sucursal s)
    {
        var p = Params(s);
        return await ExecuteScalarAsync<int>("Ventas.sp_Sucursal_Insert", p);
    }

    public async Task UpdateAsync(Sucursal s)
    {
        var p = new List<SqlParameter>(Params(s)) { new("@Id", s.Id), new("@Activo", s.Activo) };
        await ExecuteNonQueryAsync("Ventas.sp_Sucursal_Update", p.ToArray());
    }

    public async Task DeleteAsync(int id)
    {
        var p = new[] { new SqlParameter("@Id", id) };
        await ExecuteNonQueryAsync("Ventas.sp_Sucursal_Delete", p);
    }

    // ── helpers ──────────────────────────────────────────────────────────────

    private static SqlParameter[] Params(Sucursal s) => new[]
    {
        new SqlParameter("@Nombre",                s.Nombre),
        new SqlParameter("@RUC",                   s.RUC),
        new SqlParameter("@RazonSocial",           s.RazonSocial),
        new SqlParameter("@NombreComercial",       (object?)s.NombreComercial ?? DBNull.Value),
        new SqlParameter("@Direccion",             s.Direccion),
        new SqlParameter("@Telefono",              (object?)s.Telefono ?? DBNull.Value),
        new SqlParameter("@CodigoEstablecimiento", s.CodigoEstablecimiento),
        new SqlParameter("@PuntoEmision",          s.PuntoEmision),
        new SqlParameter("@TipoAmbiente",          s.TipoAmbiente),
        new SqlParameter("@TipoEmision",           s.TipoEmision),
        new SqlParameter("@CertificadoP12Base64",  (object?)s.CertificadoP12Base64 ?? DBNull.Value),
        new SqlParameter("@ClaveCertificado",      (object?)s.ClaveCertificado     ?? DBNull.Value),
        new SqlParameter("@BodegaPrincipalId",     (object?)s.BodegaPrincipalId    ?? DBNull.Value),
        new SqlParameter("@EsPrincipal",           s.EsPrincipal)
    };

    /// <summary>Para GetAll — no incluye columnas de certificado.</summary>
    private static Sucursal MapSucursalRow(SqlDataReader r) => new()
    {
        Id                    = GetInt(r, "Id"),
        Nombre                = GetString(r, "Nombre"),
        RUC                   = GetString(r, "RUC"),
        RazonSocial           = GetString(r, "RazonSocial"),
        NombreComercial       = GetString(r, "NombreComercial"),
        Direccion             = GetString(r, "Direccion"),
        Telefono              = GetString(r, "Telefono"),
        CodigoEstablecimiento = GetString(r, "CodigoEstablecimiento"),
        PuntoEmision          = GetString(r, "PuntoEmision"),
        TipoAmbiente          = GetInt(r, "TipoAmbiente"),
        TipoEmision           = GetInt(r, "TipoEmision"),
        BodegaPrincipalId     = r["BodegaPrincipalId"] == DBNull.Value ? null : GetInt(r, "BodegaPrincipalId"),
        BodegaPrincipalNombre = GetString(r, "BodegaPrincipalNombre"),
        TieneCertificado      = GetBool(r, "TieneCertificado"),
        EsPrincipal           = GetBool(r, "EsPrincipal"),
        Activo                = GetBool(r, "Activo")
    };

    /// <summary>Para GetById — incluye columnas de certificado (para firma).</summary>
    private static Sucursal MapSucursalFull(SqlDataReader r) => new()
    {
        Id                    = GetInt(r, "Id"),
        Nombre                = GetString(r, "Nombre"),
        RUC                   = GetString(r, "RUC"),
        RazonSocial           = GetString(r, "RazonSocial"),
        NombreComercial       = GetString(r, "NombreComercial"),
        Direccion             = GetString(r, "Direccion"),
        Telefono              = GetString(r, "Telefono"),
        CodigoEstablecimiento = GetString(r, "CodigoEstablecimiento"),
        PuntoEmision          = GetString(r, "PuntoEmision"),
        TipoAmbiente          = GetInt(r, "TipoAmbiente"),
        TipoEmision           = GetInt(r, "TipoEmision"),
        CertificadoP12Base64  = GetString(r, "CertificadoP12Base64"),
        ClaveCertificado      = GetString(r, "ClaveCertificado"),
        BodegaPrincipalId     = r["BodegaPrincipalId"] == DBNull.Value ? null : GetInt(r, "BodegaPrincipalId"),
        BodegaPrincipalNombre = GetString(r, "BodegaPrincipalNombre"),
        TieneCertificado      = GetBool(r, "TieneCertificado"),
        EsPrincipal           = GetBool(r, "EsPrincipal"),
        Activo                = GetBool(r, "Activo")
    };
}
