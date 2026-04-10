using System.Text.Json;
using Microsoft.Data.SqlClient;
using Ventas.Application.Interfaces;
using Ventas.Domain.Ventas;
using Shared.Infrastructure.Common;
using Shared.Infrastructure.Data;

namespace Ventas.Infrastructure.Repositories;

public class DevolucionVentaRepository : RepositoryBase, IDevolucionVentaRepository
{
    public DevolucionVentaRepository(IDbConnectionFactory connectionFactory) : base(connectionFactory) { }

    public async Task<List<DevolucionVenta>> GetAllAsync(
        DateTime? desde, DateTime? hasta, int? clienteId = null, string? estado = null)
    {
        var p = new[]
        {
            new SqlParameter("@Desde",     (object?)desde     ?? DBNull.Value),
            new SqlParameter("@Hasta",     (object?)hasta     ?? DBNull.Value),
            new SqlParameter("@ClienteId", (object?)clienteId ?? DBNull.Value),
            new SqlParameter("@Estado",    (object?)estado    ?? DBNull.Value),
        };
        return await ExecuteReaderAsync("Ventas.sp_DevolucionVenta_GetAll", MapDevolucion, p);
    }

    public async Task<DevolucionVenta?> GetByIdAsync(int id)
    {
        var p = new[] { new SqlParameter("@Id", id) };
        return await ExecuteReaderSingleAsync("Ventas.sp_DevolucionVenta_GetById", MapDevolucion, p);
    }

    public async Task<List<DetalleDevolucionVenta>> GetDetalleAsync(int devolucionId)
    {
        var p = new[] { new SqlParameter("@DevolucionId", devolucionId) };
        return await ExecuteReaderAsync("Ventas.sp_DevolucionVenta_GetDetalle", r => new DetalleDevolucionVenta
        {
            Id             = GetInt(r, "Id"),
            DevolucionId   = GetInt(r, "DevolucionId"),
            ProductoId     = GetInt(r, "ProductoId"),
            ProductoNombre = GetString(r, "ProductoNombre"),
            ProductoCodigo = GetString(r, "ProductoCodigo"),
            Cantidad       = GetDecimal(r, "Cantidad"),
            PrecioUnitario = GetDecimal(r, "PrecioUnitario"),
            Subtotal       = GetDecimal(r, "Subtotal"),
        }, p);
    }

    public async Task<(int Id, string Numero)> InsertAsync(DevolucionVenta d)
    {
        var detalleJson = JsonSerializer.Serialize(d.Detalle.Select(x => new
        {
            x.ProductoId, x.Cantidad, x.PrecioUnitario
        }));

        var p = new[]
        {
            new SqlParameter("@FacturaId",  d.FacturaId),
            new SqlParameter("@ClienteId",  d.ClienteId),
            new SqlParameter("@BodegaId",   d.BodegaId),
            new SqlParameter("@Motivo",     d.Motivo),
            new SqlParameter("@UsuarioId",  d.UsuarioId),
            new SqlParameter("@Detalle",    detalleJson),
        };

        return await ExecuteReaderSingleAsync("Ventas.sp_DevolucionVenta_Insert", r => (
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
        await ExecuteNonQueryAsync("Ventas.sp_DevolucionVenta_Anular", p);
    }

    private static DevolucionVenta MapDevolucion(SqlDataReader r) => new()
    {
        Id                   = GetInt(r, "Id"),
        NumeroDevolucion     = GetString(r, "NumeroDevolucion"),
        FacturaId            = GetInt(r, "FacturaId"),
        FacturaNumero        = GetString(r, "NumeroFactura"),
        ClienteId            = GetInt(r, "ClienteId"),
        ClienteNombre        = GetString(r, "ClienteNombre"),
        ClienteIdentificacion= GetString(r, "ClienteIdentificacion"),
        BodegaId             = GetInt(r, "BodegaId"),
        BodegaNombre         = GetString(r, "BodegaNombre"),
        FechaDevolucion      = GetDateTime(r, "FechaDevolucion"),
        Motivo               = GetString(r, "Motivo"),
        Total                = GetDecimal(r, "Total"),
        Estado               = GetString(r, "Estado"),
        UsuarioId            = GetInt(r, "UsuarioId"),
        UsuarioNombre        = GetString(r, "UsuarioNombre"),
        FechaCreacion        = GetDateTime(r, "FechaCreacion"),
    };
}
