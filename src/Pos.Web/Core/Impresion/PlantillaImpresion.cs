namespace Pos.Web.Core.Impresion;

public class PlantillaImpresion
{
    public int      Id                { get; set; }
    public string   Nombre            { get; set; } = "";
    /// <summary>Clave del TipoDocumento: FACTURA, CIERRE_CAJA, etc.</summary>
    public string   TipoDocumento     { get; set; } = "";
    public string   TipoDocumentoDesc { get; set; } = "";
    /// <summary>POS_80MM | POS_58MM | A4 | A5</summary>
    public string   TipoImpresora     { get; set; } = "POS_80MM";
    /// <summary>Ancho de papel en mm: 80, 58, 210, 148</summary>
    public int      TamanoPapelMm     { get; set; } = 80;
    /// <summary>Plantilla HTML con variables {{NombreVariable}}</summary>
    public string   ContenidoHtml     { get; set; } = "";
    public bool     EsPredeterminada  { get; set; }
    public bool     IncluirLogo       { get; set; } = true;
    /// <summary>false = vertical (portrait), true = horizontal (landscape)</summary>
    public bool     OrientacionH      { get; set; }
    public bool     Activo            { get; set; } = true;
    public DateTime FechaCreacion     { get; set; }
    public DateTime? FechaModificacion { get; set; }
    public string?  CreadoPor         { get; set; }

    // ── Helper: etiqueta de tipo de impresora
    public static string EtiquetaTipoImpresora(string tipo) => tipo switch
    {
        "POS_80MM" => "🖨 POS Térmica 80 mm",
        "POS_58MM" => "🖨 POS Térmica 58 mm",
        "A4"       => "📄 Hoja A4",
        "A5"       => "📄 Hoja A5",
        _          => tipo
    };
}
