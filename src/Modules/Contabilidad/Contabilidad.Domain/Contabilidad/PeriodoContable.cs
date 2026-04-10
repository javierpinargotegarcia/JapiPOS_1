namespace Contabilidad.Domain.Contabilidad;

/// <summary>Período contable mensual dentro de un ejercicio fiscal.</summary>
public class PeriodoContable
{
    public int       Id             { get; set; }
    public int       EjercicioId    { get; set; }
    public int       Anio           { get; set; }
    public int       Mes            { get; set; }
    public string    Descripcion    { get; set; } = string.Empty;
    /// <summary>ABIERTO | CERRADO</summary>
    public string    Estado         { get; set; } = "ABIERTO";
    public DateTime? FechaCierre    { get; set; }
    public string?   UsuarioCierre  { get; set; }

    public bool EstaAbierto  => Estado == "ABIERTO";
    public bool EstaCerrado  => Estado == "CERRADO";
}
