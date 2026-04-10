using Shared.Domain.Common;
using Contabilidad.Application.Interfaces;
using Contabilidad.Domain.Contabilidad;

namespace Contabilidad.Application.Services;

public class RubroEventoService : ServiceBase
{
    private readonly IRubroEventoRepository _repo;
    public RubroEventoService(IRubroEventoRepository repo) => _repo = repo;

    public Task<ServiceResult<List<RubroEvento>>> GetAllAsync()
        => ExecuteAsync(() => _repo.GetAllAsync());

    public Task<ServiceResult> SaveAsync(RubroEvento ev)
        => ExecuteAsync(() => _repo.SaveAsync(ev));
}
