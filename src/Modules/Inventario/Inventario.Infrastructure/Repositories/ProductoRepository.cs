using Microsoft.Data.SqlClient;
using Inventario.Application.Interfaces;
using Inventario.Domain.Inventario;
using Shared.Infrastructure.Common;
using Shared.Infrastructure.Data;

namespace Inventario.Infrastructure.Repositories;

/// <summary>
/// Repositorio concreto para la entidad Producto.
/// Implementa todas las operaciones CRUD a través de Stored Procedures.
/// </summary>
public class ProductoRepository : RepositoryBase, IProductoRepository
{
    public ProductoRepository(IDbConnectionFactory connectionFactory)
        : base(connectionFactory) { }

    /// <summary>
    /// Retorna todos los productos activos.
    /// SP: sp_Producto_GetAll
    /// </summary>
    public async Task<List<Producto>> GetAllAsync()
    {
        return await ExecuteReaderAsync("Inventario.sp_Producto_GetAll", MapToProducto);
    }

    /// <summary>
    /// Busca productos por nombre o código.
    /// SP: sp_Producto_Search — usa LIKE en el SP, no en C#.
    /// DECISIÓN: Dejamos el filtrado en SQL para aprovechar índices.
    /// </summary>
    public async Task<List<Producto>> SearchAsync(string termino)
    {
        var parameters = new[] { new SqlParameter("@Termino", $"%{termino}%") };
        return await ExecuteReaderAsync("Inventario.sp_Producto_Search", MapToProducto, parameters);
    }

    /// <summary>
    /// Obtiene un producto por su ID.
    /// SP: sp_Producto_GetById
    /// </summary>
    public async Task<Producto?> GetByIdAsync(int id)
    {
        var parameters = new[] { new SqlParameter("@Id", id) };
        return await ExecuteReaderSingleAsync("Inventario.sp_Producto_GetById", MapToProducto, parameters);
    }

    /// <summary>
    /// Obtiene producto por código de barras (para lector POS).
    /// SP: sp_Producto_GetByCodigo
    /// </summary>
    public async Task<Producto?> GetByCodigoAsync(string codigo)
    {
        var parameters = new[] { new SqlParameter("@Codigo", codigo) };
        return await ExecuteReaderSingleAsync("Inventario.sp_Producto_GetByCodigo", MapToProducto, parameters);
    }

    /// <summary>
    /// Inserta un nuevo producto.
    /// SP: sp_Producto_Insert — retorna el nuevo Id generado.
    /// </summary>
    public async Task<int> InsertAsync(Producto producto)
    {
        var parameters = BuildInsertParameters(producto);
        return await ExecuteScalarAsync<int?>("Inventario.sp_Producto_Insert", parameters) ?? 0;
    }

    /// <summary>
    /// Actualiza un producto existente.
    /// SP: sp_Producto_Update
    /// </summary>
    public async Task UpdateAsync(Producto producto)
    {
        var parameters = BuildUpdateParameters(producto);
        await ExecuteNonQueryAsync("Inventario.sp_Producto_Update", parameters);
    }

    /// <summary>
    /// Soft-delete: desactiva el producto sin borrarlo físicamente.
    /// SP: sp_Producto_Delete
    /// </summary>
    public async Task DeleteAsync(int id)
    {
        var parameters = new[] { new SqlParameter("@Id", id) };
        await ExecuteNonQueryAsync("Inventario.sp_Producto_Delete", parameters);
    }

    /// <summary>
    /// Obtiene productos con stock por debajo del mínimo.
    /// SP: sp_Producto_GetStockBajo — para alertas de reposición.
    /// </summary>
    public async Task<List<Producto>> GetProductosStockBajoAsync()
    {
        return await ExecuteReaderAsync("Inventario.sp_Producto_GetStockBajo", MapToProducto);
    }

    // =========================================================
    // CONSTRUCCIÓN DE PARÁMETROS
    // =========================================================

    private static SqlParameter[] BuildInsertParameters(Producto p) => new[]
    {
        new SqlParameter("@Codigo",             p.Codigo),
        new SqlParameter("@Nombre",             p.Nombre),
        new SqlParameter("@Descripcion",        p.Descripcion),
        new SqlParameter("@CategoriaId",        p.CategoriaId),
        new SqlParameter("@UnidadMedidaId",     p.UnidadMedidaId),
        new SqlParameter("@PrecioCosto",        p.PrecioCosto),
        new SqlParameter("@PrecioVenta",        p.PrecioVenta),
        new SqlParameter("@StockActual",        p.StockActual),
        new SqlParameter("@StockMinimo",        p.StockMinimo),
        new SqlParameter("@AplicaImpuesto",     p.AplicaImpuesto),
        new SqlParameter("@PorcentajeImpuesto", p.PorcentajeImpuesto),
        new SqlParameter("@ImagenUrl",          (object?)p.ImagenUrl ?? DBNull.Value),
        new SqlParameter("@CuentaContableId",   (object?)p.CuentaContableId ?? DBNull.Value)
    };

    private static SqlParameter[] BuildUpdateParameters(Producto p) => new[]
    {
        new SqlParameter("@Id",                 p.Id),
        new SqlParameter("@Codigo",             p.Codigo),
        new SqlParameter("@Nombre",             p.Nombre),
        new SqlParameter("@Descripcion",        p.Descripcion),
        new SqlParameter("@CategoriaId",        p.CategoriaId),
        new SqlParameter("@UnidadMedidaId",     p.UnidadMedidaId),
        new SqlParameter("@PrecioCosto",        p.PrecioCosto),
        new SqlParameter("@PrecioVenta",        p.PrecioVenta),
        new SqlParameter("@StockMinimo",        p.StockMinimo),
        new SqlParameter("@AplicaImpuesto",     p.AplicaImpuesto),
        new SqlParameter("@PorcentajeImpuesto", p.PorcentajeImpuesto),
        new SqlParameter("@ImagenUrl",          (object?)p.ImagenUrl ?? DBNull.Value),
        new SqlParameter("@Activo",             p.Activo),
        new SqlParameter("@CuentaContableId",   (object?)p.CuentaContableId ?? DBNull.Value)
    };

    // =========================================================
    // MAPEO: SqlDataReader → Entidad Producto
    // =========================================================

    private static Producto MapToProducto(SqlDataReader r) => new()
    {
        Id                  = GetInt(r, "Id"),
        Codigo              = GetString(r, "Codigo"),
        Nombre              = GetString(r, "Nombre"),
        Descripcion         = GetString(r, "Descripcion"),
        CategoriaId         = GetInt(r, "CategoriaId"),
        CategoriaNombre     = GetString(r, "CategoriaNombre"),
        UnidadMedidaId      = GetInt(r, "UnidadMedidaId"),
        UnidadMedidaNombre  = GetString(r, "UnidadMedidaNombre"),
        PrecioCosto         = GetDecimal(r, "PrecioCosto"),
        CostoPromedio       = GetDecimal(r, "CostoPromedio"),
        PrecioVenta         = GetDecimal(r, "PrecioVenta"),
        StockActual         = GetDecimal(r, "StockActual"),
        StockMinimo         = GetDecimal(r, "StockMinimo"),
        AplicaImpuesto      = GetBool(r, "AplicaImpuesto"),
        PorcentajeImpuesto  = GetDecimal(r, "PorcentajeImpuesto"),
        ImagenUrl           = GetStringNullable(r, "ImagenUrl"),
        Activo              = GetBool(r, "Activo"),
        FechaCreacion       = GetDateTime(r, "FechaCreacion"),
        FechaModificacion   = GetDateTimeNullable(r, "FechaModificacion"),
        CuentaContableId    = GetIntNullable(r, "CuentaContableId")
    };
}
