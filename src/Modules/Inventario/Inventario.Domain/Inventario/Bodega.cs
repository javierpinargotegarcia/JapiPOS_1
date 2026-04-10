using Shared.Domain.Common;

namespace Inventario.Domain.Inventario;

/// <summary>
/// Bodega o almacén físico donde se almacenan productos.
/// DECISIÓN: Soportamos multi-bodega desde el inicio para escalar
/// sin romper la arquitectura.
/// </summary>
public class Bodega : EntityBase
{
    public string Nombre            { get; set; } = string.Empty;
    public string Ubicacion         { get; set; } = string.Empty;
    public bool   EsBodegaPrincipal { get; set; } = false;

    /// <summary>Sucursal a la que pertenece esta bodega. NULL = bodega compartida/legado.</summary>
    public int?   SucursalId        { get; set; }
    public string SucursalNombre    { get; set; } = string.Empty;
}
