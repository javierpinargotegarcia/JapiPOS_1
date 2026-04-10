using Compras.Domain.Compras;

namespace Compras.Application.Interfaces;

public interface IProveedorRepository
{
    Task<List<Proveedor>> GetAllAsync();
    Task<Proveedor?>      GetByIdAsync(int id);
    Task<int>             InsertAsync(Proveedor proveedor);
    Task                  UpdateAsync(Proveedor proveedor);
    Task                  DeleteAsync(int id);
}
