namespace Compras.Domain.Compras;

public class DetalleDevolucionCompra
{
    public int     Id             { get; set; }
    public int     DevolucionId   { get; set; }
    public int     ProductoId     { get; set; }
    public string  ProductoNombre { get; set; } = string.Empty;
    public string  ProductoCodigo { get; set; } = string.Empty;
    public decimal Cantidad       { get; set; }
    public decimal CostoUnitario  { get; set; }
    public decimal Subtotal       { get; set; }
}
