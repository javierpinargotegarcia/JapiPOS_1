using Shared.Domain.Common;

namespace Seguridad.Domain.Seguridad;

/// <summary>
/// Permiso granular sobre una pantalla específica del sistema.
/// DECISIÓN: El permiso ahora es por pantalla (MenuId), no por módulo,
/// permitiendo control fino sobre cada vista. ModuloCodigo se usa sólo
/// para agrupar visualmente en la UI de administración.
/// </summary>
public class Permiso : EntityBase
{
    public int RolId { get; set; }

    /// <summary>FK a Seguridad.Menu — identifica la pantalla exacta.</summary>
    public int MenuId { get; set; }

    /// <summary>Título de la pantalla (viene del JOIN con Menu). Sólo lectura/display.</summary>
    public string PantallaTitulo { get; set; } = string.Empty;

    /// <summary>Código del módulo padre (ej: "INVENTARIO"). Usado para agrupar en la UI.</summary>
    public string ModuloCodigo { get; set; } = string.Empty;

    /// <summary>Puede ver registros.</summary>
    public bool PuedeLeer { get; set; } = false;

    /// <summary>Puede crear nuevos registros.</summary>
    public bool PuedeCrear { get; set; } = false;

    /// <summary>Puede modificar registros existentes.</summary>
    public bool PuedeEditar { get; set; } = false;

    /// <summary>Puede eliminar (soft-delete) registros.</summary>
    public bool PuedeEliminar { get; set; } = false;

    /// <summary>Puede exportar datos a Excel/PDF.</summary>
    public bool PuedeExportar { get; set; } = false;
}
