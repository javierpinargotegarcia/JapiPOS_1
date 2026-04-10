using ClosedXML.Excel;
using Microsoft.JSInterop;

namespace Pos.Web.Core;

/// <summary>
/// Genera archivos Excel con ClosedXML y dispara la descarga en el navegador
/// mediante la función JS `descargarArchivo` definida en app.js.
/// </summary>
public class ExcelExportService
{
    private readonly IJSRuntime _js;

    public ExcelExportService(IJSRuntime js) => _js = js;

    /// <summary>
    /// Exporta una lista de objetos a Excel y descarga el archivo en el navegador.
    /// </summary>
    /// <typeparam name="T">Tipo de los elementos de la lista.</typeparam>
    /// <param name="nombreArchivo">Nombre del archivo descargado (ej. "stock_2024.xlsx").</param>
    /// <param name="nombreHoja">Nombre de la hoja dentro del libro.</param>
    /// <param name="datos">Datos a exportar.</param>
    /// <param name="columnas">Definición de columnas: encabezado + selector de valor.</param>
    public async Task ExportarAsync<T>(
        string nombreArchivo,
        string nombreHoja,
        IEnumerable<T> datos,
        IEnumerable<ExcelColumna<T>> columnas)
    {
        var cols   = columnas.ToList();
        var rows   = datos.ToList();
        var bytes  = Construir(nombreHoja, rows, cols);
        var base64 = Convert.ToBase64String(bytes);

        await _js.InvokeVoidAsync("descargarArchivo", nombreArchivo, base64,
            "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet");
    }

    // -----------------------------------------------------------------------

    private static byte[] Construir<T>(string nombreHoja, List<T> rows, List<ExcelColumna<T>> cols)
    {
        using var wb = new XLWorkbook();
        var ws = wb.Worksheets.Add(nombreHoja);

        // --- encabezados ---
        for (var c = 0; c < cols.Count; c++)
        {
            var cell = ws.Cell(1, c + 1);
            cell.Value = cols[c].Encabezado;
            cell.Style.Font.Bold = true;
            cell.Style.Fill.BackgroundColor = XLColor.FromHtml("#1a1a2e");
            cell.Style.Font.FontColor       = XLColor.White;
            cell.Style.Alignment.Horizontal = XLAlignmentHorizontalValues.Center;
        }

        // --- datos ---
        for (var r = 0; r < rows.Count; r++)
        {
            var item = rows[r];
            for (var c = 0; c < cols.Count; c++)
            {
                var col  = cols[c];
                var cell = ws.Cell(r + 2, c + 1);
                var val  = col.Valor(item);

                SetValue(cell, val);

                if (!string.IsNullOrEmpty(col.Formato))
                    cell.Style.NumberFormat.Format = col.Formato;

                // Alternar color de fila
                if (r % 2 == 1)
                    cell.Style.Fill.BackgroundColor = XLColor.FromHtml("#f5f5f5");
            }
        }

        // --- borde exterior + ajuste de columnas ---
        if (rows.Count > 0)
        {
            ws.Range(1, 1, rows.Count + 1, cols.Count)
              .Style.Border.OutsideBorder       = XLBorderStyleValues.Thin;
            ws.Range(2, 1, rows.Count + 1, cols.Count)
              .Style.Border.InsideBorder        = XLBorderStyleValues.Hair;
        }

        ws.Columns().AdjustToContents();

        using var ms = new MemoryStream();
        wb.SaveAs(ms);
        return ms.ToArray();
    }

    private static void SetValue(IXLCell cell, object? val)
    {
        switch (val)
        {
            case null:
                cell.Value = string.Empty;
                break;
            case decimal d:
                cell.Value = (double)d;
                cell.Style.Alignment.Horizontal = XLAlignmentHorizontalValues.Right;
                break;
            case double dbl:
                cell.Value = dbl;
                cell.Style.Alignment.Horizontal = XLAlignmentHorizontalValues.Right;
                break;
            case int i:
                cell.Value = i;
                cell.Style.Alignment.Horizontal = XLAlignmentHorizontalValues.Right;
                break;
            case long l:
                cell.Value = l;
                cell.Style.Alignment.Horizontal = XLAlignmentHorizontalValues.Right;
                break;
            case DateTime dt:
                cell.Value = dt;
                if (string.IsNullOrEmpty(cell.Style.NumberFormat.Format))
                    cell.Style.NumberFormat.Format = "dd/MM/yyyy HH:mm";
                break;
            case DateOnly d2:
                cell.Value = d2.ToDateTime(TimeOnly.MinValue);
                if (string.IsNullOrEmpty(cell.Style.NumberFormat.Format))
                    cell.Style.NumberFormat.Format = "dd/MM/yyyy";
                break;
            case bool b:
                cell.Value = b ? "Sí" : "No";
                break;
            default:
                cell.Value = val.ToString() ?? string.Empty;
                break;
        }
    }
}

/// <summary>Definición de una columna para el exportador Excel.</summary>
/// <typeparam name="T">Tipo del objeto de datos.</typeparam>
/// <param name="Encabezado">Texto del encabezado de la columna.</param>
/// <param name="Valor">Función que extrae el valor de la celda desde el objeto.</param>
/// <param name="Formato">
/// Formato numérico de Excel opcional (ej. "#,##0.00", "dd/MM/yyyy").
/// Si se omite, el tipo .NET determina el formato automáticamente.
/// </param>
public record ExcelColumna<T>(string Encabezado, Func<T, object?> Valor, string? Formato = null);
