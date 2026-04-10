using System.Text.Json;
using Microsoft.Data.SqlClient;
using Ventas.Application.Interfaces;
using Ventas.Domain.Ventas;
using Shared.Infrastructure.Common;
using Shared.Infrastructure.Data;

namespace Ventas.Infrastructure.Repositories;

public class FacturaRepository : RepositoryBase, IFacturaRepository
{
    public FacturaRepository(IDbConnectionFactory connectionFactory) : base(connectionFactory) { }

    public async Task<List<Factura>> GetAllAsync(
        DateTime? desde, DateTime? hasta, string? origen, int? clienteId, int? productoId = null, string? estado = null)
    {
        var p = new List<SqlParameter>
        {
            new("@Desde",      (object?)desde      ?? DBNull.Value),
            new("@Hasta",      (object?)hasta      ?? DBNull.Value),
            new("@Origen",     (object?)origen     ?? DBNull.Value),
            new("@ClienteId",  (object?)clienteId  ?? DBNull.Value),
            new("@Estado",     (object?)estado     ?? DBNull.Value),
        };
        if (productoId.HasValue)
            p.Add(new SqlParameter("@ProductoId", productoId.Value));
        return await ExecuteReaderAsync("Ventas.sp_Factura_GetAll", MapFactura, p.ToArray());
    }

    public async Task<Factura?> GetByIdAsync(int id)
    {
        var p = new[] { new SqlParameter("@Id", id) };
        return await ExecuteReaderSingleAsync("Ventas.sp_Factura_GetById", MapFactura, p);
    }

    public async Task<List<DetalleFactura>> GetDetalleAsync(int facturaId)
    {
        var p = new[] { new SqlParameter("@FacturaId", facturaId) };
        return await ExecuteReaderAsync("Ventas.sp_Factura_GetDetalle", MapDetalle, p);
    }

    public async Task<(int Id, string Numero)> InsertAsync(Factura f)
    {
        var detalleJson = JsonSerializer.Serialize(f.Detalle.Select(d => new
        {
            d.ProductoId, d.Cantidad, d.PrecioUnitario, d.CostoUnitario,
            d.PorcentajeDescuento, d.PorcentajeImpuesto
        }));

        var p = new[]
        {
            new SqlParameter("@ClienteId",    f.ClienteId),
            new SqlParameter("@UsuarioId",    f.UsuarioId),
            new SqlParameter("@BodegaId",     f.BodegaId),
            new SqlParameter("@SesionCajaId", (object?)f.SesionCajaId  ?? DBNull.Value),
            new SqlParameter("@SucursalId",   (object?)f.SucursalId    ?? DBNull.Value),
            new SqlParameter("@Origen",       f.Origen),
            new SqlParameter("@Estado",       f.Estado),
            new SqlParameter("@TipoPago",     f.TipoPago),
            new SqlParameter("@DiasCredito",  f.DiasCredito),
            new SqlParameter("@FormaPago",    f.FormaPago),
            new SqlParameter("@MontoPagado",  f.MontoPagado),
            new SqlParameter("@Observacion",  (object?)f.Observacion   ?? DBNull.Value),
            new SqlParameter("@FechaEntrega", (object?)f.FechaEntrega  ?? DBNull.Value),
            new SqlParameter("@Detalle",      detalleJson)
        };

        return await ExecuteReaderSingleAsync("Ventas.sp_Factura_Insert", r => (
            Id:     GetInt(r, "Id"),
            Numero: GetString(r, "Numero")
        ), p);
    }

    public async Task AnularAsync(int id, int usuarioId, string motivo)
    {
        var p = new[]
        {
            new SqlParameter("@Id",        id),
            new SqlParameter("@UsuarioId", usuarioId),
            new SqlParameter("@Motivo",    motivo)
        };
        await ExecuteNonQueryAsync("Ventas.sp_Factura_Anular", p);
    }

    public async Task CambiarEstadoAsync(int id, string nuevoEstado, int usuarioId)
    {
        var p = new[]
        {
            new SqlParameter("@Id",          id),
            new SqlParameter("@NuevoEstado", nuevoEstado),
            new SqlParameter("@UsuarioId",   usuarioId)
        };
        await ExecuteNonQueryAsync("Ventas.sp_Factura_CambiarEstado", p);
    }

    public async Task EmitirAsync(int id, string formaPago, string tipoPago, int diasCredito,
        decimal montoPagado, int? sesionCajaId, int usuarioId)
    {
        var p = new[]
        {
            new SqlParameter("@Id",           id),
            new SqlParameter("@FormaPago",    formaPago),
            new SqlParameter("@TipoPago",     tipoPago),
            new SqlParameter("@DiasCredito",  diasCredito),
            new SqlParameter("@MontoPagado",  montoPagado),
            new SqlParameter("@SesionCajaId", (object?)sesionCajaId ?? DBNull.Value),
            new SqlParameter("@UsuarioId",    usuarioId)
        };
        await ExecuteNonQueryAsync("Ventas.sp_Factura_Emitir", p);
    }

    public async Task UpdatePedidoAsync(int id, int bodegaId, string? observacion,
        DateTime? fechaEntrega, int usuarioId, List<DetalleFactura> detalle)
    {
        var detalleJson = JsonSerializer.Serialize(detalle.Select(d => new
        {
            d.ProductoId, d.Cantidad, d.PrecioUnitario, d.CostoUnitario,
            d.PorcentajeDescuento, d.PorcentajeImpuesto
        }));

        var p = new[]
        {
            new SqlParameter("@Id",           id),
            new SqlParameter("@BodegaId",     bodegaId),
            new SqlParameter("@Observacion",  (object?)observacion  ?? DBNull.Value),
            new SqlParameter("@FechaEntrega", (object?)fechaEntrega ?? DBNull.Value),
            new SqlParameter("@UsuarioId",    usuarioId),
            new SqlParameter("@Detalle",      detalleJson)
        };
        await ExecuteNonQueryAsync("Ventas.sp_Factura_UpdatePedido", p);
    }

    public async Task<List<TopProductoVenta>> GetTopProductosAsync(DateTime desde, DateTime hasta, int top = 10)
    {
        var p = new[]
        {
            new SqlParameter("@Desde", desde),
            new SqlParameter("@Hasta", hasta),
            new SqlParameter("@Top",   top)
        };
        return await ExecuteReaderAsync("Ventas.sp_InformeVentas_TopProductos", r => new TopProductoVenta
        {
            ProductoId     = GetInt(r, "ProductoId"),
            ProductoCodigo = GetString(r, "ProductoCodigo"),
            ProductoNombre = GetString(r, "ProductoNombre"),
            TotalCantidad  = GetDecimal(r, "TotalCantidad"),
            TotalVendido   = GetDecimal(r, "TotalVendido"),
            UtilidadBruta  = GetDecimal(r, "UtilidadBruta"),
            NumFacturas    = GetInt(r, "NumFacturas")
        }, p);
    }

    private static Factura MapFactura(SqlDataReader r) => new()
    {
        Id                    = GetInt(r, "Id"),
        DocNumero             = GetString(r, "DocNumero"),
        NumeroFactura         = GetString(r, "NumeroFactura"),
        Estado                = GetString(r, "Estado"),
        Origen                = GetString(r, "Origen"),
        TipoPago              = GetString(r, "TipoPago"),
        DiasCredito           = GetInt(r, "DiasCredito"),
        ClienteId             = GetInt(r, "ClienteId"),
        ClienteNombre         = GetString(r, "ClienteNombre"),
        ClienteIdentificacion = GetString(r, "ClienteIdentificacion"),
        UsuarioId             = GetInt(r, "UsuarioId"),
        UsuarioNombre         = GetString(r, "UsuarioNombre"),
        SesionCajaId          = r["SesionCajaId"] == DBNull.Value ? null : GetInt(r, "SesionCajaId"),
        BodegaId              = GetInt(r, "BodegaId"),
        BodegaNombre          = GetString(r, "BodegaNombre"),
        PedidoId              = r["PedidoId"] == DBNull.Value ? null : GetInt(r, "PedidoId"),
        FechaEmision          = GetDateTime(r, "FechaEmision"),
        FechaEntrega          = r["FechaEntrega"] == DBNull.Value ? null : DateOnly.FromDateTime(GetDateTime(r, "FechaEntrega")).ToDateTime(TimeOnly.MinValue),
        Subtotal              = GetDecimal(r, "Subtotal"),
        TotalDescuento        = GetDecimal(r, "TotalDescuento"),
        TotalImpuesto         = GetDecimal(r, "TotalImpuesto"),
        Total                 = GetDecimal(r, "Total"),
        FormaPago             = GetString(r, "FormaPago"),
        MontoPagado           = GetDecimal(r, "MontoPagado"),
        Cambio                = GetDecimal(r, "Cambio"),
        SaldoPendiente        = GetDecimal(r, "SaldoPendiente"),
        Observacion           = GetStringNullable(r, "Observacion"),
        FechaCreacion         = GetDateTime(r, "FechaCreacion"),
        SucursalId            = r["SucursalId"] == DBNull.Value ? null : GetInt(r, "SucursalId"),
        SucursalNombre        = GetString(r, "SucursalNombre"),
        SucursalRUC           = GetString(r, "SucursalRUC"),
        SucursalRazonSocial   = GetString(r, "SucursalRazonSocial"),
        EstadoSRI             = GetString(r, "EstadoSRI"),
        ClaveAcceso           = GetStringNullable(r, "ClaveAcceso"),
        NumeroAutorizacion    = GetStringNullable(r, "NumeroAutorizacion"),
        FechaAutorizacion     = r["FechaAutorizacion"] == DBNull.Value ? null : GetDateTime(r, "FechaAutorizacion")
    };

    private static DetalleFactura MapDetalle(SqlDataReader r) => new()
    {
        Id                  = GetInt(r, "Id"),
        FacturaId           = GetInt(r, "FacturaId"),
        ProductoId          = GetInt(r, "ProductoId"),
        ProductoCodigo      = GetString(r, "ProductoCodigo"),
        ProductoNombre      = GetString(r, "ProductoNombre"),
        Cantidad            = GetDecimal(r, "Cantidad"),
        PrecioUnitario      = GetDecimal(r, "PrecioUnitario"),
        CostoUnitario       = GetDecimal(r, "CostoUnitario"),
        PorcentajeDescuento = GetDecimal(r, "PorcentajeDescuento"),
        ValorDescuento      = GetDecimal(r, "ValorDescuento"),
        PorcentajeImpuesto  = GetDecimal(r, "PorcentajeImpuesto"),
        ValorImpuesto       = GetDecimal(r, "ValorImpuesto"),
        Subtotal            = GetDecimal(r, "Subtotal"),
        Total               = GetDecimal(r, "Total")
    };
}
