namespace Shared.Domain.Common;

/// <summary>
/// Clase base para todas las entidades del sistema.
/// DECISIÓN: Centralizar Id, fechas de auditoría y estado activo
/// aquí evita duplicar esas propiedades en cada entidad y garantiza
/// consistencia en toda la base de datos.
/// </summary>
public abstract class EntityBase
{
    /// <summary>Clave primaria de la entidad.</summary>
    public int Id { get; set; }

    /// <summary>Fecha en que se creó el registro.</summary>
    public DateTime FechaCreacion { get; set; } = DateTime.Now;

    /// <summary>Fecha de última modificación.</summary>
    public DateTime? FechaModificacion { get; set; }

    /// <summary>
    /// Soft-delete: nunca borramos físicamente.
    /// Permite recuperar datos y mantener integridad referencial.
    /// </summary>
    public bool Activo { get; set; } = true;
}
