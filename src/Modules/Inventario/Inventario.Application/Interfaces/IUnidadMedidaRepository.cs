using Inventario.Domain.Inventario;

namespace Inventario.Application.Interfaces;

public interface IUnidadMedidaRepository
{
    Task<List<UnidadMedida>> GetAllAsync();
    Task<UnidadMedida?> GetByIdAsync(int id);
    Task<int> InsertAsync(UnidadMedida unidad);
    Task UpdateAsync(UnidadMedida unidad);
    Task DeleteAsync(int id);
}
