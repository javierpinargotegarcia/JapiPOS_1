namespace Contabilidad.Domain.Contabilidad;

public class RubroDetalle
{
    public int    Id           { get; set; }
    public int    RubroId      { get; set; }
    public int    CuentaId     { get; set; }
    public string CuentaCodigo { get; set; } = string.Empty;
    public string CuentaNombre { get; set; } = string.Empty;

    /// <summary>DEBE | HABER</summary>
    public string Lado        { get; set; } = "DEBE";

    /// <summary>TOTAL | SUBTOTAL | IVA | COSTO | VARIABLE</summary>
    public string OrigenValor { get; set; } = "TOTAL";

    public int Orden { get; set; }
}
