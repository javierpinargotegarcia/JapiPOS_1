namespace Contabilidad.Domain.Contabilidad;

/// <summary>Cuenta contable predeterminada para un parámetro del sistema.</summary>
public class CuentaPredeterminada
{
    public int     Id           { get; set; }
    public string  Clave        { get; set; } = string.Empty;
    public string  Descripcion  { get; set; } = string.Empty;
    public int?    CuentaId     { get; set; }
    public string? CuentaCodigo { get; set; }
    public string? CuentaNombre { get; set; }
    public bool    Activo       { get; set; } = true;
}
