using Shared.Domain.Common;

namespace Ventas.Domain.Ventas;

public class DevolucionVenta : EntityBase
{
    public string  NumeroDevolucion       { get; set; } = string.Empty;
    public int     FacturaId              { get; set; }
    public string  FacturaNumero          { get; set; } = string.Empty;
    public int     ClienteId              { get; set; }
    public string  ClienteNombre          { get; set; } = string.Empty;
    public string  ClienteIdentificacion  { get; set; } = string.Empty;
    public int     BodegaId              { get; set; }
    public string  BodegaNombre          { get; set; } = string.Empty;
    public DateTime FechaDevolucion      { get; set; } = DateTime.Now;
    public string  Motivo                { get; set; } = string.Empty;
    public decimal Total                 { get; set; }
    /// <summary>PROCESADA | ANULADA</summary>
    public string  Estado                { get; set; } = "PROCESADA";
    public int     UsuarioId             { get; set; }
    public string  UsuarioNombre         { get; set; } = string.Empty;

    public List<DetalleDevolucionVenta> Detalle { get; set; } = new();
}
