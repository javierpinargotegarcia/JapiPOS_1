using Ventas.Domain.Ventas;

namespace Ventas.Application.Interfaces;

public interface ISucursalRepository
{
    Task<List<Sucursal>> GetAllAsync();
    Task<Sucursal?>      GetByIdAsync(int id);
    Task<int>            InsertAsync(Sucursal s);
    Task                 UpdateAsync(Sucursal s);
    Task                 DeleteAsync(int id);
}
