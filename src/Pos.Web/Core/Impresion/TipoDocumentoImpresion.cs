namespace Pos.Web.Core.Impresion;

public class TipoDocumentoImpresion
{
    public string  Codigo      { get; set; } = "";
    public string  Descripcion { get; set; } = "";
    /// <summary>JSON array de nombres de variable disponibles, ej: ["Numero","Fecha"]</summary>
    public string? Variables   { get; set; }
    public bool    Activo      { get; set; } = true;
}
