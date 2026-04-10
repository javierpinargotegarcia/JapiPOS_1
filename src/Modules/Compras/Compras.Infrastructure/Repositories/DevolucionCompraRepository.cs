using System.Text.Json;
using Microsoft.Data.SqlClient;
using Compras.Application.Interfaces;
using Compras.Domain.Compras;
using Shared.Infrastructure.Common;
using Shared.Infrastructure.Data;

namespace Compras.Infrastructure.Repositories;

public class DevolucionCompraRepository : RepositoryBase, IDevolucionCompraRepository
{
    public DevolucionCompraRepository(IDbConnectionFactory connectionFactory) : base(connectionFactory) { }

    public async Task<List<DevolucionCompra>> GetAllAsync(
        DateTime? desde, DateTime? hasta, int? proveedorId = null, string? estado = null)
    {
        var p = new[]
        {
            new SqlParameter("@Desde",       (object?)desde       ?? DBNull.Value),
            new SqlParameter("@Hasta",       (object?)hasta       ?? DBNull.Value),
            new SqlParameter("@ProveedorId", (object?)proveedorId ?? DBNull.Value),
            new SqlParameter("@Estado",      (object?)estado      ?? DBNull.Value),
        };
        return await ExecuteReaderAsync("Compras.sp_DevolucionCompra_GetAll", MapDevolucion, p);
    }

    public async Task<DevolucionCompra?> GetByIdAsync(int id)
    {
        var p = new[] { new SqlParameter("@Id", id) };
        return await ExecuteReaderSingleAsync("Compras.sp_DevolucionCompra_GetById", MapDevolucion, p);
    }

    public async Task<List<DetalleDevolucionCompra>> GetDetalleAsync(int devolucionId)
    {
        var p = new[] { new SqlParameter("@DevolucionId", devolucionId) };
        return await ExecuteReaderAsync("Compras.sp_DevolucionCompra_GetDetalle", r => new DetalleDevolucionCompra
        {
            Id             = GetInt(r, "Id"),
            DevolucionId   = GetInt(r, "DevolucionId"),
            ProductoId     = GetInt(r, "ProductoId"),
            ProductoNombre = GetString(r, "ProductoNombre"),
            ProductoCodigo = GetString(r, "ProductoCodigo"),
            Cantidad       = GetDecimal(r, "Cantidad"),
            CostoUnitario  = GetDecimal(r, "CostoUnitario"),
            Subtotal       = GetDecimal(r, "Subtotal"),
        }, p);
    }

    public async Task<(int Id, string Numero)> InsertAsync(DevolucionCompra d)
    {
        var detalleJson = JsonSerializer.Serialize(d.Detalle.Select(x => new
        {
            x.ProductoId, x.Cantidad, x.CostoUnitario
        }));

        var p = new[]
        {
            new SqlParameter("@OrdenCompraId", d.OrdenCompraId),
            new SqlParameter("@ProveedorId",   d.ProveedorId),
            new SqlParameter("@BodegaId",      d.BodegaId),
            new SqlParameter("@Motivo",        d.Motivo),
            new SqlParameter("@UsuarioId",     d.UsuarioId),
            new SqlParameter("@Detalle",       detalleJson),
        };

        return await ExecuteReaderSingleAsync("Compras.sp_DevolucionCompra_Insert", r => (
            Id:     GetInt(r, "Id"),
            Numero: GetString(r, "NumeroDevolucion")
        ), p);
    }

    public async Task AnularAsync(int id, int usuarioId)
    {
        var p = new[]
        {
            new SqlParameter("@Id",        id),
            new SqlParameter("@UsuarioId", usuarioId),
        };
        await ExecuteNonQueryAsync("Compras.sp_DevolucionCompra_Anular", p);
    }

    private static DevolucionCompra MapDevolucion(SqlDataReader r) => new()
    {
        Id               = GetInt(r, "Id"),
        NumeroDevolucion = GetString(r, "NumeroDevolucion"),
        OrdenCompraId    = GetInt(r, "OrdenCompraId"),
        OrdenCompraNumero= GetString(r, "OrdenCompraNumero"),
        ProveedorId      = GetInt(r, "ProveedorId"),
        ProveedorNombre  = GetString(r, "ProveedorNombre"),
        BodegaId         = GetInt(r, "BodegaId"),
        BodegaNombre     = GetString(r, "BodegaNombre"),
        FechaDevolucion  = GetDateTime(r, "FechaDevolucion"),
        Motivo           = GetString(r, "Motivo"),
        Total            = GetDecimal(r, "Total"),
        Estado           = GetString(r, "Estado"),
        UsuarioId        = GetInt(r, "UsuarioId"),
        UsuarioNombre    = GetString(r, "UsuarioNombre"),
        FechaCreacion    = GetDateTime(r, "FechaCreacion"),
    };
}
