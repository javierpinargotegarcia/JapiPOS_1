using Shared.Domain.Common;
using Ventas.Application.Interfaces;
using Ventas.Domain.Ventas;

namespace Ventas.Application.Services;

public class SucursalService : ServiceBase
{
    private readonly ISucursalRepository _repo;

    public SucursalService(ISucursalRepository repo) => _repo = repo;

    public async Task<ServiceResult<List<Sucursal>>> GetAllAsync()
        => await ExecuteAsync(() => _repo.GetAllAsync());

    public async Task<ServiceResult<int>> CrearAsync(
        string nombre, string ruc, string razonSocial, string nombreComercial,
        string direccion, string telefono, string codigoEstab, string puntoEmision,
        int tipoAmbiente, int tipoEmision, string? certificadoBase64, string? claveCertificado,
        int? bodegaPrincipalId, bool esPrincipal)
    {
        return await ExecuteAsync(async () =>
        {
            if (string.IsNullOrWhiteSpace(nombre))
                throw new InvalidOperationException("El nombre es requerido.");
            if (string.IsNullOrWhiteSpace(ruc) || ruc.Length != 13)
                throw new InvalidOperationException("El RUC debe tener 13 dígitos.");
            if (string.IsNullOrWhiteSpace(razonSocial))
                throw new InvalidOperationException("La razón social es requerida.");
            if (string.IsNullOrWhiteSpace(direccion))
                throw new InvalidOperationException("La dirección es requerida.");
            if (codigoEstab.Length != 3 || puntoEmision.Length != 3)
                throw new InvalidOperationException("El código de establecimiento y punto de emisión deben tener 3 dígitos.");

            var s = new Sucursal
            {
                Nombre                = nombre.Trim(),
                RUC                   = ruc.Trim(),
                RazonSocial           = razonSocial.Trim(),
                NombreComercial       = nombreComercial.Trim(),
                Direccion             = direccion.Trim(),
                Telefono              = telefono.Trim(),
                CodigoEstablecimiento = codigoEstab.Trim(),
                PuntoEmision          = puntoEmision.Trim(),
                TipoAmbiente          = tipoAmbiente,
                TipoEmision           = tipoEmision,
                CertificadoP12Base64  = certificadoBase64 ?? string.Empty,
                ClaveCertificado      = claveCertificado  ?? string.Empty,
                BodegaPrincipalId     = bodegaPrincipalId,
                EsPrincipal           = esPrincipal
            };
            return await _repo.InsertAsync(s);
        });
    }

    public async Task<ServiceResult> ActualizarAsync(
        int id, string nombre, string ruc, string razonSocial, string nombreComercial,
        string direccion, string telefono, string codigoEstab, string puntoEmision,
        int tipoAmbiente, int tipoEmision, string? certificadoBase64, string? claveCertificado,
        int? bodegaPrincipalId, bool esPrincipal, bool activo)
    {
        return await ExecuteAsync(async () =>
        {
            if (string.IsNullOrWhiteSpace(nombre))
                throw new InvalidOperationException("El nombre es requerido.");
            if (string.IsNullOrWhiteSpace(ruc) || ruc.Length != 13)
                throw new InvalidOperationException("El RUC debe tener 13 dígitos.");
            if (codigoEstab.Length != 3 || puntoEmision.Length != 3)
                throw new InvalidOperationException("El código de establecimiento y punto de emisión deben tener 3 dígitos.");

            var s = new Sucursal
            {
                Id                    = id,
                Nombre                = nombre.Trim(),
                RUC                   = ruc.Trim(),
                RazonSocial           = razonSocial.Trim(),
                NombreComercial       = nombreComercial.Trim(),
                Direccion             = direccion.Trim(),
                Telefono              = telefono.Trim(),
                CodigoEstablecimiento = codigoEstab.Trim(),
                PuntoEmision          = puntoEmision.Trim(),
                TipoAmbiente          = tipoAmbiente,
                TipoEmision           = tipoEmision,
                CertificadoP12Base64  = certificadoBase64 ?? string.Empty,
                ClaveCertificado      = claveCertificado  ?? string.Empty,
                BodegaPrincipalId     = bodegaPrincipalId,
                EsPrincipal           = esPrincipal,
                Activo                = activo
            };
            await _repo.UpdateAsync(s);
        });
    }

    public async Task<ServiceResult> EliminarAsync(int id)
        => await ExecuteAsync(() => _repo.DeleteAsync(id));
}
