using System.Data;
using Microsoft.Data.SqlClient;
using Pos.Web.Core.Impresion;
using Shared.Infrastructure.Common;
using Shared.Infrastructure.Data;

namespace Pos.Web.Core.Impresion;

public class ImpresionRepository : RepositoryBase, IImpresionRepository
{
    public ImpresionRepository(IDbConnectionFactory connectionFactory) : base(connectionFactory) { }

    // ── Plantillas ───────────────────────────────────────────────────────────

    public Task<List<PlantillaImpresion>> GetPlantillasAsync(string? tipoDocumento = null, bool soloActivas = false)
    {
        var p = new[]
        {
            new SqlParameter("@TipoDocumento", (object?)tipoDocumento ?? DBNull.Value),
            new SqlParameter("@SoloActivas",   soloActivas),
        };
        return ExecuteReaderAsync("Impresion.sp_Plantilla_GetAll", MapPlantilla, p);
    }

    public Task<PlantillaImpresion?> GetPlantillaAsync(int id)
    {
        var p = new[] { new SqlParameter("@Id", id) };
        return ExecuteReaderSingleAsync("Impresion.sp_Plantilla_GetById", MapPlantilla, p);
    }

    public async Task<int> InsertPlantillaAsync(PlantillaImpresion pl, string usuario)
    {
        var p = new[]
        {
            new SqlParameter("@Nombre",           pl.Nombre),
            new SqlParameter("@TipoDocumento",    pl.TipoDocumento),
            new SqlParameter("@TipoImpresora",    pl.TipoImpresora),
            new SqlParameter("@TamanoPapelMm",    pl.TamanoPapelMm),
            new SqlParameter("@ContenidoHtml",    pl.ContenidoHtml),
            new SqlParameter("@EsPredeterminada", pl.EsPredeterminada),
            new SqlParameter("@IncluirLogo",      pl.IncluirLogo),
            new SqlParameter("@OrientacionH",     pl.OrientacionH),
            new SqlParameter("@CreadoPor",        usuario),
        };
        return await ExecuteScalarAsync<int>("Impresion.sp_Plantilla_Insert", p);
    }

    public Task UpdatePlantillaAsync(PlantillaImpresion pl, string usuario)
    {
        var p = new[]
        {
            new SqlParameter("@Id",               pl.Id),
            new SqlParameter("@Nombre",           pl.Nombre),
            new SqlParameter("@TipoDocumento",    pl.TipoDocumento),
            new SqlParameter("@TipoImpresora",    pl.TipoImpresora),
            new SqlParameter("@TamanoPapelMm",    pl.TamanoPapelMm),
            new SqlParameter("@ContenidoHtml",    pl.ContenidoHtml),
            new SqlParameter("@EsPredeterminada", pl.EsPredeterminada),
            new SqlParameter("@IncluirLogo",      pl.IncluirLogo),
            new SqlParameter("@OrientacionH",     pl.OrientacionH),
            new SqlParameter("@Activo",           pl.Activo),
            new SqlParameter("@ModificadoPor",    usuario),
        };
        return ExecuteNonQueryAsync("Impresion.sp_Plantilla_Update", p);
    }

    public Task DeletePlantillaAsync(int id)
    {
        var p = new[] { new SqlParameter("@Id", id) };
        return ExecuteNonQueryAsync("Impresion.sp_Plantilla_Delete", p);
    }

    public Task SetPredeterminadaAsync(int id, string tipoDocumento)
    {
        var p = new[]
        {
            new SqlParameter("@Id",            id),
            new SqlParameter("@TipoDocumento", tipoDocumento),
        };
        return ExecuteNonQueryAsync("Impresion.sp_Plantilla_SetPredeterminada", p);
    }

    // ── Tipos de Documento ───────────────────────────────────────────────────

    public Task<List<TipoDocumentoImpresion>> GetTiposDocumentoAsync(bool soloActivos = true)
    {
        var p = new[] { new SqlParameter("@SoloActivos", soloActivos) };
        return ExecuteReaderAsync("Impresion.sp_TipoDocumento_GetAll", MapTipoDoc, p);
    }

    // ── Configuración por Terminal ───────────────────────────────────────────

    public Task<List<ConfigImpresionTerminal>> GetConfigsAsync(int? terminalId = null)
    {
        var p = new[] { new SqlParameter("@TerminalId", (object?)terminalId ?? DBNull.Value) };
        return ExecuteReaderAsync("Impresion.sp_ConfigTerminal_GetAll", MapConfig, p);
    }

    public Task UpsertConfigAsync(ConfigImpresionTerminal c)
    {
        var p = new[]
        {
            new SqlParameter("@TerminalId",    (object?)c.TerminalId ?? DBNull.Value),
            new SqlParameter("@TipoDocumento", c.TipoDocumento),
            new SqlParameter("@PlantillaId",   c.PlantillaId),
            new SqlParameter("@ImprimirAuto",  c.ImprimirAuto),
            new SqlParameter("@Copias",        c.Copias),
        };
        return ExecuteNonQueryAsync("Impresion.sp_ConfigTerminal_Upsert", p);
    }

    public Task DeleteConfigAsync(int id)
    {
        var p = new[] { new SqlParameter("@Id", id) };
        return ExecuteNonQueryAsync("Impresion.sp_ConfigTerminal_Delete", p);
    }

    public Task<PlantillaImpresion?> GetPlantillaEfectivaAsync(string tipoDocumento, int? terminalId)
    {
        var p = new[]
        {
            new SqlParameter("@TipoDocumento", tipoDocumento),
            new SqlParameter("@TerminalId",    (object?)terminalId ?? DBNull.Value),
        };
        return ExecuteReaderSingleAsync("Impresion.sp_ConfigTerminal_GetEfectiva", MapPlantilla, p);
    }

    // ── Mappers ──────────────────────────────────────────────────────────────

    private static PlantillaImpresion MapPlantilla(IDataReader rd) => new()
    {
        Id                = (int)rd["Id"],
        Nombre            = (string)rd["Nombre"],
        TipoDocumento     = (string)rd["TipoDocumento"],
        TipoDocumentoDesc = rd["TipoDocumentoDesc"] as string ?? "",
        TipoImpresora     = (string)rd["TipoImpresora"],
        TamanoPapelMm     = (int)rd["TamanoPapelMm"],
        ContenidoHtml     = rd["ContenidoHtml"] as string ?? "",
        EsPredeterminada  = (bool)rd["EsPredeterminada"],
        IncluirLogo       = (bool)rd["IncluirLogo"],
        OrientacionH      = (bool)rd["OrientacionH"],
        Activo            = (bool)rd["Activo"],
        FechaCreacion     = (DateTime)rd["FechaCreacion"],
        FechaModificacion = rd["FechaModificacion"] as DateTime?,
        CreadoPor         = rd["CreadoPor"] as string,
    };

    private static TipoDocumentoImpresion MapTipoDoc(IDataReader rd) => new()
    {
        Codigo      = (string)rd["Codigo"],
        Descripcion = (string)rd["Descripcion"],
        Variables   = rd["Variables"] as string,
        Activo      = (bool)rd["Activo"],
    };

    private static ConfigImpresionTerminal MapConfig(IDataReader rd) => new()
    {
        Id                = (int)rd["Id"],
        TerminalId        = rd["TerminalId"] as int?,
        TerminalNombre    = rd["TerminalNombre"] as string,
        TipoDocumento     = (string)rd["TipoDocumento"],
        TipoDocumentoDesc = rd["TipoDocumentoDesc"] as string ?? "",
        PlantillaId       = (int)rd["PlantillaId"],
        PlantillaNombre   = rd["PlantillaNombre"] as string,
        TipoImpresora     = rd["TipoImpresora"] as string,
        ImprimirAuto      = (bool)rd["ImprimirAuto"],
        Copias            = (byte)rd["Copias"],
    };
}
