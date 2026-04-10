using Shared.Domain.Common;

namespace Inventario.Domain.Inventario;

public class Transferencia : EntityBase
{
    public string  Numero              { get; set; } = "";
    public int     BodegaOrigenId      { get; set; }
    public string  BodegaOrigenNombre  { get; set; } = "";
    public int     BodegaDestinoId     { get; set; }
    public string  BodegaDestinoNombre { get; set; } = "";
    public string? Observacion         { get; set; }
    public int     UsuarioId           { get; set; }
    public string  UsuarioNombre       { get; set; } = "";
    public int     TotalProductos      { get; set; }
    public List<DetalleTransferencia> Detalle { get; set; } = new();
}

public class DetalleTransferencia
{
    public int     ProductoId        { get; set; }
    public string  ProductoCodigo    { get; set; } = "";
    public string  ProductoNombre    { get; set; } = "";
    public string  UnidadAbreviatura { get; set; } = "";
    public decimal Cantidad          { get; set; }
    public decimal StockActual       { get; set; }
}
