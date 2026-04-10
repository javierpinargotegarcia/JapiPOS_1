using Seguridad.Domain.Seguridad;

namespace Seguridad.Application.Interfaces;

/// <summary>
/// Contrato del repositorio de Usuario.
/// DECISIÓN: Las interfaces de repositorio viven en Application (no en Infrastructure)
/// para que Application no dependa de Infrastructure — esto es la Regla de Dependencia
/// de Clean Architecture: las capas internas no conocen las externas.
/// </summary>
public interface IUsuarioRepository
{
    Task<Usuario?> GetByCredencialesAsync(string nombreUsuario, string passwordHash);
    Task<List<Usuario>> GetAllAsync();
    Task<Usuario?> GetByIdAsync(int id);
    Task<int> InsertAsync(Usuario usuario);
    Task UpdateAsync(Usuario usuario);
    Task DeleteAsync(int id);
    Task UpdateUltimoAccesoAsync(int usuarioId);
    Task UpdatePasswordAsync(int id, string hash, string salt, bool requiereCambio);
}
