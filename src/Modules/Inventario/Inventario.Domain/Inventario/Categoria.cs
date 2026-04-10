using Shared.Domain.Common;

namespace Inventario.Domain.Inventario;

/// <summary>Categoría de producto para clasificación y reportes.</summary>
public class Categoria : EntityBase
{
    public string Nombre      { get; set; } = string.Empty;
    public string Descripcion { get; set; } = string.Empty;
}
