using Shared.Domain.Common;

namespace Inventario.Domain.Inventario;

/// <summary>
/// Entidad principal del módulo de Inventario.
/// Representa un artículo comercializable con control de stock.
/// </summary>
public class Producto : EntityBase
{
    /// <summary>Código de barras o código interno único.</summary>
    public string Codigo { get; set; } = string.Empty;

    public string Nombre { get; set; } = string.Empty;
    public string Descripcion { get; set; } = string.Empty;

    public int CategoriaId { get; set; }
    public string CategoriaNombre { get; set; } = string.Empty;

    public int UnidadMedidaId { get; set; }
    public string UnidadMedidaNombre { get; set; } = string.Empty;

    /// <summary>Precio de compra (costo).</summary>
    public decimal PrecioCosto { get; set; }

    /// <summary>
    /// Costo promedio ponderado actual.
    /// Se recalcula automáticamente en cada entrada (sp_Kardex_Registrar).
    /// Fórmula: (StockAnt × CostoPromAnt + CantEnt × CostoEnt) / (StockAnt + CantEnt)
    /// </summary>
    public decimal CostoPromedio { get; set; }

    /// <summary>Precio de venta al público.</summary>
    public decimal PrecioVenta { get; set; }

    /// <summary>Stock actual en todas las bodegas.</summary>
    public decimal StockActual { get; set; }

    /// <summary>Stock mínimo antes de generar alerta de reposición.</summary>
    public decimal StockMinimo { get; set; }

    /// <summary>¿El producto aplica impuesto (IVA/ICE)?</summary>
    public bool AplicaImpuesto { get; set; } = true;

    /// <summary>Porcentaje de impuesto (ej: 15 para IVA 15%).</summary>
    public decimal PorcentajeImpuesto { get; set; } = 15m;

    /// <summary>Ruta de imagen del producto (relativa a Resources/Images).</summary>
    public string? ImagenUrl { get; set; }

    /// <summary>Cuenta contable vinculada (Inventario de Mercancías).</summary>
    public int? CuentaContableId { get; set; }

    /// <summary>Margen de ganancia calculado al vuelo (no persistido).</summary>
    public decimal MargenGanancia =>
        PrecioCosto > 0 ? Math.Round((PrecioVenta - PrecioCosto) / PrecioCosto * 100, 2) : 0;
}
