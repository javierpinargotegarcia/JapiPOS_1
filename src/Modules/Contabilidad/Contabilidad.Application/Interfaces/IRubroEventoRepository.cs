using Contabilidad.Domain.Contabilidad;

namespace Contabilidad.Application.Interfaces;

public interface IRubroEventoRepository
{
    Task<List<RubroEvento>> GetAllAsync();
    Task SaveAsync(RubroEvento ev);
}
