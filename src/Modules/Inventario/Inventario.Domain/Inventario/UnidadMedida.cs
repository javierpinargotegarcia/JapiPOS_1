namespace Inventario.Domain.Inventario;

/// <summary>Unidad de medida para los productos (Unidad, Kg, Litro, etc.).</summary>
public class UnidadMedida
{
    public int    Id          { get; set; }
    public string Nombre      { get; set; } = string.Empty;
    public string  Abreviatura  { get; set; } = string.Empty;
    public decimal Equivalencia { get; set; } = 1;   // Cuántas unidades base equivale (ej: Caja=12)
    public bool    Activo       { get; set; } = true;
}
