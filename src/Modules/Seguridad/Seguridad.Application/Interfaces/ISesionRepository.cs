using Seguridad.Domain.Seguridad;

namespace Seguridad.Application.Interfaces;

public interface IConfigSesionRepository
{
    Task<List<ConfiguracionSesion>> GetAllAsync();
    Task<ConfiguracionSesion?> GetByRolAsync(int rolId);
    Task UpdateAsync(ConfiguracionSesion config, int modificadoPorId);
}

public interface ISesionActivaRepository
{
    Task<ResultadoCrearSesion> CrearAsync(Guid sessionId, int usuarioId, string nombreUsuario, int rolId, string? ip, string? userAgent);
    Task ActualizarActividad(Guid sessionId);
    Task CerrarAsync(Guid sessionId, string motivoFin = "LOGOUT");
    Task<List<SesionActiva>> GetActivasAsync();
    Task InvalidarAsync(Guid sessionId);
}
