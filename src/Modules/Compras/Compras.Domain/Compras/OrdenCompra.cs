using Shared.Domain.Common;

namespace Compras.Domain.Compras;

public class OrdenCompra : EntityBase
{
    public string   Numero         { get; set; } = string.Empty;
    public string   Estado         { get; set; } = "PENDIENTE";  // PENDIENTE | RECIBIDA | ANULADA

    public int      ProveedorId    { get; set; }
    public string   ProveedorNombre { get; set; } = string.Empty;

    public string?  NumeroFactura  { get; set; }

    public int      BodegaId       { get; set; }
    public string   BodegaNombre   { get; set; } = string.Empty;

    public string   Observacion    { get; set; } = string.Empty;

    public int      UsuarioId      { get; set; }
    public string   UsuarioNombre  { get; set; } = string.Empty;

    public DateTime? FechaRecepcion { get; set; }

    public decimal  TotalImporte   { get; set; }

    public List<DetalleOrdenCompra> Detalle { get; set; } = new();
}
