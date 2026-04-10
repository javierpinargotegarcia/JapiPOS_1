namespace Inventario.Domain.Inventario;

public class SecuenciaDocumento
{
    public int      Id                { get; set; }
    public string   TipoDocumento     { get; set; } = string.Empty;
    public string   Descripcion       { get; set; } = string.Empty;
    public string   Prefijo           { get; set; } = string.Empty;
    public int      Longitud          { get; set; } = 6;
    public int      ValorActual       { get; set; }
    public bool     Activo            { get; set; } = true;
    public DateTime FechaModificacion { get; set; }

    /// <summary>Número que se generará en el próximo movimiento.</summary>
    public string ProximoNumero => Prefijo + "-" + (ValorActual + 1).ToString().PadLeft(Longitud, '0');

    /// <summary>Último número generado, o "—" si aún no se ha generado ninguno.</summary>
    public string UltimoNumero => ValorActual == 0
        ? "—"
        : Prefijo + "-" + ValorActual.ToString().PadLeft(Longitud, '0');
}
