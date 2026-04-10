namespace Pos.Web.Core.Impresion;

/// <summary>
/// Servicio de renderizado de plantillas de impresión.
/// Consulta la plantilla efectiva para el terminal y tipo de documento,
/// luego sustituye todas las variables {{NombreVar}} con los valores reales.
/// El motor es completamente dinámico: cambiar la plantilla en la BD
/// surte efecto inmediatamente sin recompilar.
/// </summary>
public class ImpresionService
{
    private readonly IImpresionRepository _repo;

    public ImpresionService(IImpresionRepository repo) => _repo = repo;

    // ── Renderizado ──────────────────────────────────────────────────────────

    /// <summary>
    /// Obtiene la plantilla efectiva y sustituye las variables del diccionario.
    /// Retorna el HTML listo para enviar al navegador (imprimir o previsualizar).
    /// Retorna null si no hay plantilla configurada para ese tipo de documento.
    /// </summary>
    public async Task<string?> RenderAsync(
        string tipoDocumento,
        int? terminalId,
        Dictionary<string, string> variables)
    {
        var plantilla = await _repo.GetPlantillaEfectivaAsync(tipoDocumento, terminalId);
        if (plantilla is null) return null;

        return SustituirVariables(plantilla.ContenidoHtml, variables);
    }

    /// <summary>
    /// Renderiza directamente con una plantilla conocida (sin consultar la BD de config).
    /// Útil para la vista previa del editor. 
    /// </summary>
    public string RenderDirecto(string htmlPlantilla, Dictionary<string, string> variables)
        => SustituirVariables(htmlPlantilla, variables);

    /// <summary>
    /// Devuelve la configuración efectiva (ImprimirAuto, Copias) para el tipo de documento y terminal.
    /// Usado por el POS para saber si debe imprimir automáticamente al confirmar una venta.
    /// </summary>
    public async Task<ConfigImpresionTerminal?> GetConfigAsync(string tipoDocumento, int? terminalId)
    {
        var configs = await _repo.GetConfigsAsync(terminalId);
        var cfg = configs.FirstOrDefault(c => c.TipoDocumento == tipoDocumento);

        // Fallback a global si no hay config específica de terminal
        if (cfg is null && terminalId.HasValue)
        {
            var globals = await _repo.GetConfigsAsync(null);
            cfg = globals.FirstOrDefault(c => c.TipoDocumento == tipoDocumento);
        }
        return cfg;
    }

    // ── Constructores de ItemsTabla ──────────────────────────────────────────

    /// <summary>
    /// Genera la variable {{ItemsTabla}} para impresoras POS (columnas condensadas).
    /// Cada item: descripción, cantidad, precio unitario, total por fila.
    /// </summary>
    public static string BuildItemsTablaPos(IEnumerable<ItemImpresion> items)
    {
        var sb = new System.Text.StringBuilder();
        foreach (var it in items)
        {
            sb.Append("<tr>")
              .Append($"<td>{System.Net.WebUtility.HtmlEncode(it.Descripcion)}</td>")
              .Append($"<td class=\"td-r\">{it.Cantidad:N2}</td>")
              .Append($"<td class=\"td-r\">{it.PrecioUnitario:N2}</td>")
              .Append($"<td class=\"td-r\">{it.Total:N2}</td>")
              .Append("</tr>");
        }
        return sb.ToString();
    }

    /// <summary>
    /// Genera la variable {{ItemsTabla}} para hojas A4 (tabla completa con encabezado).
    /// </summary>
    public static string BuildItemsTablaA4(IEnumerable<ItemImpresion> items)
    {
        var sb = new System.Text.StringBuilder();
        sb.Append("<table><thead>")
          .Append("<tr>")
          .Append("<th style=\"width:40px\">#</th>")
          .Append("<th style=\"width:60px\">Código</th>")
          .Append("<th>Descripción</th>")
          .Append("<th style=\"width:55px;text-align:right\">Cant.</th>")
          .Append("<th style=\"width:75px;text-align:right\">P. Unit.</th>")
          .Append("<th style=\"width:55px;text-align:right\">Desc %</th>")
          .Append("<th style=\"width:80px;text-align:right\">Total</th>")
          .Append("</tr></thead><tbody>");

        int i = 1;
        foreach (var it in items)
        {
            sb.Append("<tr>")
              .Append($"<td>{i++}</td>")
              .Append($"<td style=\"font-family:monospace;font-size:10px\">{System.Net.WebUtility.HtmlEncode(it.Codigo ?? "")}</td>")
              .Append($"<td>{System.Net.WebUtility.HtmlEncode(it.Descripcion)}</td>")
              .Append($"<td style=\"text-align:right\">{it.Cantidad:N2}</td>")
              .Append($"<td style=\"text-align:right\">{it.PrecioUnitario:N2}</td>")
              .Append($"<td style=\"text-align:right\">{it.DescuentoPct:N1}%</td>")
              .Append($"<td style=\"text-align:right\">{it.Total:N2}</td>")
              .Append("</tr>");
        }
        sb.Append("</tbody></table>");
        return sb.ToString();
    }

    // ── Implementación interna ───────────────────────────────────────────────

    private static string SustituirVariables(string html, Dictionary<string, string> vars)
    {
        foreach (var kv in vars)
            html = html.Replace("{{" + kv.Key + "}}", kv.Value ?? "");
        return html;
    }
}

/// <summary>DTO genérico de línea de documento para el motor de impresión.</summary>
public record ItemImpresion(
    string  Descripcion,
    decimal Cantidad,
    decimal PrecioUnitario,
    decimal Total,
    string? Codigo        = null,
    decimal DescuentoPct  = 0m
);
