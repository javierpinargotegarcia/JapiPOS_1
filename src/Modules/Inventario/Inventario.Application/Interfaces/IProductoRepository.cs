using Inventario.Domain.Inventario;

namespace Inventario.Application.Interfaces;

/// <summary>Contrato del repositorio de Producto.</summary>
public interface IProductoRepository
{
    Task<List<Producto>> GetAllAsync();
    Task<List<Producto>> SearchAsync(string termino);
    Task<Producto?> GetByIdAsync(int id);
    Task<Producto?> GetByCodigoAsync(string codigo);
    Task<int> InsertAsync(Producto producto);
    Task UpdateAsync(Producto producto);
    Task DeleteAsync(int id);
    Task<List<Producto>> GetProductosStockBajoAsync();
}
