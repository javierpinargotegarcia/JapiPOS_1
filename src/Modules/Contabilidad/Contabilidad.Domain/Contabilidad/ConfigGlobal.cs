namespace Contabilidad.Domain.Contabilidad;

/// <summary>Configuración global del contribuyente — registro único (singleton).</summary>
public class ConfigGlobal
{
    public int     Id                    { get; set; } = 1;
    // Datos SRI Ecuador
    public string  RUC                   { get; set; } = string.Empty;
    public string  RazonSocial           { get; set; } = string.Empty;
    public string? NombreComercial       { get; set; }
    /// <summary>GENERAL | RIMPE_EMPRENDEDOR | RIMPE_POPULAR</summary>
    public string  Regimen               { get; set; } = "GENERAL";
    /// <summary>PERSONA_NATURAL | SOCIEDAD</summary>
    public string  TipoContribuyente     { get; set; } = "SOCIEDAD";
    public bool    ObligadoContabilidad  { get; set; } = true;
    public bool    AgenteRetencion       { get; set; } = false;
    public string? NumeroResolAgente     { get; set; }
    // Ejercicio activo
    public int     EjercicioActivo       { get; set; } = 2026;
    // Moneda
    public string  MonedaCodigo          { get; set; } = "USD";
    public int     DecimalesPrecio       { get; set; } = 4;
    public int     DecimalesTotal        { get; set; } = 2;
    // Auditoría
    public DateTime? FechaModificacion   { get; set; }
    public string?   UsuarioModificacion { get; set; }
}
