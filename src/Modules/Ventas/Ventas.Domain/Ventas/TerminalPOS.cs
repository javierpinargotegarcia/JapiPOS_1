using Shared.Domain.Common;

namespace Ventas.Domain.Ventas;

public class TerminalPOS : EntityBase
{
    public string  Nombre         { get; set; } = string.Empty;
    public int     SucursalId     { get; set; }
    public string? SucursalNombre { get; set; }
    public int     BodegaId       { get; set; }
    public string? BodegaNombre   { get; set; }
    public string? Descripcion    { get; set; }
    /// <summary>Indica si la terminal está habilitada para operar.</summary>
    public bool    Activa         { get; set; } = true;
}
