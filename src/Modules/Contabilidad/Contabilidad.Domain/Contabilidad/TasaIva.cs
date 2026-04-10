namespace Contabilidad.Domain.Contabilidad;

/// <summary>Tasa de IVA vigente en Ecuador.</summary>
public class TasaIva
{
    public int      Id             { get; set; }
    /// <summary>IVA15 | IVA5 | IVA0 | NOOBJ | EXENTO</summary>
    public string   Codigo         { get; set; } = string.Empty;
    public string   Descripcion    { get; set; } = string.Empty;
    public decimal  Porcentaje     { get; set; }
    /// <summary>Código numérico del formulario SRI: 4=15%, 5=5%, 2=0%, 6=NoObj, 7=Exento</summary>
    public string   CodigoSRI      { get; set; } = string.Empty;
    public bool     Predeterminado { get; set; }
    public bool     Activo         { get; set; } = true;
    public DateTime FechaVigencia  { get; set; } = DateTime.Today;
}
