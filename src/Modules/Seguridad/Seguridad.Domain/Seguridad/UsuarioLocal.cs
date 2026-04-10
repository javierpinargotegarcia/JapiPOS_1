namespace Seguridad.Domain.Seguridad;

/// <summary>
/// Configuración local de un usuario: sucursal, bodega y terminal asignadas.
/// NULL en SucursalId / BodegaId / TerminalId = sin restricción ("todas").
/// </summary>
public class UsuarioLocal
{
    public int     UsuarioId      { get; set; }
    public string  UsuarioNombre  { get; set; } = string.Empty;
    public string  NombreCompleto { get; set; } = string.Empty;
    public string  RolNombre      { get; set; } = string.Empty;

    public int?    SucursalId     { get; set; }
    public string  SucursalNombre { get; set; } = "Todas";

    public int?    BodegaId       { get; set; }
    public string  BodegaNombre   { get; set; } = "Todas";

    public int?    TerminalId     { get; set; }
    public string  TerminalNombre { get; set; } = "Todas";

    /// <summary>true si tiene sucursal asignada (no "todas").</summary>
    public bool TieneSucursalFija => SucursalId.HasValue;

    /// <summary>true si tiene bodega asignada (no "todas").</summary>
    public bool TieneBodegaFija   => BodegaId.HasValue;

    /// <summary>true si tiene terminal asignada (no "todas").</summary>
    public bool TieneTerminalFija => TerminalId.HasValue;
}
