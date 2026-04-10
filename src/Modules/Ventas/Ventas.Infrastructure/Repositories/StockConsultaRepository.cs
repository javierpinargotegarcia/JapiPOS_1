using Ventas.Application.Interfaces;
using Shared.Infrastructure.Common;
using Shared.Infrastructure.Data;
using Microsoft.Data.SqlClient;

namespace Ventas.Infrastructure.Repositories;

/// <summary>
/// A.3: Repositorio de solo-lectura de stock, usado por FacturaService
/// para validar stock disponible antes de llamar al SP de venta.
/// Consulta Inventario.StockBodega directamente (via SP de lectura).
/// </summary>
public class StockConsultaRepository : RepositoryBase, IStockConsultaRepository
{
    public StockConsultaRepository(IDbConnectionFactory connectionFactory)
        : base(connectionFactory) { }

    public async Task<decimal> GetStockDisponibleAsync(int productoId, int bodegaId)
    {
        var p = new[]
        {
            new SqlParameter("@ProductoId", productoId),
            new SqlParameter("@BodegaId",   bodegaId)
        };
        return await ExecuteScalarAsync<decimal?>(
            "Inventario.sp_Stock_GetPorBodega", p) ?? 0m;
    }
}
