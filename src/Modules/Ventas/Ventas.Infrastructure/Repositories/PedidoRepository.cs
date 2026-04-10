using System.Text.Json;
using Microsoft.Data.SqlClient;
using Ventas.Application.Interfaces;
using Ventas.Domain.Ventas;
using Shared.Infrastructure.Common;
using Shared.Infrastructure.Data;

namespace Ventas.Infrastructure.Repositories;

public class PedidoRepository : RepositoryBase, IPedidoRepository
{
    public PedidoRepository(IDbConnectionFactory connectionFactory) : base(connectionFactory) { }

    public async Task<List<Pedido>> GetAllAsync(string? estado)
    {
        var p = new[]
        {
            new SqlParameter("@Estado", (object?)estado ?? DBNull.Value)
        };
        return await ExecuteReaderAsync("Ventas.sp_Pedido_GetAll", MapPedido, p);
    }

    public async Task<List<DetallePedido>> GetDetalleAsync(int pedidoId)
    {
        var p = new[] { new SqlParameter("@PedidoId", pedidoId) };
        return await ExecuteReaderAsync("Ventas.sp_Pedido_GetDetalle", MapDetalle, p);
    }

    public async Task<(int Id, string Numero)> InsertAsync(Pedido pedido)
    {
        var detalleItems = pedido.Detalle.Select(d => new
        {
            d.ProductoId,
            d.Cantidad,
            d.PrecioUnitario,
            d.PorcentajeImpuesto
        });
        var detalleJson = JsonSerializer.Serialize(detalleItems);

        var p = new[]
        {
            new SqlParameter("@ClienteId",    pedido.ClienteId),
            new SqlParameter("@BodegaId",     pedido.BodegaId),
            new SqlParameter("@UsuarioId",    pedido.UsuarioId),
            new SqlParameter("@FechaEntrega", (object?)pedido.FechaEntrega ?? DBNull.Value),
            new SqlParameter("@Observacion",  (object?)pedido.Observacion  ?? DBNull.Value),
            new SqlParameter("@Detalle",      detalleJson)
        };

        var result = await ExecuteReaderSingleAsync("Ventas.sp_Pedido_Insert", r => (
            Id:     GetInt(r, "Id"),
            Numero: GetString(r, "Numero")
        ), p);

        return result;
    }

    public async Task UpdateEstadoAsync(int id, string estado, int usuarioId)
    {
        var p = new[]
        {
            new SqlParameter("@Id",        id),
            new SqlParameter("@Estado",    estado),
            new SqlParameter("@UsuarioId", usuarioId)
        };
        await ExecuteNonQueryAsync("Ventas.sp_Pedido_UpdateEstado", p);
    }

    public async Task UpdateDetalleAsync(int pedidoId, int usuarioId, List<DetallePedido> detalle)
    {
        var items = detalle.Select(d => new
        {
            d.ProductoId,
            d.Cantidad,
            d.PrecioUnitario,
            d.PorcentajeImpuesto
        });
        var p = new[]
        {
            new SqlParameter("@PedidoId",  pedidoId),
            new SqlParameter("@UsuarioId", usuarioId),
            new SqlParameter("@Detalle",   JsonSerializer.Serialize(items))
        };
        await ExecuteNonQueryAsync("Ventas.sp_Pedido_UpdateDetalle", p);
    }

    public async Task<(int Id, string Numero)> ConvertirAsync(
        int pedidoId,
        int usuarioId,
        int bodegaId,
        int? sesionCajaId,
        string formaPago,
        decimal montoPagado,
        string tipoPago,
        int diasCredito)
    {
        var p = new[]
        {
            new SqlParameter("@PedidoId",    pedidoId),
            new SqlParameter("@UsuarioId",   usuarioId),
            new SqlParameter("@BodegaId",    bodegaId),
            new SqlParameter("@SesionCajaId",(object?)sesionCajaId ?? DBNull.Value),
            new SqlParameter("@FormaPago",   formaPago),
            new SqlParameter("@MontoPagado", montoPagado),
            new SqlParameter("@TipoPago",    tipoPago),
            new SqlParameter("@DiasCredito", diasCredito)
        };

        var result = await ExecuteReaderSingleAsync("Ventas.sp_Pedido_Convertir", r => (
            Id:     GetInt(r, "Id"),
            Numero: GetString(r, "Numero")
        ), p);

        return result;
    }

    private static Pedido MapPedido(SqlDataReader r) => new()
    {
        Id            = GetInt(r, "Id"),
        Numero        = GetString(r, "Numero"),
        Estado        = GetString(r, "Estado"),
        ClienteId     = GetInt(r, "ClienteId"),
        ClienteNombre = GetString(r, "ClienteNombre"),
        BodegaId      = GetInt(r, "BodegaId"),
        BodegaNombre  = GetString(r, "BodegaNombre"),
        Observacion   = GetStringNullable(r, "Observacion"),
        Subtotal      = GetDecimal(r, "Subtotal"),
        TotalImpuesto = GetDecimal(r, "TotalImpuesto"),
        Total         = GetDecimal(r, "Total"),
        FacturaId     = r["FacturaId"] == DBNull.Value ? null : GetInt(r, "FacturaId"),
        FacturaNumero = GetStringNullable(r, "FacturaNumero"),
        UsuarioId     = GetInt(r, "UsuarioId"),
        UsuarioNombre = GetString(r, "UsuarioNombre"),
        FechaCreacion = GetDateTime(r, "FechaCreacion"),
        FechaEntrega  = GetDateTimeNullable(r, "FechaEntrega")
    };

    private static DetallePedido MapDetalle(SqlDataReader r) => new()
    {
        Id                 = GetInt(r, "Id"),
        PedidoId           = GetInt(r, "PedidoId"),
        ProductoId         = GetInt(r, "ProductoId"),
        ProductoCodigo     = GetString(r, "ProductoCodigo"),
        ProductoNombre     = GetString(r, "ProductoNombre"),
        Cantidad           = GetDecimal(r, "Cantidad"),
        PrecioUnitario     = GetDecimal(r, "PrecioUnitario"),
        PorcentajeImpuesto = GetDecimal(r, "PorcentajeImpuesto"),
        ValorImpuesto      = GetDecimal(r, "ValorImpuesto"),
        Subtotal           = GetDecimal(r, "Subtotal"),
        Total              = GetDecimal(r, "Total")
    };
}
