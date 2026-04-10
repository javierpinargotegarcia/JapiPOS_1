namespace Pos.Web.Core.Impresion;

public interface IImpresionRepository
{
    // ── Plantillas ───────────────────────────────────────────────────────────
    Task<List<PlantillaImpresion>> GetPlantillasAsync(string? tipoDocumento = null, bool soloActivas = false);
    Task<PlantillaImpresion?>       GetPlantillaAsync(int id);
    Task<int>                        InsertPlantillaAsync(PlantillaImpresion p, string usuario);
    Task                             UpdatePlantillaAsync(PlantillaImpresion p, string usuario);
    Task                             DeletePlantillaAsync(int id);
    Task                             SetPredeterminadaAsync(int id, string tipoDocumento);

    // ── Tipos de Documento ───────────────────────────────────────────────────
    Task<List<TipoDocumentoImpresion>> GetTiposDocumentoAsync(bool soloActivos = true);

    // ── Configuración por Terminal ───────────────────────────────────────────
    Task<List<ConfigImpresionTerminal>> GetConfigsAsync(int? terminalId = null);
    Task                                 UpsertConfigAsync(ConfigImpresionTerminal c);
    Task                                 DeleteConfigAsync(int id);

    /// <summary>
    /// Devuelve la plantilla efectiva para el tipo de documento y terminal indicado.
    /// Si no hay config específica de terminal, usa la global (TerminalId = NULL).
    /// </summary>
    Task<PlantillaImpresion?> GetPlantillaEfectivaAsync(string tipoDocumento, int? terminalId);
}
