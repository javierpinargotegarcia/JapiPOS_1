using Shared.Domain.Common;

namespace Contabilidad.Domain.Contabilidad;

public class Asiento : EntityBase
{
    public string   TipoEvento       { get; set; } = string.Empty;
    public int      DocumentoId      { get; set; }
    public string   NumeroDocumento  { get; set; } = string.Empty;
    public int      RubroId          { get; set; }
    public string   RubroCodigo      { get; set; } = string.Empty;
    public string   RubroNombre      { get; set; } = string.Empty;
    public DateTime Fecha            { get; set; }
    public decimal  Subtotal         { get; set; }
    public decimal  TotalIVA         { get; set; }
    public decimal  Total            { get; set; }
    public decimal  CostoTotal       { get; set; }
    public string   Estado           { get; set; } = "ACTIVO";
    public int?     UsuarioId        { get; set; }

    public List<AsientoDetalle> Detalle { get; set; } = new();
}
