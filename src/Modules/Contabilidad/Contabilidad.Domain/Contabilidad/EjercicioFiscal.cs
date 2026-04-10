namespace Contabilidad.Domain.Contabilidad;

/// <summary>Ejercicio fiscal anual (año calendario en Ecuador).</summary>
public class EjercicioFiscal
{
    public int       Id             { get; set; }
    public int       Anio           { get; set; }
    public string    Descripcion    { get; set; } = string.Empty;
    /// <summary>ABIERTO | CERRADO</summary>
    public string    Estado         { get; set; } = "ABIERTO";
    public DateTime  FechaInicio    { get; set; }
    public DateTime  FechaFin       { get; set; }
    public DateTime? FechaCierre    { get; set; }
    public string?   UsuarioCierre  { get; set; }

    public bool EstaAbierto => Estado == "ABIERTO";
}
