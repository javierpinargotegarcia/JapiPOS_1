using Shared.Domain.Common;
using Inventario.Application.Interfaces;
using Inventario.Domain.Inventario;

namespace Inventario.Application.Services;

public class SecuenciaDocumentoService : ServiceBase
{
    private readonly ISecuenciaDocumentoRepository _repo;

    public SecuenciaDocumentoService(ISecuenciaDocumentoRepository repo) => _repo = repo;

    public async Task<ServiceResult<List<SecuenciaDocumento>>> GetAllAsync()
        => await ExecuteAsync(() => _repo.GetAllAsync());

    public async Task<ServiceResult> ActualizarAsync(SecuenciaDocumento secuencia)
    {
        return await ExecuteAsync(async () =>
        {
            if (string.IsNullOrWhiteSpace(secuencia.Prefijo))
                throw new InvalidOperationException("El prefijo es obligatorio.");
            if (secuencia.Longitud < 1 || secuencia.Longitud > 10)
                throw new InvalidOperationException("La longitud debe estar entre 1 y 10.");
            if (secuencia.ValorActual < 0)
                throw new InvalidOperationException("El valor actual no puede ser negativo.");

            secuencia.Prefijo = secuencia.Prefijo.Trim().ToUpperInvariant();
            await _repo.ActualizarAsync(secuencia);
        });
    }
}
