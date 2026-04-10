namespace Ventas.Domain.Ventas;

public class TopProductoVenta
{
    public int     ProductoId      { get; set; }
    public string  ProductoCodigo  { get; set; } = string.Empty;
    public string  ProductoNombre  { get; set; } = string.Empty;
    public decimal TotalCantidad   { get; set; }
    public decimal TotalVendido    { get; set; }
    public decimal UtilidadBruta   { get; set; }
    public int     NumFacturas     { get; set; }
}
