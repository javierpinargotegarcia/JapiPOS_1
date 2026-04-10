using Shared.Domain.Common;

namespace Inventario.Domain.Inventario;

/// <summary>
/// Kardex: registro de todos los movimientos de inventario.
/// DECISIÓN: Todo movimiento (compra, venta, ajuste, transferencia)
/// genera una línea de kardex. Esto es AUDITABLE y permite reconstruir
/// el stock en cualquier punto del tiempo.
/// </summary>
public class MovimientoKardex : EntityBase
{
    public int ProductoId { get; set; }
    public string ProductoNombre { get; set; } = string.Empty;

    public int    BodegaId     { get; set; }
    public string BodegaNombre { get; set; } = string.Empty;

    /// <summary>
    /// Tipo de movimiento:
    /// ENT = Entrada (compra, ajuste positivo)
    /// SAL = Salida (venta, ajuste negativo)
    /// TRF = Transferencia entre bodegas
    /// </summary>
    public string TipoMovimiento { get; set; } = string.Empty;

    /// <summary>
    /// Concepto del movimiento:
    /// COMPRA | AJUSTE_ENT | AJUSTE_SAL | VENTA | DEVOLUCION
    /// </summary>
    public string Concepto { get; set; } = "AJUSTE_ENT";

    public decimal Cantidad { get; set; }
    public decimal CostoUnitario { get; set; }
    public decimal StockAnterior { get; set; }
    public decimal StockPosterior { get; set; }

    /// <summary>Referencia al documento que generó el movimiento (Factura, Compra, etc.).</summary>
    public string? DocumentoReferencia { get; set; }

    public string Observacion { get; set; } = string.Empty;
    public int    UsuarioId     { get; set; }
    public string UsuarioNombre { get; set; } = string.Empty;
}
