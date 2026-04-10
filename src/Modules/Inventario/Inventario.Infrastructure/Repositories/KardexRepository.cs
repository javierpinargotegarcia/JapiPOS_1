using Microsoft.Data.SqlClient;
using Inventario.Application.Interfaces;
using Inventario.Domain.Inventario;
using Shared.Infrastructure.Common;
using Shared.Infrastructure.Data;

namespace Inventario.Infrastructure.Repositories;

public class KardexRepository : RepositoryBase, IKardexRepository
{
    public KardexRepository(IDbConnectionFactory connectionFactory) : base(connectionFactory) { }

    public async Task<List<MovimientoKardex>> GetByProductoAsync(int productoId)
    {
        var p = new[] { new SqlParameter("@ProductoId", productoId) };
        return await ExecuteReaderAsync("Inventario.sp_Kardex_GetByProducto", Map, p);
    }

    public async Task<List<MovimientoKardex>> GetByFechasAsync(DateTime desde, DateTime hasta)
    {
        var p = new[]
        {
            new SqlParameter("@Desde", desde.Date),
            new SqlParameter("@Hasta", hasta.Date.AddDays(1).AddSeconds(-1))
        };
        return await ExecuteReaderAsync("Inventario.sp_Kardex_GetByFechas", Map, p);
    }

    public async Task<List<MovimientoKardex>> GetUltimosAsync(int cantidad)
    {
        var p = new[] { new SqlParameter("@Cantidad", cantidad) };
        return await ExecuteReaderAsync("Inventario.sp_Kardex_GetUltimos", Map, p);
    }

    public async Task RegistrarMovimientoAsync(MovimientoKardex movimiento)
    {
        var p = new[]
        {
            new SqlParameter("@ProductoId",          movimiento.ProductoId),
            new SqlParameter("@BodegaId",            movimiento.BodegaId),
            new SqlParameter("@TipoMovimiento",      movimiento.TipoMovimiento),
            new SqlParameter("@Cantidad",            movimiento.Cantidad),
            new SqlParameter("@CostoUnitario",       movimiento.CostoUnitario),
            new SqlParameter("@Observacion",         movimiento.Observacion),
            new SqlParameter("@DocumentoReferencia", (object?)movimiento.DocumentoReferencia ?? DBNull.Value),
            new SqlParameter("@Concepto",            movimiento.Concepto),
            new SqlParameter("@AfectaCosto",         0),   // ajustes manuales no cambian el costo
            new SqlParameter("@UsuarioId",           movimiento.UsuarioId)
        };
        await ExecuteNonQueryAsync("Inventario.sp_Kardex_Registrar", p);
    }

    private static MovimientoKardex Map(SqlDataReader r) => new()
    {
        Id                  = GetInt(r, "Id"),
        ProductoId          = GetInt(r, "ProductoId"),
        ProductoNombre      = GetString(r, "ProductoNombre"),
        BodegaId            = GetInt(r, "BodegaId"),
        BodegaNombre        = GetString(r, "BodegaNombre"),
        TipoMovimiento      = GetString(r, "TipoMovimiento"),
        Concepto            = GetString(r, "Concepto"),
        Cantidad            = GetDecimal(r, "Cantidad"),
        CostoUnitario       = GetDecimal(r, "CostoUnitario"),
        StockAnterior       = GetDecimal(r, "StockAnterior"),
        StockPosterior      = GetDecimal(r, "StockPosterior"),
        DocumentoReferencia = GetStringNullable(r, "DocumentoReferencia"),
        Observacion         = GetString(r, "Observacion"),
        UsuarioId           = GetInt(r, "UsuarioId"),
        UsuarioNombre       = GetString(r, "UsuarioNombre"),
        FechaCreacion       = GetDateTime(r, "FechaCreacion")
    };
}
