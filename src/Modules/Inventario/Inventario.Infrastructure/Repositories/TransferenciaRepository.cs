using System.Text.Json;
using Microsoft.Data.SqlClient;
using Inventario.Application.Interfaces;
using Inventario.Domain.Inventario;
using Shared.Infrastructure.Common;
using Shared.Infrastructure.Data;

namespace Inventario.Infrastructure.Repositories;

public class TransferenciaRepository : RepositoryBase, ITransferenciaRepository
{
    public TransferenciaRepository(IDbConnectionFactory connectionFactory) : base(connectionFactory) { }

    public async Task<List<Transferencia>> GetAllAsync()
        => await ExecuteReaderAsync("Inventario.sp_Transferencia_GetAll", MapTransferencia);

    public async Task<List<DetalleTransferencia>> GetDetalleAsync(int transferenciaId)
    {
        var p = new[] { new SqlParameter("@TransferenciaId", transferenciaId) };
        return await ExecuteReaderAsync("Inventario.sp_Transferencia_GetDetalle", MapDetalle, p);
    }

    public async Task<(int Id, string Numero)> RegistrarAsync(Transferencia t)
    {
        var detalleJson = JsonSerializer.Serialize(
            t.Detalle.Select(d => new { d.ProductoId, d.Cantidad }));

        var p = new[]
        {
            new SqlParameter("@BodegaOrigenId",  t.BodegaOrigenId),
            new SqlParameter("@BodegaDestinoId", t.BodegaDestinoId),
            new SqlParameter("@Observacion",     (object?)t.Observacion ?? DBNull.Value),
            new SqlParameter("@UsuarioId",       t.UsuarioId),
            new SqlParameter("@Detalle",         detalleJson)
        };

        return await ExecuteReaderSingleAsync(
            "Inventario.sp_Transferencia_Registrar",
            r => (GetInt(r, "Id"), GetString(r, "Numero")),
            p);
    }

    private static Transferencia MapTransferencia(SqlDataReader r) => new()
    {
        Id                  = GetInt(r, "Id"),
        Numero              = GetString(r, "Numero"),
        BodegaOrigenId      = GetInt(r, "BodegaOrigenId"),
        BodegaOrigenNombre  = GetString(r, "BodegaOrigenNombre"),
        BodegaDestinoId     = GetInt(r, "BodegaDestinoId"),
        BodegaDestinoNombre = GetString(r, "BodegaDestinoNombre"),
        Observacion         = GetStringNullable(r, "Observacion"),
        UsuarioId           = GetInt(r, "UsuarioId"),
        UsuarioNombre       = GetString(r, "UsuarioNombre"),
        TotalProductos      = GetInt(r, "TotalProductos"),
        FechaCreacion       = GetDateTime(r, "FechaCreacion")
    };

    private static DetalleTransferencia MapDetalle(SqlDataReader r) => new()
    {
        ProductoId        = GetInt(r, "ProductoId"),
        ProductoCodigo    = GetString(r, "ProductoCodigo"),
        ProductoNombre    = GetString(r, "ProductoNombre"),
        UnidadAbreviatura = GetString(r, "UnidadAbreviatura"),
        Cantidad          = GetDecimal(r, "Cantidad"),
        StockActual       = GetDecimal(r, "StockActual")
    };
}
