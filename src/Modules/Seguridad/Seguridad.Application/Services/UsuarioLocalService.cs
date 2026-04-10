using Shared.Domain.Common;
using Seguridad.Application.Interfaces;
using Seguridad.Domain.Seguridad;

namespace Seguridad.Application.Services;

public class UsuarioLocalService : ServiceBase
{
    private readonly IUsuarioLocalRepository _repo;

    public UsuarioLocalService(IUsuarioLocalRepository repo) => _repo = repo;

    public async Task<ServiceResult<List<UsuarioLocal>>> GetAllAsync()
        => await ExecuteAsync(() => _repo.GetAllAsync());

    public async Task<ServiceResult<UsuarioLocal?>> GetByUsuarioAsync(int usuarioId)
        => await ExecuteAsync(() => _repo.GetByUsuarioAsync(usuarioId));

    public async Task<ServiceResult> GuardarAsync(int usuarioId, int? sucursalId, int? bodegaId, int? terminalId)
        => await ExecuteAsync(() => _repo.UpsertAsync(usuarioId, sucursalId, bodegaId, terminalId));

    public async Task<ServiceResult> EliminarAsync(int usuarioId)
        => await ExecuteAsync(() => _repo.DeleteAsync(usuarioId));
}
