using Shared.Domain.Common;
using Inventario.Application.Interfaces;
using Inventario.Domain.Inventario;

namespace Inventario.Application.Services;

/// <summary>
/// Servicio de aplicación para el módulo de Inventario - Productos.
///
/// RESPONSABILIDADES:
///   - Orquesta el repositorio de Productos.
///   - Aplica validaciones de negocio (precio, stock, códigos únicos).
///   - Los ViewModels consumen ESTE servicio, nunca el repositorio directamente.
/// </summary>
public class ProductoService : ServiceBase
{
    private readonly IProductoRepository _productoRepository;

    public ProductoService(IProductoRepository productoRepository)
    {
        _productoRepository = productoRepository;
    }

    public async Task<ServiceResult<List<Producto>>> GetAllAsync()
        => await ExecuteAsync(() => _productoRepository.GetAllAsync());

    public async Task<ServiceResult<List<Producto>>> SearchAsync(string termino)
        => await ExecuteAsync(() => _productoRepository.SearchAsync(termino));

    public async Task<ServiceResult<Producto?>> GetByIdAsync(int id)
        => await ExecuteAsync(() => _productoRepository.GetByIdAsync(id));

    /// <summary>
    /// Búsqueda por código de barras — usada en la pantalla POS.
    /// </summary>
    public async Task<ServiceResult<Producto?>> GetByCodigoAsync(string codigo)
        => await ExecuteAsync(() => _productoRepository.GetByCodigoAsync(codigo));

    /// <summary>
    /// Crea un producto con validaciones de negocio.
    /// REGLAS:
    ///   - Precio de venta debe ser mayor al costo.
    ///   - Código no puede estar vacío.
    ///   - Stock mínimo no puede ser negativo.
    /// </summary>
    public async Task<ServiceResult<int>> CrearAsync(Producto producto)
    {
        return await ExecuteAsync(async () =>
        {
            ValidarProducto(producto);

            if (producto.PrecioVenta <= producto.PrecioCosto)
                throw new InvalidOperationException(
                    "El precio de venta debe ser mayor al precio de costo.");

            return await _productoRepository.InsertAsync(producto);
        });
    }

    /// <summary>
    /// Actualiza producto con validaciones de negocio.
    /// </summary>
    public async Task<ServiceResult> ActualizarAsync(Producto producto)
    {
        return await ExecuteAsync(async () =>
        {
            ValidarProducto(producto);
            await _productoRepository.UpdateAsync(producto);
        });
    }

    /// <summary>
    /// Elimina (soft-delete) un producto.
    /// </summary>
    public async Task<ServiceResult> EliminarAsync(int id)
        => await ExecuteAsync(() => _productoRepository.DeleteAsync(id));

    /// <summary>
    /// Retorna productos con stock por debajo del mínimo.
    /// Para dashboard y alertas de reposición.
    /// </summary>
    public async Task<ServiceResult<List<Producto>>> GetStockBajoAsync()
        => await ExecuteAsync(() => _productoRepository.GetProductosStockBajoAsync());

    // =========================================================
    // VALIDACIONES INTERNAS
    // =========================================================

    private static void ValidarProducto(Producto p)
    {
        if (string.IsNullOrWhiteSpace(p.Codigo))
            throw new InvalidOperationException("El código del producto es requerido.");

        if (string.IsNullOrWhiteSpace(p.Nombre))
            throw new InvalidOperationException("El nombre del producto es requerido.");

        if (p.PrecioCosto < 0)
            throw new InvalidOperationException("El precio de costo no puede ser negativo.");

        if (p.PrecioVenta <= 0)
            throw new InvalidOperationException("El precio de venta debe ser mayor a cero.");

        if (p.StockMinimo < 0)
            throw new InvalidOperationException("El stock mínimo no puede ser negativo.");
    }
}
