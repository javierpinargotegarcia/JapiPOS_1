namespace Ventas.Domain.Ventas;

public class DetalleFactura
{
    public int     Id                   { get; set; }
    public int     FacturaId            { get; set; }
    public int     ProductoId           { get; set; }
    public string  ProductoCodigo       { get; set; } = string.Empty;
    public string  ProductoNombre       { get; set; } = string.Empty;
    public decimal Cantidad             { get; set; }
    public decimal PrecioUnitario       { get; set; }
    public decimal CostoUnitario        { get; set; }
    public decimal PorcentajeDescuento  { get; set; }
    public decimal ValorDescuento       { get; set; }
    public decimal PorcentajeImpuesto   { get; set; }
    public decimal ValorImpuesto        { get; set; }
    public decimal Subtotal             { get; set; }
    public decimal Total                { get; set; }

    /// <summary>Utilidad bruta estimada por línea.</summary>
    public decimal UtilidadBruta => (PrecioUnitario - CostoUnitario) * Cantidad;
}
