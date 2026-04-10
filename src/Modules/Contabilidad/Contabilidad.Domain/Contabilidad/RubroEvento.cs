namespace Contabilidad.Domain.Contabilidad;

/// <summary>
/// Mapeo entre un tipo de evento (VENTA, COMPRA, DEV_VENTA, ...)
/// y el Rubro contable que se usará para generar el asiento automático.
/// </summary>
public class RubroEvento
{
    public string TipoEvento  { get; set; } = string.Empty;
    public string Descripcion { get; set; } = string.Empty;
    public int?   RubroId     { get; set; }
    public string RubroCodigo { get; set; } = string.Empty;
    public string RubroNombre { get; set; } = string.Empty;
    public bool   Activo      { get; set; } = true;
}
