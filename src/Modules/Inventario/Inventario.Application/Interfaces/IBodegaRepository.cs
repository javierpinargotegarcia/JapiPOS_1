using Inventario.Domain.Inventario;

namespace Inventario.Application.Interfaces;

public interface IBodegaRepository
{
    Task<List<Bodega>> GetAllAsync();
    Task<List<Bodega>> GetBySucursalAsync(int sucursalId);
    Task<Bodega?> GetByIdAsync(int id);
    Task<int> InsertAsync(Bodega bodega);
    Task UpdateAsync(Bodega bodega);
    Task DeleteAsync(int id);
}
