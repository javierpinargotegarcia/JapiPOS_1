namespace Ventas.Application.Interfaces;

/// <summary>
/// A.3: Contrato de consulta de stock disponible por bodega.
/// Permite a FacturaService validar disponibilidad ANTES de insertar,
/// sin depender del módulo Inventario directamente.
/// </summary>
public interface IStockConsultaRepository
{
    /// <summary>
    /// Retorna el stock actual de un producto en una bodega específica.
    /// Retorna 0 si no existe la fila en StockBodega.
    /// </summary>
    Task<decimal> GetStockDisponibleAsync(int productoId, int bodegaId);
}
