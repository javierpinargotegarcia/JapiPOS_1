using Seguridad.Domain.Seguridad;

namespace Seguridad.Application.Interfaces;

/// <summary>
/// Contrato para persistir y consultar registros de auditoría.
/// </summary>
public interface IAuditoriaRepository
{
    /// <summary>Registra una acción en Sistema.AuditoriaAccion (fire-and-forget seguro).</summary>
    Task RegistrarAsync(
        int    usuarioId,
        string nombreUsuario,
        string modulo,
        string tipoAccion,
        string descripcion,
        int?   documentoId     = null,
        string? entidadNombre  = null,
        string? datosAdicionales = null,
        string? ip             = null);

    /// <summary>
    /// Consulta el informe de auditoría con paginación.
    /// Devuelve (total, página).
    /// </summary>
    Task<(int Total, List<AuditoriaAccion> Items)> GetInformeAsync(
        DateTime desde,
        DateTime hasta,
        int?    usuarioId    = null,
        string? modulo       = null,
        string? tipoAccion   = null,
        int     pageSize     = 200,
        int     pageNumber   = 1);

    /// <summary>Resumen de actividad por usuario para el período indicado.</summary>
    Task<List<ResumenActividadUsuario>> GetResumenUsuarioAsync(DateTime desde, DateTime hasta);
}
