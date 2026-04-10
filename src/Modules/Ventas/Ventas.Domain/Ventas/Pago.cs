namespace Ventas.Domain.Ventas;

/// <summary>
/// Representa un pago parcial (multi-pago futuro).
/// </summary>
public class Pago
{
    public int     Id         { get; set; }
    public int     FacturaId  { get; set; }
    public string  FormaPago  { get; set; } = "EFECTIVO";
    public decimal Monto      { get; set; }
}
