namespace Pos.Web.Core.Impresion;

public class ConfigImpresionTerminal
{
    public int     Id                { get; set; }
    /// <summary>null = configuración global (fallback)</summary>
    public int?    TerminalId        { get; set; }
    public string? TerminalNombre    { get; set; }
    public string  TipoDocumento     { get; set; } = "";
    public string  TipoDocumentoDesc { get; set; } = "";
    public int     PlantillaId       { get; set; }
    public string? PlantillaNombre   { get; set; }
    public string? TipoImpresora     { get; set; }
    /// <summary>true = imprimir automáticamente sin diálogo al confirmar el documento</summary>
    public bool    ImprimirAuto      { get; set; }
    public byte    Copias            { get; set; } = 1;

    public string TerminalLabel =>
        TerminalId == null ? "🌐 Global (defecto)" : $"Terminal {TerminalId} — {TerminalNombre}";
}
