using Contabilidad.Domain.Contabilidad;

namespace Contabilidad.Application.Interfaces;

public interface IRubroRepository
{
    Task<List<Rubro>>        GetAllAsync(bool? activo = null);
    Task<Rubro?>             GetByIdAsync(int id);
    Task<int>                InsertAsync(Rubro r);
    Task                     UpdateAsync(Rubro r);
    Task                     DeleteAsync(int id);

    Task<List<RubroDetalle>> GetDetalleAsync(int rubroId);
    Task                     DeleteDetalleByRubroAsync(int rubroId);
    Task<int>                InsertDetalleAsync(RubroDetalle d);
}
