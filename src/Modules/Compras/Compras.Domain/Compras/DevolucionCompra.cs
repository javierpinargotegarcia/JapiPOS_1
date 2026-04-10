using Shared.Domain.Common;

namespace Compras.Domain.Compras;

public class DevolucionCompra : EntityBase
{
    public string  NumeroDevolucion  { get; set; } = string.Empty;
    public int     OrdenCompraId     { get; set; }
    public string  OrdenCompraNumero { get; set; } = string.Empty;
    public int     ProveedorId       { get; set; }
    public string  ProveedorNombre   { get; set; } = string.Empty;
    public int     BodegaId          { get; set; }
    public string  BodegaNombre      { get; set; } = string.Empty;
    public DateTime FechaDevolucion  { get; set; } = DateTime.Now;
    public string  Motivo            { get; set; } = string.Empty;
    public decimal Total             { get; set; }
    /// <summary>PROCESADA | ANULADA</summary>
    public string  Estado            { get; set; } = "PROCESADA";
    public int     UsuarioId         { get; set; }
    public string  UsuarioNombre     { get; set; } = string.Empty;

    public List<DetalleDevolucionCompra> Detalle { get; set; } = new();
}
