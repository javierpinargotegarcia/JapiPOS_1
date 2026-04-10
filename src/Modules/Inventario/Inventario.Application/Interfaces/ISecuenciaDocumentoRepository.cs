using Inventario.Domain.Inventario;

namespace Inventario.Application.Interfaces;

public interface ISecuenciaDocumentoRepository
{
    Task<List<SecuenciaDocumento>> GetAllAsync();
    Task ActualizarAsync(SecuenciaDocumento secuencia);
}
