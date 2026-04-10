using Seguridad.Domain.Seguridad;

namespace Seguridad.Application.Interfaces;

public interface IUsuarioLocalRepository
{
    Task<List<UsuarioLocal>> GetAllAsync();
    Task<UsuarioLocal?>      GetByUsuarioAsync(int usuarioId);
    Task                     UpsertAsync(int usuarioId, int? sucursalId, int? bodegaId, int? terminalId);
    Task                     DeleteAsync(int usuarioId);
}
