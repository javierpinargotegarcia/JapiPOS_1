namespace Ventas.Domain.Ventas;

public class DetallePedido
{
    public int     Id                  { get; set; }
    public int     PedidoId            { get; set; }
    public int     ProductoId          { get; set; }
    public string  ProductoCodigo      { get; set; } = string.Empty;
    public string  ProductoNombre      { get; set; } = string.Empty;
    public decimal Cantidad            { get; set; }
    public decimal PrecioUnitario      { get; set; }
    public decimal PorcentajeImpuesto  { get; set; }
    public decimal ValorImpuesto       { get; set; }
    public decimal Subtotal            { get; set; }
    public decimal Total               { get; set; }
}
