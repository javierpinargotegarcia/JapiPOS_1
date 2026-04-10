using Microsoft.Data.SqlClient;
using Compras.Application.Interfaces;
using Compras.Domain.Compras;
using Shared.Infrastructure.Common;
using Shared.Infrastructure.Data;

namespace Compras.Infrastructure.Repositories;

public class ProveedorRepository : RepositoryBase, IProveedorRepository
{
    public ProveedorRepository(IDbConnectionFactory connectionFactory) : base(connectionFactory) { }

    public async Task<List<Proveedor>> GetAllAsync()
        => await ExecuteReaderAsync("Compras.sp_Proveedor_GetAll", Map);

    public async Task<Proveedor?> GetByIdAsync(int id)
    {
        var p = new[] { new SqlParameter("@Id", id) };
        return await ExecuteReaderSingleAsync("Compras.sp_Proveedor_GetById", Map, p);
    }

    public async Task<int> InsertAsync(Proveedor proveedor)
    {
        var p = new[]
        {
            new SqlParameter("@Nombre",           proveedor.Nombre),
            new SqlParameter("@RUC",              proveedor.RUC),
            new SqlParameter("@Telefono",         proveedor.Telefono),
            new SqlParameter("@Email",            proveedor.Email),
            new SqlParameter("@Direccion",        proveedor.Direccion),
            new SqlParameter("@CuentaContableId", (object?)proveedor.CuentaContableId ?? DBNull.Value)
        };
        return await ExecuteScalarAsync<int?>("Compras.sp_Proveedor_Insert", p) ?? 0;
    }

    public async Task UpdateAsync(Proveedor proveedor)
    {
        var p = new[]
        {
            new SqlParameter("@Id",               proveedor.Id),
            new SqlParameter("@Nombre",           proveedor.Nombre),
            new SqlParameter("@RUC",              proveedor.RUC),
            new SqlParameter("@Telefono",         proveedor.Telefono),
            new SqlParameter("@Email",            proveedor.Email),
            new SqlParameter("@Direccion",        proveedor.Direccion),
            new SqlParameter("@Activo",           proveedor.Activo),
            new SqlParameter("@CuentaContableId", (object?)proveedor.CuentaContableId ?? DBNull.Value)
        };
        await ExecuteNonQueryAsync("Compras.sp_Proveedor_Update", p);
    }

    public async Task DeleteAsync(int id)
    {
        var p = new[] { new SqlParameter("@Id", id) };
        await ExecuteNonQueryAsync("Compras.sp_Proveedor_Delete", p);
    }

    private static Proveedor Map(SqlDataReader r) => new()
    {
        Id               = GetInt(r, "Id"),
        Nombre           = GetString(r, "Nombre"),
        RUC              = GetString(r, "RUC"),
        Telefono         = GetString(r, "Telefono"),
        Email            = GetString(r, "Email"),
        Direccion        = GetString(r, "Direccion"),
        Activo           = GetBool(r, "Activo"),
        FechaCreacion    = GetDateTime(r, "FechaCreacion"),
        CuentaContableId = GetIntNullable(r, "CuentaContableId")
    };
}
