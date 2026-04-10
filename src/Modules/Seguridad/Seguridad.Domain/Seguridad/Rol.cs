using Shared.Domain.Common;

namespace Seguridad.Domain.Seguridad;

/// <summary>
/// Rol del sistema (Administrador, Cajero, Supervisor, etc.)
/// DECISIÓN: Los roles no son hardcodeados — viven en BD y pueden
/// crearse dinámicamente sin recompilar la aplicación.
/// </summary>
public class Rol : EntityBase
{
    public string Nombre { get; set; } = string.Empty;
    public string Descripcion { get; set; } = string.Empty;

    /// <summary>
    /// Rol de sistema: no puede eliminarse ni modificarse su nombre.
    /// Protege los roles críticos como "Administrador".
    /// </summary>
    public bool EsRolSistema  { get; set; } = false;
    public int  TotalUsuarios { get; set; } = 0;
}
