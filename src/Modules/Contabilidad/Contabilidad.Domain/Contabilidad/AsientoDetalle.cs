namespace Contabilidad.Domain.Contabilidad;

public class AsientoDetalle
{
    public int     Id           { get; set; }
    public int     AsientoId    { get; set; }
    public int     CuentaId     { get; set; }
    public string  CuentaCodigo { get; set; } = string.Empty;
    public string  CuentaNombre { get; set; } = string.Empty;
    public string  Lado         { get; set; } = "DEBE";
    public decimal Monto        { get; set; }
}
