using Microsoft.Data.SqlClient;
using Clientes.Application.Interfaces;
using Clientes.Domain.Clientes;
using Shared.Infrastructure.Common;
using Shared.Infrastructure.Data;

namespace Clientes.Infrastructure.Repositories;

/// <summary>
/// Repositorio concreto para la entidad Cliente.
/// Todas las operaciones se ejecutan a través de Stored Procedures en el esquema Clientes.
/// </summary>
public class ClienteRepository : RepositoryBase, IClienteRepository
{
    public ClienteRepository(IDbConnectionFactory connectionFactory)
        : base(connectionFactory) { }

    public async Task<List<Cliente>> GetAllAsync()
        => await ExecuteReaderAsync("Clientes.sp_Cliente_GetAll", MapToCliente);

    public async Task<List<Cliente>> SearchAsync(string termino)
    {
        var parameters = new[] { new SqlParameter("@Termino", $"%{termino}%") };
        return await ExecuteReaderAsync("Clientes.sp_Cliente_Search", MapToCliente, parameters);
    }

    public async Task<Cliente?> GetByIdAsync(int id)
    {
        var parameters = new[] { new SqlParameter("@Id", id) };
        return await ExecuteReaderSingleAsync("Clientes.sp_Cliente_GetById", MapToCliente, parameters);
    }

    public async Task<Cliente?> GetByIdentificacionAsync(string identificacion)
    {
        var parameters = new[] { new SqlParameter("@Identificacion", identificacion) };
        return await ExecuteReaderSingleAsync("Clientes.sp_Cliente_GetByIdentificacion", MapToCliente, parameters);
    }

    public async Task<int> InsertAsync(Cliente cliente)
    {
        var parameters = BuildInsertParameters(cliente);
        return await ExecuteScalarAsync<int?>("Clientes.sp_Cliente_Insert", parameters) ?? 0;
    }

    public async Task UpdateAsync(Cliente cliente)
    {
        var parameters = BuildUpdateParameters(cliente);
        await ExecuteNonQueryAsync("Clientes.sp_Cliente_Update", parameters);
    }

    public async Task DeleteAsync(int id)
    {
        var parameters = new[] { new SqlParameter("@Id", id) };
        await ExecuteNonQueryAsync("Clientes.sp_Cliente_Delete", parameters);
    }

    // =========================================================
    // CONSTRUCCIÓN DE PARÁMETROS
    // =========================================================

    private static SqlParameter[] BuildInsertParameters(Cliente c) => new[]
    {
        new SqlParameter("@Identificacion",     c.Identificacion),
        new SqlParameter("@TipoIdentificacion", c.TipoIdentificacion),
        new SqlParameter("@NombreCompleto",     c.NombreCompleto),
        new SqlParameter("@Email",              (object?)c.Email     ?? DBNull.Value),
        new SqlParameter("@Telefono",           (object?)c.Telefono  ?? DBNull.Value),
        new SqlParameter("@Direccion",          (object?)c.Direccion ?? DBNull.Value),
        new SqlParameter("@Ciudad",             (object?)c.Ciudad    ?? DBNull.Value),
        new SqlParameter("@LimiteCredito",      c.LimiteCredito),
        new SqlParameter("@Categoria",          c.Categoria),
        new SqlParameter("@CuentaContableId",   (object?)c.CuentaContableId ?? DBNull.Value)
    };

    private static SqlParameter[] BuildUpdateParameters(Cliente c) => new[]
    {
        new SqlParameter("@Id",                 c.Id),
        new SqlParameter("@Identificacion",     c.Identificacion),
        new SqlParameter("@TipoIdentificacion", c.TipoIdentificacion),
        new SqlParameter("@NombreCompleto",     c.NombreCompleto),
        new SqlParameter("@Email",              (object?)c.Email     ?? DBNull.Value),
        new SqlParameter("@Telefono",           (object?)c.Telefono  ?? DBNull.Value),
        new SqlParameter("@Direccion",          (object?)c.Direccion ?? DBNull.Value),
        new SqlParameter("@Ciudad",             (object?)c.Ciudad    ?? DBNull.Value),
        new SqlParameter("@LimiteCredito",      c.LimiteCredito),
        new SqlParameter("@Categoria",          c.Categoria),
        new SqlParameter("@Activo",             c.Activo),
        new SqlParameter("@CuentaContableId",   (object?)c.CuentaContableId ?? DBNull.Value)
    };

    // =========================================================
    // MAPEO: SqlDataReader → Entidad Cliente
    // =========================================================

    private static Cliente MapToCliente(SqlDataReader r) => new()
    {
        Id                 = GetInt(r, "Id"),
        Identificacion     = GetString(r, "Identificacion"),
        TipoIdentificacion = GetString(r, "TipoIdentificacion"),
        NombreCompleto     = GetString(r, "NombreCompleto"),
        Email              = GetStringNullable(r, "Email"),
        Telefono           = GetStringNullable(r, "Telefono"),
        Direccion          = GetStringNullable(r, "Direccion"),
        Ciudad             = GetStringNullable(r, "Ciudad"),
        LimiteCredito      = GetDecimal(r, "LimiteCredito"),
        SaldoDeudor        = GetDecimal(r, "SaldoDeudor"),
        Categoria          = GetString(r, "Categoria"),
        Activo             = GetBool(r, "Activo"),
        FechaCreacion      = GetDateTime(r, "FechaCreacion"),
        FechaModificacion  = GetDateTimeNullable(r, "FechaModificacion"),
        CuentaContableId   = GetIntNullable(r, "CuentaContableId")
    };
}
