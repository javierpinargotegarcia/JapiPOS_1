using Microsoft.Data.SqlClient;
using Compras.Application.Interfaces;
using Compras.Domain.Compras;
using Shared.Infrastructure.Common;
using Shared.Infrastructure.Data;

namespace Compras.Infrastructure.Repositories;

public class OrdenCompraRepository : RepositoryBase, IOrdenCompraRepository
{
    public OrdenCompraRepository(IDbConnectionFactory connectionFactory) : base(connectionFactory) { }

    public async Task<List<OrdenCompra>> GetAllAsync()
        => await ExecuteReaderAsync("Compras.sp_OrdenCompra_GetAll", MapOC);

    public async Task<OrdenCompra?> GetByIdAsync(int id)
    {
        var p = new[] { new SqlParameter("@Id", id) };
        return await ExecuteReaderSingleAsync("Compras.sp_OrdenCompra_GetById", MapOC, p);
    }

    public async Task<List<DetalleOrdenCompra>> GetDetalleAsync(int ordenCompraId)
    {
        var p = new[] { new SqlParameter("@OrdenCompraId", ordenCompraId) };
        return await ExecuteReaderAsync("Compras.sp_OrdenCompra_GetDetalle", MapDetalle, p);
    }

    public async Task<(int Id, string Numero)> InsertAsync(OrdenCompra orden)
    {
        var p = new[]
        {
            new SqlParameter("@ProveedorId",   orden.ProveedorId),
            new SqlParameter("@NumeroFactura", (object?)orden.NumeroFactura ?? DBNull.Value),
            new SqlParameter("@BodegaId",      orden.BodegaId),
            new SqlParameter("@Observacion",   orden.Observacion),
            new SqlParameter("@UsuarioId",     orden.UsuarioId)
        };

        var result = await ExecuteReaderSingleAsync("Compras.sp_OrdenCompra_Insert", r => (
            Id:     GetInt(r, "Id"),
            Numero: GetString(r, "Numero")
        ), p);

        return result;
    }

    public async Task UpdateAsync(OrdenCompra orden)
    {
        var p = new[]
        {
            new SqlParameter("@Id",            orden.Id),
            new SqlParameter("@ProveedorId",   orden.ProveedorId),
            new SqlParameter("@NumeroFactura", (object?)orden.NumeroFactura ?? DBNull.Value),
            new SqlParameter("@BodegaId",      orden.BodegaId),
            new SqlParameter("@Observacion",   orden.Observacion)
        };
        await ExecuteNonQueryAsync("Compras.sp_OrdenCompra_Update", p);
    }

    public async Task InsertDetalleAsync(DetalleOrdenCompra detalle)
    {
        var p = new[]
        {
            new SqlParameter("@OrdenCompraId",  detalle.OrdenCompraId),
            new SqlParameter("@ProductoId",     detalle.ProductoId),
            new SqlParameter("@Cantidad",       detalle.Cantidad),
            new SqlParameter("@CostoUnitario",  detalle.CostoUnitario)
        };
        await ExecuteNonQueryAsync("Compras.sp_OrdenCompra_InsertDetalle", p);
    }

    public async Task DeleteDetalleAsync(int detalleId)
    {
        var p = new[] { new SqlParameter("@DetalleId", detalleId) };
        await ExecuteNonQueryAsync("Compras.sp_OrdenCompra_DeleteDetalle", p);
    }

    public async Task AnularAsync(int id)
    {
        var p = new[] { new SqlParameter("@Id", id) };
        await ExecuteNonQueryAsync("Compras.sp_OrdenCompra_Anular", p);
    }

    public async Task RecibirAsync(int id, int usuarioId)
    {
        var p = new[]
        {
            new SqlParameter("@Id",        id),
            new SqlParameter("@UsuarioId", usuarioId)
        };
        await ExecuteNonQueryAsync("Compras.sp_OrdenCompra_Recibir", p);
    }

    private static OrdenCompra MapOC(SqlDataReader r) => new()
    {
        Id              = GetInt(r, "Id"),
        Numero          = GetString(r, "Numero"),
        Estado          = GetString(r, "Estado"),
        NumeroFactura   = GetStringNullable(r, "NumeroFactura"),
        Observacion     = GetString(r, "Observacion"),
        ProveedorId     = GetInt(r, "ProveedorId"),
        ProveedorNombre = GetString(r, "ProveedorNombre"),
        BodegaId        = GetInt(r, "BodegaId"),
        BodegaNombre    = GetString(r, "BodegaNombre"),
        UsuarioId       = GetInt(r, "UsuarioId"),
        UsuarioNombre   = GetString(r, "UsuarioNombre"),
        TotalImporte    = GetDecimal(r, "TotalImporte"),
        FechaCreacion   = GetDateTime(r, "FechaCreacion"),
        FechaRecepcion  = GetDateTimeNullable(r, "FechaRecepcion")
    };

    private static DetalleOrdenCompra MapDetalle(SqlDataReader r) => new()
    {
        Id                = GetInt(r, "Id"),
        OrdenCompraId     = GetInt(r, "OrdenCompraId"),
        ProductoId        = GetInt(r, "ProductoId"),
        ProductoNombre    = GetString(r, "ProductoNombre"),
        ProductoCodigo    = GetString(r, "ProductoCodigo"),
        UnidadAbreviatura = GetString(r, "UnidadAbreviatura"),
        Cantidad          = GetDecimal(r, "Cantidad"),
        CostoUnitario     = GetDecimal(r, "CostoUnitario"),
        Subtotal          = GetDecimal(r, "Subtotal")
    };
}
