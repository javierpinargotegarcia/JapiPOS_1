using Seguridad.Domain.Seguridad;

namespace Seguridad.Application.Interfaces;

public interface IRolRepository
{
    Task<List<Rol>> GetAllAsync();
    Task<int>       InsertAsync(Rol rol);
    Task            UpdateAsync(Rol rol);
    Task            DeleteAsync(int id);
}
