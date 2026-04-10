namespace Ventas.Domain.Ventas;

public class MovimientoCaja
{
    public int      Id            { get; set; }
    public int      SesionCajaId  { get; set; }
    /// <summary>VENTA | INGRESO | EGRESO</summary>
    public string   Tipo          { get; set; } = "VENTA";
    /// <summary>EFECTIVO | TARJETA | TRANSFERENCIA</summary>
    public string   FormaPago     { get; set; } = "EFECTIVO";
    public decimal  Monto         { get; set; }
    public string   Concepto      { get; set; } = string.Empty;
    public int?     FacturaId     { get; set; }
    public string?  FacturaNumero { get; set; }
    public int      UsuarioId     { get; set; }
    public DateTime FechaCreacion { get; set; }
}
