using Microsoft.Extensions.Logging;
using Seguridad.Application.Interfaces;
using Seguridad.Domain.Seguridad;
using Shared.Domain.Common;

namespace Seguridad.Application.Services;

/// <summary>
/// Servicio de auditoría: registra acciones de usuarios y expone el informe.
/// Integra Serilog (ILogger) + tabla SQL.
/// </summary>
public class AuditoriaService : ServiceBase
{
    private readonly IAuditoriaRepository _repo;
    private readonly ILogger<AuditoriaService> _logger;

    public AuditoriaService(IAuditoriaRepository repo, ILogger<AuditoriaService> logger)
    {
        _repo   = repo;
        _logger = logger;
    }

    /// <summary>
    /// Registra una acción en la tabla de auditoría Y en el log de Serilog.
    /// Es "fire and forget" — los errores de persistencia no deben detener el flujo principal.
    /// </summary>
    public void Registrar(
        int    usuarioId,
        string nombreUsuario,
        string modulo,
        string tipoAccion,
        string descripcion,
        int?   documentoId      = null,
        string? entidadNombre   = null,
        string? datosAdicionales= null,
        string? ip              = null)
    {
        // 1. Serilog — estructurado
        _logger.LogInformation(
            "[AUDITORIA] {Modulo}/{TipoAccion} — Usuario {UsuarioId} ({NombreUsuario}) — {Descripcion} — DocId:{DocumentoId} IP:{IP}",
            modulo, tipoAccion, usuarioId, nombreUsuario, descripcion, documentoId, ip);

        // 2. Persistencia en BD (no bloquea el hilo actual)
        _ = Task.Run(async () =>
        {
            try
            {
                await _repo.RegistrarAsync(
                    usuarioId, nombreUsuario, modulo, tipoAccion,
                    descripcion, documentoId, entidadNombre, datosAdicionales, ip);
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Error al persistir registro de auditoría en BD.");
            }
        });
    }

    /// <summary>Consulta el informe con filtros y paginación.</summary>
    public async Task<ServiceResult<(int Total, List<AuditoriaAccion> Items)>> GetInformeAsync(
        DateTime desde,
        DateTime hasta,
        int?    usuarioId  = null,
        string? modulo     = null,
        string? tipoAccion = null,
        int     pageSize   = 200,
        int     pageNumber = 1)
        => await ExecuteAsync(() => _repo.GetInformeAsync(
            desde, hasta, usuarioId, modulo, tipoAccion, pageSize, pageNumber));

    /// <summary>Resumen de actividad por usuario.</summary>
    public async Task<ServiceResult<List<ResumenActividadUsuario>>> GetResumenUsuarioAsync(
        DateTime desde, DateTime hasta)
        => await ExecuteAsync(() => _repo.GetResumenUsuarioAsync(desde, hasta));
}
