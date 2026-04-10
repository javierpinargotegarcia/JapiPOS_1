using Shared.Domain.Common;

namespace Ventas.Domain.Ventas;

public class Pedido : EntityBase
{
    public string  Numero          { get; set; } = string.Empty;
    /// <summary>PENDIENTE | APROBADO | DESPACHADO | FACTURADO | ANULADO</summary>
    public string  Estado          { get; set; } = "PENDIENTE";

    public int     ClienteId       { get; set; }
    public string  ClienteNombre   { get; set; } = string.Empty;

    public int     BodegaId        { get; set; }
    public string  BodegaNombre    { get; set; } = string.Empty;

    public string? Observacion     { get; set; }

    public decimal Subtotal        { get; set; }
    public decimal TotalImpuesto   { get; set; }
    public decimal Total           { get; set; }

    public int?    FacturaId       { get; set; }
    public string? FacturaNumero   { get; set; }

    public int     UsuarioId       { get; set; }
    public string  UsuarioNombre   { get; set; } = string.Empty;

    public DateTime? FechaEntrega  { get; set; }

    public List<DetallePedido> Detalle { get; set; } = new();
}
